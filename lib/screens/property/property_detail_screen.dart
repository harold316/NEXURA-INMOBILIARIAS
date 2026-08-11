import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../core/extensions/context_extensions.dart';
import '../../providers/providers.dart';
import '../../utils/contact_helper.dart';
import '../../utils/validators.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/property/gallery_widgets.dart';
import '../../widgets/property/property_widgets.dart';
import '../messages/request_info_sheet.dart';

class PropertyDetailScreen extends ConsumerWidget {
  const PropertyDetailScreen({super.key, required this.propertyId});

  final String propertyId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncProperty = ref.watch(propertyDetailProvider(propertyId));
    final favIds = ref.watch(favoriteIdsProvider);
    final user = ref.watch(currentUserProvider);
    final isFav = favIds.contains(propertyId);

    return asyncProperty.when(
      loading: () => const Scaffold(body: LoadingView()),
      error: (e, _) => Scaffold(
        appBar: AppBar(),
        body: EmptyView(message: 'Error: $e'),
      ),
      data: (property) {
        if (property == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const EmptyView(message: 'Propiedad no encontrada'),
          );
        }

        final similar = ref.watch(similarPropertiesProvider(property));

        return Scaffold(
          body: CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: 300,
                pinned: true,
                flexibleSpace: FlexibleSpaceBar(
                  background: PropertyImageCarousel(photos: property.photos),
                ),
                actions: [
                  IconButton(
                    onPressed: () => ContactHelper.shareProperty(
                      title: property.title,
                      price: property.formattedPrice,
                      propertyId: property.id,
                    ),
                    icon: const Icon(Icons.share_outlined),
                  ),
                  IconButton(
                    onPressed: user == null
                        ? () => context.push('/login')
                        : () => ref
                              .read(favoriteRepositoryProvider)
                              .toggle(user.id, property.id, isFav),
                    icon: Icon(
                      isFav ? Icons.favorite : Icons.favorite_border,
                      color: isFav ? Colors.redAccent : null,
                    ),
                  ),
                ],
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          StatusChip(
                            label: property.operation.label,
                            color: context.colors.primary,
                          ),
                          const SizedBox(width: 8),
                          StatusChip(
                            label: property.status.label,
                            color: property.status.color(context.colors),
                          ),
                          if (property.isFeatured) ...[
                            const SizedBox(width: 8),
                            const StatusChip(
                              label: 'Destacada',
                              color: Color(0xFFC4A35A),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        property.formattedPrice,
                        style: context.texts.headlineSmall?.copyWith(
                          color: context.colors.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        property.title,
                        style: context.texts.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.place_outlined, size: 18),
                          const SizedBox(width: 4),
                          Expanded(child: Text(property.locationLabel)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        property.address,
                        style: context.texts.bodySmall?.copyWith(
                          color: context.colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text('Características', style: context.texts.titleMedium),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          _Feature(
                            Icons.home_work_outlined,
                            property.type.label,
                          ),
                          _Feature(
                            Icons.bed_outlined,
                            '${property.bedrooms} dorm.',
                          ),
                          _Feature(
                            Icons.bathtub_outlined,
                            '${property.bathrooms} baños',
                          ),
                          _Feature(
                            Icons.square_foot,
                            Formatters.area(property.builtArea),
                          ),
                          _Feature(
                            Icons.landscape_outlined,
                            'Terreno ${Formatters.area(property.landArea)}',
                          ),
                          if (property.hasGarage)
                            const _Feature(Icons.garage_outlined, 'Garaje'),
                          if (property.hasPool)
                            const _Feature(Icons.pool_outlined, 'Piscina'),
                          if (property.hasGarden)
                            const _Feature(Icons.yard_outlined, 'Jardín'),
                          if (property.yearBuilt != null)
                            _Feature(
                              Icons.calendar_today_outlined,
                              '${property.yearBuilt}',
                            ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Text('Descripción', style: context.texts.titleMedium),
                      const SizedBox(height: 8),
                      Text(property.description),
                      const SizedBox(height: 20),
                      Text('Ubicación', style: context.texts.titleMedium),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: SizedBox(
                          height: 220,
                          child: GoogleMap(
                            initialCameraPosition: CameraPosition(
                              target: LatLng(
                                property.latitude,
                                property.longitude,
                              ),
                              zoom: 15,
                            ),
                            markers: {
                              Marker(
                                markerId: MarkerId(property.id),
                                position: LatLng(
                                  property.latitude,
                                  property.longitude,
                                ),
                                infoWindow: InfoWindow(title: property.title),
                              ),
                            },
                            myLocationButtonEnabled: false,
                            zoomControlsEnabled: false,
                            liteModeEnabled: true,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () => ContactHelper.openDirections(
                          latitude: property.latitude,
                          longitude: property.longitude,
                          title: property.title,
                        ),
                        icon: const Icon(Icons.directions),
                        label: const Text('Cómo llegar (Google Directions)'),
                      ),
                      const SizedBox(height: 20),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          child: Text(
                            property.agentName.isNotEmpty
                                ? property.agentName[0].toUpperCase()
                                : 'A',
                          ),
                        ),
                        title: Text(
                          property.agentName.isEmpty
                              ? 'Agente NEXURA'
                              : property.agentName,
                        ),
                        subtitle: const Text('Agente responsable'),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: () {
                                final phone = property.agentPhone.isNotEmpty
                                    ? property.agentPhone
                                    : property.agentWhatsapp;
                                ContactHelper.callPhone(phone);
                              },
                              icon: const Icon(Icons.phone),
                              label: const Text('Llamar'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: FilledButton.tonalIcon(
                              onPressed: () {
                                final phone = property.agentWhatsapp.isNotEmpty
                                    ? property.agentWhatsapp
                                    : property.agentPhone;
                                ContactHelper.openWhatsApp(
                                  phone: phone,
                                  message:
                                      'Hola, me interesa la propiedad "${property.title}" (ID: ${property.id}).',
                                );
                              },
                              icon: const Icon(Icons.chat),
                              label: const Text('WhatsApp'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () {
                          if (user == null) {
                            context.push('/login');
                            return;
                          }
                          showModalBottomSheet(
                            context: context,
                            isScrollControlled: true,
                            builder: (_) =>
                                RequestInfoSheet(property: property),
                          );
                        },
                        icon: const Icon(Icons.mail_outline),
                        label: const Text('Solicitar información'),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'Propiedades similares',
                        style: context.texts.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      similar.when(
                        data: (items) => PropertyHorizontalList(
                          properties: items,
                          height: 300,
                        ),
                        loading: () => const SizedBox(
                          height: 120,
                          child: Center(child: CircularProgressIndicator()),
                        ),
                        error: (_, _) => const SizedBox.shrink(),
                      ),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Feature extends StatelessWidget {
  const _Feature(this.icon, this.label);

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [Icon(icon, size: 18), const SizedBox(width: 6), Text(label)],
      ),
    );
  }
}
