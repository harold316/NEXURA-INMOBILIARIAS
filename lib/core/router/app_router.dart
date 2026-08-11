import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/enums.dart';
import '../../providers/providers.dart';
import '../../screens/admin/admin_dashboard_screen.dart';
import '../../screens/admin/admin_properties_screen.dart';
import '../../screens/admin/admin_users_screen.dart';
import '../../screens/agent/agent_properties_screen.dart';
import '../../screens/agent/property_form_screen.dart';
import '../../screens/auth/forgot_password_screen.dart';
import '../../screens/auth/login_screen.dart';
import '../../screens/auth/register_screen.dart';
import '../../screens/favorites/favorites_screen.dart';
import '../../screens/home/home_shell.dart';
import '../../screens/messages/messages_screen.dart';
import '../../screens/profile/profile_screen.dart';
import '../../screens/property/property_detail_screen.dart';
import '../../screens/search/advanced_search_screen.dart';
import '../../screens/search/search_results_screen.dart';
import '../../screens/splash/splash_screen.dart';

/// Notifier para refrescar GoRouter cuando cambia la sesión.
class GoRouterRefreshNotifier extends ChangeNotifier {
  GoRouterRefreshNotifier(Ref ref) {
    ref.listen(authStateProvider, (_, _) => notifyListeners());
  }
}

final goRouterProvider = Provider<GoRouter>((ref) {
  final refresh = GoRouterRefreshNotifier(ref);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authStateProvider);
      final loggingIn =
          state.matchedLocation == '/login' ||
          state.matchedLocation == '/register' ||
          state.matchedLocation == '/forgot-password';
      final isSplash = state.matchedLocation == '/splash';

      if (auth.isLoading || isSplash) return null;

      final user = auth.asData?.value;
      final loc = state.matchedLocation;

      // Rutas protegidas por rol
      if (loc.startsWith('/admin') && (user == null || !user.isAdmin)) {
        return '/login';
      }
      if (loc.startsWith('/agent') &&
          (user == null || (!user.isAgent && !user.isAdmin))) {
        return '/login';
      }
      if ((loc == '/favorites' || loc == '/messages' || loc == '/profile') &&
          user == null) {
        return '/login';
      }

      if (user != null && loggingIn) {
        if (user.isAdmin) return '/admin';
        if (user.isAgent) return '/agent';
        return '/';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, _) => const RegisterScreen()),
      GoRoute(
        path: '/forgot-password',
        builder: (_, _) => const ForgotPasswordScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return HomeShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [GoRoute(path: '/', builder: (_, _) => const HomeTab())],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/search',
                builder: (_, _) => const SearchResultsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/favorites',
                builder: (_, _) => const FavoritesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (_, _) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/search/advanced',
        builder: (_, _) => const AdvancedSearchScreen(),
      ),
      GoRoute(
        path: '/property/:id',
        builder: (_, state) =>
            PropertyDetailScreen(propertyId: state.pathParameters['id']!),
      ),
      GoRoute(path: '/messages', builder: (_, _) => const MessagesScreen()),
      GoRoute(path: '/admin', builder: (_, _) => const AdminDashboardScreen()),
      GoRoute(
        path: '/admin/users',
        builder: (_, _) => const AdminUsersScreen(),
      ),
      GoRoute(
        path: '/admin/properties',
        builder: (_, _) => const AdminPropertiesScreen(),
      ),
      GoRoute(path: '/agent', builder: (_, _) => const AgentPropertiesScreen()),
      GoRoute(
        path: '/property-form',
        builder: (_, state) {
          final id = state.uri.queryParameters['id'];
          return PropertyFormScreen(propertyId: id);
        },
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(child: Text('Ruta no encontrada: ${state.error}')),
    ),
  );
});

/// Helper de navegación según rol.
String homeForRole(UserRole? role) {
  switch (role) {
    case UserRole.admin:
      return '/admin';
    case UserRole.agent:
      return '/agent';
    case UserRole.user:
    case null:
      return '/';
  }
}
