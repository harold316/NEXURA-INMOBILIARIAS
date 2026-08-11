import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/extensions/context_extensions.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/property/property_widgets.dart';

class SearchResultsScreen extends ConsumerStatefulWidget {
  const SearchResultsScreen({super.key});

  @override
  ConsumerState<SearchResultsScreen> createState() =>
      _SearchResultsScreenState();
}

class _SearchResultsScreenState extends ConsumerState<SearchResultsScreen> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final q = ref.read(searchFiltersProvider).query;
      if (q != null) _controller.text = q;
    });
  }

  void _onScroll() {
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 240) {
      ref.read(searchResultsProvider.notifier).loadMore();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final results = ref.watch(searchResultsProvider);
    final filters = ref.watch(searchFiltersProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Buscar'),
        actions: [
          IconButton(
            onPressed: () => context.push('/search/advanced'),
            icon: Badge(
              isLabelVisible: !filters.isEmpty,
              child: const Icon(Icons.tune_rounded),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: SearchBar(
              controller: _controller,
              hintText: 'Buscar en tiempo real…',
              leading: const Icon(Icons.search),
              trailing: [
                if (_controller.text.isNotEmpty)
                  IconButton(
                    onPressed: () {
                      _controller.clear();
                      ref.read(searchFiltersProvider.notifier).setQuery('');
                    },
                    icon: const Icon(Icons.close),
                  ),
              ],
              onChanged: (value) {
                ref.read(searchFiltersProvider.notifier).setQuery(value);
              },
            ),
          ),
          if (!filters.isEmpty)
            SizedBox(
              height: 42,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  if (filters.city != null)
                    _chip('Ciudad: ${filters.city}', () {
                      ref
                          .read(searchFiltersProvider.notifier)
                          .setFilters(filters.copyWith(clearCity: true));
                    }),
                  if (filters.operation != null)
                    _chip(filters.operation!.label, () {
                      ref
                          .read(searchFiltersProvider.notifier)
                          .setFilters(filters.copyWith(clearOperation: true));
                    }),
                  if (filters.type != null)
                    _chip(filters.type!.label, () {
                      ref
                          .read(searchFiltersProvider.notifier)
                          .setFilters(filters.copyWith(clearType: true));
                    }),
                  ActionChip(
                    label: const Text('Limpiar'),
                    onPressed: () =>
                        ref.read(searchFiltersProvider.notifier).clear(),
                  ),
                ],
              ),
            ),
          Expanded(
            child: results.when(
              data: (page) {
                if (page.items.isEmpty) {
                  return const EmptyView(
                    message: 'No encontramos propiedades con esos filtros',
                    icon: Icons.search_off_rounded,
                  );
                }
                return RefreshIndicator(
                  onRefresh: () => ref
                      .read(searchResultsProvider.notifier)
                      .load(refresh: true),
                  child: ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.all(16),
                    itemCount: page.items.length + (page.hasMore ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index >= page.items.length) {
                        return const Padding(
                          padding: EdgeInsets.all(16),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: PropertyCard(property: page.items[index]),
                      );
                    },
                  ),
                );
              },
              loading: () => ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: 4,
                itemBuilder: (_, _) => const PropertyCardSkeleton(),
              ),
              error: (e, _) => EmptyView(
                message: 'Error al buscar: $e',
                action: FilledButton(
                  onPressed: () => ref
                      .read(searchResultsProvider.notifier)
                      .load(refresh: true),
                  child: const Text('Reintentar'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, VoidCallback onDeleted) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InputChip(label: Text(label), onDeleted: onDeleted),
    );
  }
}

class AdvancedSearchScreen extends ConsumerStatefulWidget {
  const AdvancedSearchScreen({super.key});

  @override
  ConsumerState<AdvancedSearchScreen> createState() =>
      _AdvancedSearchScreenState();
}

class _AdvancedSearchScreenState extends ConsumerState<AdvancedSearchScreen> {
  final _city = TextEditingController();
  final _zone = TextEditingController();
  final _minPrice = TextEditingController();
  final _maxPrice = TextEditingController();
  final _minArea = TextEditingController();
  final _maxArea = TextEditingController();

  PropertyOperation? _operation;
  PropertyType? _type;
  int _bedrooms = 0;
  int _bathrooms = 0;
  bool _garage = false;
  bool _pool = false;

  @override
  void initState() {
    super.initState();
    final f = ref.read(searchFiltersProvider);
    _city.text = f.city ?? '';
    _zone.text = f.zone ?? '';
    _minPrice.text = f.minPrice?.toString() ?? '';
    _maxPrice.text = f.maxPrice?.toString() ?? '';
    _minArea.text = f.minArea?.toString() ?? '';
    _maxArea.text = f.maxArea?.toString() ?? '';
    _operation = f.operation;
    _type = f.type;
    _bedrooms = f.minBedrooms ?? 0;
    _bathrooms = f.minBathrooms ?? 0;
    _garage = f.hasGarage ?? false;
    _pool = f.hasPool ?? false;
  }

  @override
  void dispose() {
    _city.dispose();
    _zone.dispose();
    _minPrice.dispose();
    _maxPrice.dispose();
    _minArea.dispose();
    _maxArea.dispose();
    super.dispose();
  }

  void _apply() {
    final filters = PropertyFilters(
      city: _city.text.trim().isEmpty ? null : _city.text.trim(),
      zone: _zone.text.trim().isEmpty ? null : _zone.text.trim(),
      minPrice: double.tryParse(_minPrice.text.replaceAll(',', '.')),
      maxPrice: double.tryParse(_maxPrice.text.replaceAll(',', '.')),
      operation: _operation,
      type: _type,
      minBedrooms: _bedrooms > 0 ? _bedrooms : null,
      minBathrooms: _bathrooms > 0 ? _bathrooms : null,
      hasGarage: _garage ? true : null,
      hasPool: _pool ? true : null,
      minArea: double.tryParse(_minArea.text.replaceAll(',', '.')),
      maxArea: double.tryParse(_maxArea.text.replaceAll(',', '.')),
      query: ref.read(searchFiltersProvider).query,
    );
    ref.read(searchFiltersProvider.notifier).setFilters(filters);
    context.go('/search');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Buscador avanzado'),
        actions: [
          TextButton(
            onPressed: () {
              ref.read(searchFiltersProvider.notifier).clear();
              context.pop();
            },
            child: const Text('Limpiar'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _city,
            decoration: const InputDecoration(labelText: 'Ciudad'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _zone,
            decoration: const InputDecoration(labelText: 'Zona'),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _minPrice,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Precio mínimo'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _maxPrice,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Precio máximo'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text('Operación', style: context.texts.titleSmall),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Todas'),
                selected: _operation == null,
                onSelected: (_) => setState(() => _operation = null),
              ),
              ...PropertyOperation.values.map(
                (o) => ChoiceChip(
                  label: Text(o.label),
                  selected: _operation == o,
                  onSelected: (_) => setState(() => _operation = o),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text('Tipo', style: context.texts.titleSmall),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Todos'),
                selected: _type == null,
                onSelected: (_) => setState(() => _type = null),
              ),
              ...PropertyType.values.map(
                (t) => ChoiceChip(
                  label: Text(t.label),
                  selected: _type == t,
                  onSelected: (_) => setState(() => _type = t),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text('Dormitorios: $_bedrooms+'),
          Slider(
            value: _bedrooms.toDouble(),
            max: 6,
            divisions: 6,
            label: '$_bedrooms',
            onChanged: (v) => setState(() => _bedrooms = v.toInt()),
          ),
          Text('Baños: $_bathrooms+'),
          Slider(
            value: _bathrooms.toDouble(),
            max: 5,
            divisions: 5,
            label: '$_bathrooms',
            onChanged: (v) => setState(() => _bathrooms = v.toInt()),
          ),
          SwitchListTile(
            title: const Text('Con garaje'),
            value: _garage,
            onChanged: (v) => setState(() => _garage = v),
          ),
          SwitchListTile(
            title: const Text('Con piscina'),
            value: _pool,
            onChanged: (v) => setState(() => _pool = v),
          ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _minArea,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Área mín. m²'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _maxArea,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Área máx. m²'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _apply,
            icon: const Icon(Icons.search),
            label: const Text('Aplicar filtros'),
          ),
        ],
      ),
    );
  }
}
