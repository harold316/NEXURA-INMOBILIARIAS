import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_constants.dart';
import '../../core/extensions/context_extensions.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../../utils/contact_helper.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/property/gallery_widgets.dart';
import '../../widgets/property/property_widgets.dart';

/// Shell con NavigationBar inferior.
class HomeShell extends ConsumerWidget {
  const HomeShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _goBranch(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: _goBranch,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Inicio',
          ),
          NavigationDestination(
            icon: Icon(Icons.search_outlined),
            selectedIcon: Icon(Icons.search_rounded),
            label: 'Buscar',
          ),
          NavigationDestination(
            icon: Icon(Icons.favorite_outline),
            selectedIcon: Icon(Icons.favorite_rounded),
            label: 'Favoritos',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Perfil',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'WhatsApp',
        onPressed: () => ContactHelper.openWhatsApp(
          phone: AppConstants.defaultWhatsApp,
          message: 'Hola, quiero información sobre propiedades en NEXURA.',
        ),
        child: const Icon(Icons.chat_rounded),
      ),
    );
  }
}

/// Tab de inicio.
class HomeTab extends ConsumerWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final banners = ref.watch(bannersProvider);
    final recent = ref.watch(recentPropertiesProvider);
    final featured = ref.watch(featuredPropertiesProvider);
    final popular = ref.watch(mostViewedPropertiesProvider);

    Future<void> refresh() async {
      ref.invalidate(bannersProvider);
      ref.invalidate(recentPropertiesProvider);
      ref.invalidate(featuredPropertiesProvider);
      ref.invalidate(mostViewedPropertiesProvider);
      await Future.wait([
        ref.read(bannersProvider.future),
        ref.read(recentPropertiesProvider.future),
        ref.read(featuredPropertiesProvider.future),
        ref.read(mostViewedPropertiesProvider.future),
      ]);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConstants.appName),
        actions: [
          IconButton(
            tooltip: 'Tema',
            onPressed: () => ref.read(themeModeProvider.notifier).toggle(),
            icon: Icon(
              Theme.of(context).brightness == Brightness.dark
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
            ),
          ),
          IconButton(
            tooltip: 'Filtros',
            onPressed: () => context.push('/search/advanced'),
            icon: const Icon(Icons.tune_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: refresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: SearchBar(
                  hintText: 'Buscar ciudad, zona o título…',
                  leading: const Icon(Icons.search),
                  onTap: () => context.go('/search'),
                  onSubmitted: (q) {
                    ref.read(searchFiltersProvider.notifier).setQuery(q);
                    context.go('/search');
                  },
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: banners.when(
                data: (items) => HomeBannerCarousel(banners: items),
                loading: () => const SizedBox(
                  height: 170,
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (_, _) => HomeBannerCarousel(banners: const []),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 8)),
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionHeader(title: 'Categorías'),
                  CategoryGrid(
                    onSelected: (type) {
                      ref
                          .read(searchFiltersProvider.notifier)
                          .setFilters(PropertyFilters(type: type));
                      context.go('/search');
                    },
                  ),
                ],
              ),
            ),
            SliverToBoxAdapter(
              child: _FeedSection(
                title: 'Propiedades destacadas',
                asyncValue: featured,
                onSeeAll: () {
                  ref
                      .read(searchFiltersProvider.notifier)
                      .setFilters(const PropertyFilters(onlyFeatured: true));
                  context.go('/search');
                },
              ),
            ),
            SliverToBoxAdapter(
              child: _FeedSection(
                title: 'Recientes',
                asyncValue: recent,
                onSeeAll: () => context.go('/search'),
              ),
            ),
            SliverToBoxAdapter(
              child: _FeedSection(
                title: 'Más vistas',
                asyncValue: popular,
                onSeeAll: () => context.go('/search'),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 88)),
          ],
        ),
      ),
    );
  }
}

class _FeedSection extends StatelessWidget {
  const _FeedSection({
    required this.title,
    required this.asyncValue,
    this.onSeeAll,
  });

  final String title;
  final AsyncValue<List<Property>> asyncValue;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: title,
          actionLabel: 'Ver todas',
          onAction: onSeeAll,
        ),
        asyncValue.when(
          data: (items) => PropertyHorizontalList(properties: items),
          loading: () => SizedBox(
            height: 280,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: 3,
              itemBuilder: (_, _) =>
                  const SizedBox(width: 260, child: PropertyCardSkeleton()),
            ),
          ),
          error: (e, _) => Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Error: $e',
              style: TextStyle(color: context.colors.error),
            ),
          ),
        ),
      ],
    );
  }
}
