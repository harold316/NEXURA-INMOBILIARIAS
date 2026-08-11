import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/app_constants.dart';
import '../core/errors/app_failure.dart';
import '../models/models.dart';

/// Acceso de bajo nivel a Cloud Firestore.
class FirestoreService {
  FirestoreService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection(AppConstants.usersCollection);

  CollectionReference<Map<String, dynamic>> get _properties =>
      _db.collection(AppConstants.propertiesCollection);

  CollectionReference<Map<String, dynamic>> get _favorites =>
      _db.collection(AppConstants.favoritesCollection);

  CollectionReference<Map<String, dynamic>> get _messages =>
      _db.collection(AppConstants.messagesCollection);

  CollectionReference<Map<String, dynamic>> get _notifications =>
      _db.collection(AppConstants.notificationsCollection);

  CollectionReference<Map<String, dynamic>> get _banners =>
      _db.collection(AppConstants.bannersCollection);

  // ─── Users ───────────────────────────────────────────────

  Future<void> createUser(AppUser user) async {
    try {
      await _users.doc(user.id).set(user.toMap());
    } catch (e) {
      throw FirestoreFailure('Error al crear usuario: $e');
    }
  }

  Future<AppUser?> getUser(String id) async {
    try {
      final doc = await _users.doc(id).get();
      if (!doc.exists) return null;
      return AppUser.fromFirestore(doc);
    } catch (e) {
      throw FirestoreFailure('Error al obtener usuario: $e');
    }
  }

  Stream<AppUser?> watchUser(String id) {
    return _users.doc(id).snapshots().map((doc) {
      if (!doc.exists) return null;
      return AppUser.fromFirestore(doc);
    });
  }

  Future<void> updateUser(AppUser user) async {
    try {
      await _users.doc(user.id).update(user.toMap());
    } catch (e) {
      throw FirestoreFailure('Error al actualizar usuario: $e');
    }
  }

  Future<List<AppUser>> getUsers({UserRole? role}) async {
    try {
      Query<Map<String, dynamic>> query = _users.orderBy('createdAt', descending: true);
      if (role != null) {
        query = _users.where('role', isEqualTo: role.name);
      }
      final snap = await query.get();
      return snap.docs.map(AppUser.fromFirestore).toList();
    } catch (e) {
      throw FirestoreFailure('Error al listar usuarios: $e');
    }
  }

  Future<void> setUserActive(String id, bool isActive) async {
    await _users.doc(id).update({
      'isActive': isActive,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> setUserRole(String id, UserRole role) async {
    await _users.doc(id).update({
      'role': role.name,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> saveFcmToken(String userId, String token) async {
    await _users.doc(userId).update({
      'fcmTokens': FieldValue.arrayUnion([token]),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // ─── Properties ──────────────────────────────────────────

  Future<String> createProperty(Property property) async {
    try {
      final ref = _properties.doc();
      await ref.set(property.copyWith(id: ref.id).toMap());
      return ref.id;
    } catch (e) {
      throw FirestoreFailure('Error al crear propiedad: $e');
    }
  }

  Future<void> updateProperty(Property property) async {
    try {
      await _properties.doc(property.id).update(property.toMap(isUpdate: true));
    } catch (e) {
      throw FirestoreFailure('Error al actualizar propiedad: $e');
    }
  }

  Future<void> deleteProperty(String id) async {
    try {
      await _properties.doc(id).delete();
    } catch (e) {
      throw FirestoreFailure('Error al eliminar propiedad: $e');
    }
  }

  Future<Property?> getProperty(String id) async {
    try {
      final doc = await _properties.doc(id).get();
      if (!doc.exists) return null;
      return Property.fromFirestore(doc);
    } catch (e) {
      throw FirestoreFailure('Error al obtener propiedad: $e');
    }
  }

  Future<void> incrementViews(String id) async {
    await _properties.doc(id).update({'views': FieldValue.increment(1)});
  }

  Future<void> updatePropertyStatus(String id, PropertyStatus status) async {
    await _properties.doc(id).update({
      'status': status.name,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> approveProperty(String id, {bool approve = true}) async {
    await _properties.doc(id).update({
      'isApproved': approve,
      'status': approve ? PropertyStatus.disponible.name : PropertyStatus.rechazado.name,
      'publishedAt': approve ? FieldValue.serverTimestamp() : null,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Consulta paginada con filtros. Parte de los filtros se aplican en cliente
  /// para evitar índices compuestos excesivos en Firestore.
  Future<PaginatedProperties> queryProperties({
    PropertyFilters filters = const PropertyFilters(),
    DocumentSnapshot? startAfter,
    int limit = AppConstants.pageSize,
    bool publicOnly = true,
  }) async {
    try {
      Query<Map<String, dynamic>> query = _properties;

      if (publicOnly) {
        query = query.where('isApproved', isEqualTo: true);
      }
      if (filters.agentId != null) {
        query = query.where('agentId', isEqualTo: filters.agentId);
      }
      if (filters.operation != null) {
        query = query.where('operation', isEqualTo: filters.operation!.name);
      }
      if (filters.type != null) {
        query = query.where('type', isEqualTo: filters.type!.name);
      }
      if (filters.city != null && filters.city!.isNotEmpty) {
        query = query.where('cityLower', isEqualTo: filters.city!.toLowerCase());
      }
      if (filters.onlyFeatured) {
        query = query.where('isFeatured', isEqualTo: true);
      }
      if (filters.status != null) {
        query = query.where('status', isEqualTo: filters.status!.name);
      } else if (publicOnly) {
        query = query.where(
          'status',
          whereIn: [
            PropertyStatus.disponible.name,
            PropertyStatus.reservado.name,
          ],
        );
      }

      query = query.orderBy('publishedAt', descending: true).limit(limit);

      if (startAfter != null) {
        query = query.startAfterDocument(startAfter);
      }

      final snap = await query.get();
      var items = snap.docs.map(Property.fromFirestore).toList();

      // Filtros locales complementarios
      items = items.where((p) {
        if (filters.zone != null &&
            filters.zone!.isNotEmpty &&
            !p.zone.toLowerCase().contains(filters.zone!.toLowerCase())) {
          return false;
        }
        if (filters.minPrice != null && p.price < filters.minPrice!) return false;
        if (filters.maxPrice != null && p.price > filters.maxPrice!) return false;
        if (filters.minBedrooms != null && p.bedrooms < filters.minBedrooms!) {
          return false;
        }
        if (filters.minBathrooms != null && p.bathrooms < filters.minBathrooms!) {
          return false;
        }
        if (filters.hasGarage == true && !p.hasGarage) return false;
        if (filters.hasPool == true && !p.hasPool) return false;
        if (filters.minArea != null && p.builtArea < filters.minArea!) return false;
        if (filters.maxArea != null && p.builtArea > filters.maxArea!) return false;
        if (filters.query != null && filters.query!.trim().isNotEmpty) {
          final q = filters.query!.toLowerCase();
          final haystack =
              '${p.title} ${p.city} ${p.zone} ${p.description} ${p.address}'
                  .toLowerCase();
          if (!haystack.contains(q)) return false;
        }
        return true;
      }).toList();

      return PaginatedProperties(
        items: items,
        lastDocument: snap.docs.isNotEmpty ? snap.docs.last : null,
        hasMore: snap.docs.length >= limit,
      );
    } catch (e) {
      throw FirestoreFailure('Error al consultar propiedades: $e');
    }
  }

  Future<List<Property>> getFeatured({int limit = 8}) async {
    final result = await queryProperties(
      filters: const PropertyFilters(onlyFeatured: true),
      limit: limit,
    );
    return result.items;
  }

  Future<List<Property>> getMostViewed({int limit = 8}) async {
    try {
      final snap = await _properties
          .where('isApproved', isEqualTo: true)
          .where('status', isEqualTo: PropertyStatus.disponible.name)
          .orderBy('views', descending: true)
          .limit(limit)
          .get();
      return snap.docs.map(Property.fromFirestore).toList();
    } catch (e) {
      // Fallback si falta el índice compuesto
      final result = await queryProperties(limit: 30);
      final sorted = [...result.items]..sort((a, b) => b.views.compareTo(a.views));
      return sorted.take(limit).toList();
    }
  }

  Future<List<Property>> getSimilar(Property property, {int limit = 6}) async {
    final result = await queryProperties(
      filters: PropertyFilters(
        type: property.type,
        operation: property.operation,
        city: property.city,
      ),
      limit: limit + 1,
    );
    return result.items.where((p) => p.id != property.id).take(limit).toList();
  }

  Stream<List<Property>> watchPendingApprovals() {
    return _properties
        .where('isApproved', isEqualTo: false)
        .where('status', isEqualTo: PropertyStatus.pendiente.name)
        .snapshots()
        .map((snap) => snap.docs.map(Property.fromFirestore).toList());
  }

  // ─── Favorites ───────────────────────────────────────────

  Future<void> addFavorite(String userId, String propertyId) async {
    final id = '${userId}_$propertyId';
    await _favorites.doc(id).set(
          Favorite(id: id, userId: userId, propertyId: propertyId).toMap(),
        );
  }

  Future<void> removeFavorite(String userId, String propertyId) async {
    await _favorites.doc('${userId}_$propertyId').delete();
  }

  Future<bool> isFavorite(String userId, String propertyId) async {
    final doc = await _favorites.doc('${userId}_$propertyId').get();
    return doc.exists;
  }

  Stream<List<Favorite>> watchFavorites(String userId) {
    return _favorites
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snap) => snap.docs.map(Favorite.fromFirestore).toList());
  }

  // ─── Messages ────────────────────────────────────────────

  Future<String> sendMessage(AppMessage message) async {
    final ref = _messages.doc();
    await ref.set(message.toMap());
    return ref.id;
  }

  Stream<List<AppMessage>> watchInbox(String userId) {
    return _messages
        .where('receiverId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(AppMessage.fromFirestore).toList());
  }

  Future<void> markMessageRead(String id) async {
    await _messages.doc(id).update({'isRead': true});
  }

  // ─── Notifications ───────────────────────────────────────

  Future<void> createNotification(AppNotification notification) async {
    await _notifications.add(notification.toMap());
  }

  Stream<List<AppNotification>> watchNotifications(String? userId) {
    Query<Map<String, dynamic>> query = _notifications
        .orderBy('createdAt', descending: true)
        .limit(50);
    if (userId != null) {
      query = _notifications
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .limit(50);
    }
    return query.snapshots().map(
          (snap) => snap.docs.map(AppNotification.fromFirestore).toList(),
        );
  }

  // ─── Banners ─────────────────────────────────────────────

  Future<List<BannerItem>> getBanners() async {
    final snap = await _banners
        .where('isActive', isEqualTo: true)
        .orderBy('order')
        .get();
    return snap.docs.map(BannerItem.fromFirestore).toList();
  }

  // ─── Dashboard ───────────────────────────────────────────

  Future<DashboardStats> getDashboardStats() async {
    final properties = await _properties.get();
    final users = await _users.get();

    var available = 0, sold = 0, rented = 0, reserved = 0, pending = 0, featured = 0;
    var agents = 0;

    for (final doc in properties.docs) {
      final p = Property.fromFirestore(doc);
      if (p.isFeatured) featured++;
      switch (p.status) {
        case PropertyStatus.disponible:
          available++;
        case PropertyStatus.vendido:
          sold++;
        case PropertyStatus.alquilado:
          rented++;
        case PropertyStatus.reservado:
          reserved++;
        case PropertyStatus.pendiente:
          pending++;
        case PropertyStatus.rechazado:
          break;
      }
    }

    for (final doc in users.docs) {
      final u = AppUser.fromFirestore(doc);
      if (u.role == UserRole.agent) agents++;
    }

    return DashboardStats(
      totalProperties: properties.size,
      totalUsers: users.size,
      totalAgents: agents,
      available: available,
      sold: sold,
      rented: rented,
      reserved: reserved,
      pending: pending,
      featured: featured,
    );
  }
}
