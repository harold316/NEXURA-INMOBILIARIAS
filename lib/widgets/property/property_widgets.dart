import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/extensions/context_extensions.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../common/common_widgets.dart';

/// Tarjeta de propiedad reutilizable (lista / grid / horizontal).
class PropertyCard extends ConsumerWidget {
  const PropertyCard({
    super.key,
    required this.property,
    this.width,
    this.onTap,
  });

  final Property property;
  final double? width;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favIds = ref.watch(favoriteIdsProvider);
    final isFav = favIds.contains(property.id);
    final user = ref.watch(currentUserProvider);

    return SizedBox(
      width: width,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap ?? () => context.push('/property/${property.id}'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 16 / 10,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    AppNetworkImage(url: property.coverPhoto),
                    Positioned(
                      top: 10,
                      left: 10,
                      child: StatusChip(
                        label: property.operation.label,
                        color: context.colors.primary,
                      ),
                    ),
                    if (property.isFeatured)
                      Positioned(
                        top: 10,
                        right: 48,
                        child: StatusChip(
                          label: 'Destacada',
                          color: const Color(0xFFC4A35A),
                        ),
                      ),
                    Positioned(
                      top: 4,
                      right: 4,
                      child: IconButton.filledTonal(
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.black45,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: user == null
                            ? () => context.push('/login')
                            : () async {
                                await ref
                                    .read(favoriteRepositoryProvider)
                                    .toggle(user.id, property.id, isFav);
                              },
                        icon: Icon(
                          isFav ? Icons.favorite : Icons.favorite_border,
                          color: isFav ? Colors.redAccent : Colors.white,
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 10,
                      left: 10,
                      child: StatusChip(
                        label: property.status.label,
                        color: property.status.color(context.colors),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      property.formattedPrice,
                      style: context.texts.titleMedium?.copyWith(
                        color: context.colors.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      property.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.place_outlined,
                          size: 14,
                          color: context.colors.outline,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            property.locationLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.texts.bodySmall,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _meta(Icons.bed_outlined, '${property.bedrooms}'),
                        const SizedBox(width: 12),
                        _meta(Icons.bathtub_outlined, '${property.bathrooms}'),
                        const SizedBox(width: 12),
                        _meta(
                          Icons.square_foot_outlined,
                          property.builtArea > 0
                              ? '${property.builtArea.toStringAsFixed(0)} m²'
                              : '—',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _meta(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16),
        const SizedBox(width: 4),
        Text(text, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}

/// Lista horizontal de propiedades.
class PropertyHorizontalList extends StatelessWidget {
  const PropertyHorizontalList({
    super.key,
    required this.properties,
    this.height = 300,
  });

  final List<Property> properties;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (properties.isEmpty) {
      return const SizedBox(
        height: 190,
        child: EmptyView(message: 'No hay propiedades para mostrar'),
      );
    }
    return SizedBox(
      height: height,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: properties.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (_, i) =>
            PropertyCard(property: properties[i], width: 260),
      ),
    );
  }
}

/// Grid de categorías por tipo de inmueble.
class CategoryGrid extends StatelessWidget {
  const CategoryGrid({super.key, this.onSelected});

  final void Function(PropertyType type)? onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 108,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: PropertyType.values.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final type = PropertyType.values[index];
          return InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => onSelected?.call(type),
            child: Container(
              width: 92,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: context.colors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: context.colors.outlineVariant),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(type.icon, color: context.colors.primary),
                  const SizedBox(height: 8),
                  Text(
                    type.label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.texts.labelSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
