import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/errors/app_failure.dart';
import '../models/models.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/notification_service.dart';
import '../services/storage_service.dart';

/// Repositorio de autenticación y perfiles.
class AuthRepository {
  AuthRepository({
    required AuthService authService,
    required FirestoreService firestoreService,
  })  : _auth = authService,
        _firestore = firestoreService;

  final AuthService _auth;
  final FirestoreService _firestore;

  Stream<AppUser?> watchCurrentUser() {
    return _auth.authStateChanges.asyncMap((firebaseUser) async {
      if (firebaseUser == null) return null;
      return _firestore.getUser(firebaseUser.uid);
    });
  }

  Future<AppUser> signIn(String email, String password) =>
      _auth.signIn(email: email, password: password);

  Future<AppUser> register({
    required String name,
    required String email,
    required String password,
    required String phone,
    UserRole role = UserRole.user,
  }) {
    return _auth.register(
      name: name,
      email: email,
      password: password,
      phone: phone,
      role: role,
    );
  }

  Future<void> resetPassword(String email) => _auth.sendPasswordReset(email);

  Future<void> signOut() => _auth.signOut();

  Future<AppUser?> getUser(String id) => _firestore.getUser(id);

  Future<void> updateProfile(AppUser user) => _firestore.updateUser(user);
}

/// Repositorio de propiedades (CRUD + filtros + media).
class PropertyRepository {
  PropertyRepository({
    required FirestoreService firestoreService,
    required StorageService storageService,
    required NotificationService notificationService,
  })  : _firestore = firestoreService,
        _storage = storageService,
        _notifications = notificationService;

  final FirestoreService _firestore;
  final StorageService _storage;
  final NotificationService _notifications;

  Future<Property?> getById(String id) => _firestore.getProperty(id);

  Future<PaginatedProperties> search({
    PropertyFilters filters = const PropertyFilters(),
    DocumentCursor? cursor,
    int limit = 12,
    bool publicOnly = true,
  }) {
    return _firestore.queryProperties(
      filters: filters,
      startAfter: cursor?.snapshot,
      limit: limit,
      publicOnly: publicOnly,
    );
  }

  Future<List<Property>> featured() => _firestore.getFeatured();

  Future<List<Property>> mostViewed() => _firestore.getMostViewed();

  Future<List<Property>> similar(Property property) =>
      _firestore.getSimilar(property);

  Future<void> incrementViews(String id) => _firestore.incrementViews(id);

  Future<String> create({
    required Property property,
    List<File> images = const [],
    File? video,
    void Function(double)? onProgress,
  }) async {
    // Primero creamos el doc para obtener ID, luego subimos media
    final id = await _firestore.createProperty(property);
    final photos = <String>[];

    if (images.isNotEmpty) {
      photos.addAll(
        await _storage.uploadPropertyImages(
          files: images,
          propertyId: id,
          onProgress: onProgress,
        ),
      );
    }

    String? videoUrl;
    if (video != null) {
      videoUrl = await _storage.uploadPropertyVideo(
        file: video,
        propertyId: id,
        onProgress: onProgress,
      );
    }

    final updated = property.copyWith(
      id: id,
      photos: photos,
      videoUrl: videoUrl,
    );
    await _firestore.updateProperty(updated);

    await _notifications.notifyNewProperty(propertyId: id, title: property.title);
    if (property.isFeatured && property.isApproved) {
      await _notifications.notifyFeatured(propertyId: id, title: property.title);
    }

    return id;
  }

  Future<void> update({
    required Property property,
    List<File> newImages = const [],
    List<String> removedImageUrls = const [],
    File? newVideo,
    bool removeVideo = false,
    void Function(double)? onProgress,
  }) async {
    var photos = [...property.photos];

    if (removedImageUrls.isNotEmpty) {
      await _storage.deleteMany(removedImageUrls);
      photos.removeWhere(removedImageUrls.contains);
    }

    if (newImages.isNotEmpty) {
      final urls = await _storage.uploadPropertyImages(
        files: newImages,
        propertyId: property.id,
        onProgress: onProgress,
      );
      photos = [...photos, ...urls];
    }

    var videoUrl = property.videoUrl;
    if (removeVideo && videoUrl != null) {
      await _storage.deleteByUrl(videoUrl);
      videoUrl = null;
    }
    if (newVideo != null) {
      if (videoUrl != null) await _storage.deleteByUrl(videoUrl);
      videoUrl = await _storage.uploadPropertyVideo(
        file: newVideo,
        propertyId: property.id,
        onProgress: onProgress,
      );
    }

    final previous = await _firestore.getProperty(property.id);
    final updated = property.copyWith(photos: photos, videoUrl: videoUrl);
    await _firestore.updateProperty(updated);

    if (previous != null && previous.status != updated.status) {
      await _notifications.notifyStatusChange(
        propertyId: updated.id,
        title: updated.title,
        statusLabel: updated.status.label,
      );
    }
    if (previous != null && !previous.isFeatured && updated.isFeatured) {
      await _notifications.notifyFeatured(
        propertyId: updated.id,
        title: updated.title,
      );
    }
  }

  Future<void> delete(Property property) async {
    await _storage.deleteMany(property.photos);
    if (property.videoUrl != null) {
      await _storage.deleteByUrl(property.videoUrl!);
    }
    await _firestore.deleteProperty(property.id);
  }

  Future<void> approve(String id, {bool approve = true}) =>
      _firestore.approveProperty(id, approve: approve);

  Future<void> changeStatus(String id, PropertyStatus status) async {
    final property = await _firestore.getProperty(id);
    await _firestore.updatePropertyStatus(id, status);
    if (property != null) {
      await _notifications.notifyStatusChange(
        propertyId: id,
        title: property.title,
        statusLabel: status.label,
      );
    }
  }

  Stream<List<Property>> watchPending() => _firestore.watchPendingApprovals();

  /// Verifica permisos de edición según rol.
  void assertCanEdit(AppUser user, Property property) {
    if (user.isAdmin) return;
    if (user.isAgent && property.agentId == user.id) return;
    throw const PermissionFailure(
      'Solo puedes editar tus propias propiedades.',
    );
  }

  void assertCanDelete(AppUser user, Property property) {
    if (user.isAdmin) return;
    throw const PermissionFailure('Solo el administrador puede eliminar.');
  }
}

/// Cursor tipado para paginación.
class DocumentCursor {
  const DocumentCursor(this.snapshot);
  final DocumentSnapshot snapshot;
}

/// Repositorio de favoritos.
class FavoriteRepository {
  FavoriteRepository(this._firestore);

  final FirestoreService _firestore;

  Stream<List<Favorite>> watch(String userId) =>
      _firestore.watchFavorites(userId);

  Future<void> toggle(String userId, String propertyId, bool currentlyFavorite) {
    if (currentlyFavorite) {
      return _firestore.removeFavorite(userId, propertyId);
    }
    return _firestore.addFavorite(userId, propertyId);
  }

  Future<bool> isFavorite(String userId, String propertyId) =>
      _firestore.isFavorite(userId, propertyId);
}

/// Repositorio de mensajes / consultas.
class MessageRepository {
  MessageRepository(this._firestore);

  final FirestoreService _firestore;

  Future<String> send(AppMessage message) => _firestore.sendMessage(message);

  Stream<List<AppMessage>> inbox(String userId) =>
      _firestore.watchInbox(userId);

  Future<void> markRead(String id) => _firestore.markMessageRead(id);
}

/// Repositorio de usuarios (admin).
class UserRepository {
  UserRepository(this._firestore);

  final FirestoreService _firestore;

  Future<List<AppUser>> list({UserRole? role}) => _firestore.getUsers(role: role);

  Future<void> setActive(String id, bool active) =>
      _firestore.setUserActive(id, active);

  Future<void> setRole(String id, UserRole role) =>
      _firestore.setUserRole(id, role);

  Future<DashboardStats> dashboardStats() => _firestore.getDashboardStats();
}
