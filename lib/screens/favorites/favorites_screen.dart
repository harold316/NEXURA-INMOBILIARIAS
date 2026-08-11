import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/providers.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/property/property_widgets.dart';

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Favoritos')),
        body: EmptyView(
          message: 'Inicia sesión para ver tus favoritos',
          icon: Icons.favorite_border,
          action: FilledButton(
            onPressed: () => context.push('/login'),
            child: const Text('Iniciar sesión'),
          ),
        ),
      );
    }

    final favorites = ref.watch(favoritePropertiesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Favoritos')),
      body: favorites.when(
        loading: () => ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: 3,
          itemBuilder: (_, _) => const PropertyCardSkeleton(),
        ),
        error: (e, _) => EmptyView(message: '$e'),
        data: (items) {
          if (items.isEmpty) {
            return const EmptyView(
              message: 'Aún no guardaste propiedades',
              icon: Icons.favorite_border,
            );
          }
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(favoritePropertiesProvider),
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              itemBuilder: (_, i) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: PropertyCard(property: items[i]),
              ),
            ),
          );
        },
      ),
    );
  }
}
