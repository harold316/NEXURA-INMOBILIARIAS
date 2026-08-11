import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/firebase/firebase_bootstrap.dart';
import '../models/models.dart';
import '../repositories/repositories.dart';
import '../services/auth_service.dart';
import '../services/cache_service.dart';
import '../services/firestore_service.dart';
import '../services/notification_service.dart';
import '../services/storage_service.dart';

// ─── Infraestructura ───────────────────────────────────────

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('SharedPreferences debe inicializarse en main()');
});

final cacheServiceProvider = Provider<CacheService>((ref) {
  return CacheService(ref.watch(sharedPreferencesProvider));
});

final firestoreServiceProvider = Provider<FirestoreService>((ref) {
  return FirestoreService();
});

final storageServiceProvider = Provider<StorageService>((ref) {
  return StorageService();
});

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService(
    firestoreService: ref.watch(firestoreServiceProvider),
  );
});

final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService(firestoreService: ref.watch(firestoreServiceProvider));
});

// ─── Repositorios ──────────────────────────────────────────

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    authService: ref.watch(authServiceProvider),
    firestoreService: ref.watch(firestoreServiceProvider),
  );
});

final propertyRepositoryProvider = Provider<PropertyRepository>((ref) {
  return PropertyRepository(
    firestoreService: ref.watch(firestoreServiceProvider),
    storageService: ref.watch(storageServiceProvider),
    notificationService: ref.watch(notificationServiceProvider),
  );
});

final favoriteRepositoryProvider = Provider<FavoriteRepository>((ref) {
  return FavoriteRepository(ref.watch(firestoreServiceProvider));
});

final messageRepositoryProvider = Provider<MessageRepository>((ref) {
  return MessageRepository(ref.watch(firestoreServiceProvider));
});

final userRepositoryProvider = Provider<UserRepository>((ref) {
  return UserRepository(ref.watch(firestoreServiceProvider));
});

// ─── Auth / sesión ─────────────────────────────────────────

final authStateProvider = StreamProvider<AppUser?>((ref) {
  if (!firebaseReady) return Stream.value(null);
  return ref.watch(authRepositoryProvider).watchCurrentUser();
});

final currentUserProvider = Provider<AppUser?>((ref) {
  return ref.watch(authStateProvider).asData?.value;
});

// ─── Tema ──────────────────────────────────────────────────

final themeModeProvider =
    StateNotifierProvider<ThemeModeController, ThemeMode>((ref) {
  return ThemeModeController(ref.watch(cacheServiceProvider));
});

class ThemeModeController extends StateNotifier<ThemeMode> {
  ThemeModeController(this._cache) : super(ThemeMode.system) {
    final saved = _cache.getThemeMode();
    if (saved == 'light') {
      state = ThemeMode.light;
    } else if (saved == 'dark') {
      state = ThemeMode.dark;
    }
  }

  final CacheService _cache;

  Future<void> setMode(ThemeMode mode) async {
    state = mode;
    await _cache.saveThemeMode(mode.name);
  }

  Future<void> toggle() async {
    final next = state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    await setMode(next);
  }
}

// ─── Home feeds ────────────────────────────────────────────

final bannersProvider = FutureProvider<List<BannerItem>>((ref) async {
  if (!firebaseReady) return const [];
  return ref.watch(firestoreServiceProvider).getBanners();
});

final recentPropertiesProvider = FutureProvider<List<Property>>((ref) async {
  if (!firebaseReady) return const [];
  final cache = ref.watch(cacheServiceProvider);
  const key = 'recent_properties';
  final cached = cache.getProperties(key);
  if (cached != null) return cached;

  final result = await ref.watch(propertyRepositoryProvider).search(limit: 10);
  await cache.saveProperties(key, result.items);
  return result.items;
});

final featuredPropertiesProvider = FutureProvider<List<Property>>((ref) async {
  if (!firebaseReady) return const [];
  return ref.watch(propertyRepositoryProvider).featured();
});

final mostViewedPropertiesProvider = FutureProvider<List<Property>>((ref) async {
  if (!firebaseReady) return const [];
  return ref.watch(propertyRepositoryProvider).mostViewed();
});

// ─── Búsqueda ──────────────────────────────────────────────

final searchFiltersProvider =
    StateNotifierProvider<SearchFiltersController, PropertyFilters>((ref) {
  return SearchFiltersController();
});

class SearchFiltersController extends StateNotifier<PropertyFilters> {
  SearchFiltersController() : super(const PropertyFilters());

  void setFilters(PropertyFilters filters) => state = filters;

  void setQuery(String query) => state = state.copyWith(query: query);

  void clear() => state = const PropertyFilters();
}

final searchResultsProvider =
    StateNotifierProvider<SearchResultsController, AsyncValue<PaginatedProperties>>(
  (ref) {
    final filters = ref.watch(searchFiltersProvider);
    final controller = SearchResultsController(ref);
    controller.load(filters: filters);
    return controller;
  },
);

class SearchResultsController
    extends StateNotifier<AsyncValue<PaginatedProperties>> {
  SearchResultsController(this._ref) : super(const AsyncValue.loading());

  final Ref _ref;
  DocumentSnapshot? _lastDoc;
  PropertyFilters _filters = const PropertyFilters();
  bool _loadingMore = false;

  Future<void> load({PropertyFilters? filters, bool refresh = false}) async {
    if (filters != null) _filters = filters;
    if (refresh) _lastDoc = null;
    if (!firebaseReady) {
      state = const AsyncValue.data(
        PaginatedProperties(items: [], hasMore: false),
      );
      return;
    }
    state = const AsyncValue.loading();
    try {
      final result = await _ref.read(propertyRepositoryProvider).search(
            filters: _filters,
            cursor: _lastDoc != null ? DocumentCursor(_lastDoc!) : null,
          );
      _lastDoc = result.lastDocument;
      state = AsyncValue.data(result);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> loadMore() async {
    if (_loadingMore) return;
    final current = state.asData?.value;
    if (current == null || !current.hasMore) return;
    _loadingMore = true;
    try {
      final result = await _ref.read(propertyRepositoryProvider).search(
            filters: _filters,
            cursor: _lastDoc != null ? DocumentCursor(_lastDoc!) : null,
          );
      _lastDoc = result.lastDocument;
      state = AsyncValue.data(
        PaginatedProperties(
          items: [...current.items, ...result.items],
          lastDocument: result.lastDocument,
          hasMore: result.hasMore,
        ),
      );
    } finally {
      _loadingMore = false;
    }
  }
}

// ─── Detalle ───────────────────────────────────────────────

final propertyDetailProvider =
    FutureProvider.family<Property?, String>((ref, id) async {
  final repo = ref.watch(propertyRepositoryProvider);
  final property = await repo.getById(id);
  if (property != null) {
    // Fire-and-forget vistas
    repo.incrementViews(id);
  }
  return property;
});

final similarPropertiesProvider =
    FutureProvider.family<List<Property>, Property>((ref, property) {
  return ref.watch(propertyRepositoryProvider).similar(property);
});

// ─── Favoritos ─────────────────────────────────────────────

final favoritesStreamProvider = StreamProvider<List<Favorite>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Stream.value(const []);
  return ref.watch(favoriteRepositoryProvider).watch(user.id);
});

final favoriteIdsProvider = Provider<Set<String>>((ref) {
  final favs = ref.watch(favoritesStreamProvider).asData?.value ?? const [];
  return favs.map((e) => e.propertyId).toSet();
});

final favoritePropertiesProvider = FutureProvider<List<Property>>((ref) async {
  final ids = ref.watch(favoriteIdsProvider);
  if (ids.isEmpty) return [];
  final repo = ref.watch(propertyRepositoryProvider);
  final list = <Property>[];
  for (final id in ids) {
    final p = await repo.getById(id);
    if (p != null) list.add(p);
  }
  return list;
});

// ─── Mensajes ──────────────────────────────────────────────

final inboxProvider = StreamProvider<List<AppMessage>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Stream.value(const []);
  return ref.watch(messageRepositoryProvider).inbox(user.id);
});

// ─── Admin ─────────────────────────────────────────────────

final dashboardStatsProvider = FutureProvider<DashboardStats>((ref) {
  return ref.watch(userRepositoryProvider).dashboardStats();
});

final usersListProvider = FutureProvider.family<List<AppUser>, UserRole?>((ref, role) {
  return ref.watch(userRepositoryProvider).list(role: role);
});

final pendingPropertiesProvider = StreamProvider<List<Property>>((ref) {
  return ref.watch(propertyRepositoryProvider).watchPending();
});

final agentPropertiesProvider = FutureProvider<List<Property>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return [];
  final result = await ref.watch(propertyRepositoryProvider).search(
        filters: PropertyFilters(agentId: user.id),
        publicOnly: false,
        limit: 50,
      );
  return result.items;
});

/// Upload progress (0..1) para formularios de propiedad.
final uploadProgressProvider = StateProvider<double?>((ref) => null);
