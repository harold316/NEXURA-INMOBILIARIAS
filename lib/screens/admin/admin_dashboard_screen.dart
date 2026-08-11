import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/extensions/context_extensions.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../../widgets/admin/admin_widgets.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/property/property_widgets.dart';

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(dashboardStatsProvider);
    final pending = ref.watch(pendingPropertiesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Administración'),
        actions: [
          IconButton(
            onPressed: () => context.go('/'),
            icon: const Icon(Icons.storefront_outlined),
            tooltip: 'Ver app',
          ),
          IconButton(
            onPressed: () async {
              await ref.read(authRepositoryProvider).signOut();
              if (context.mounted) context.go('/login');
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/property-form'),
        icon: const Icon(Icons.add_home_work_outlined),
        label: const Text('Nueva propiedad'),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(dashboardStatsProvider);
          await ref.read(dashboardStatsProvider.future);
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            statsAsync.when(
              loading: () => const SizedBox(
                height: 160,
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => Text('$e'),
              data: (stats) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Dashboard', style: context.texts.headlineSmall),
                  const SizedBox(height: 12),
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: context.isWide ? 4 : 2,
                    childAspectRatio: 1.25,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    children: [
                      StatCard(
                        label: 'Propiedades',
                        value: '${stats.totalProperties}',
                        icon: Icons.home_work_outlined,
                      ),
                      StatCard(
                        label: 'Usuarios',
                        value: '${stats.totalUsers}',
                        icon: Icons.people_outline,
                        color: Colors.indigo,
                      ),
                      StatCard(
                        label: 'Agentes',
                        value: '${stats.totalAgents}',
                        icon: Icons.badge_outlined,
                        color: Colors.teal,
                      ),
                      StatCard(
                        label: 'Disponibles',
                        value: '${stats.available}',
                        icon: Icons.check_circle_outline,
                        color: const Color(0xFF2E7D4F),
                      ),
                      StatCard(
                        label: 'Vendidas',
                        value: '${stats.sold}',
                        icon: Icons.sell_outlined,
                        color: const Color(0xFFB91C1C),
                      ),
                      StatCard(
                        label: 'Alquiladas',
                        value: '${stats.rented}',
                        icon: Icons.key_outlined,
                        color: const Color(0xFF1D4ED8),
                      ),
                      StatCard(
                        label: 'Reservadas',
                        value: '${stats.reserved}',
                        icon: Icons.bookmark_outline,
                        color: const Color(0xFFD97706),
                      ),
                      StatCard(
                        label: 'Destacadas',
                        value: '${stats.featured}',
                        icon: Icons.star_outline,
                        color: const Color(0xFFC4A35A),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text('Estadísticas', style: context.texts.titleLarge),
                  const SizedBox(height: 8),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: PropertyStatusChart(stats: stats),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.tonalIcon(
                  onPressed: () => context.push('/admin/users'),
                  icon: const Icon(Icons.manage_accounts_outlined),
                  label: const Text('Usuarios'),
                ),
                FilledButton.tonalIcon(
                  onPressed: () => context.push('/admin/properties'),
                  icon: const Icon(Icons.apartment_outlined),
                  label: const Text('Propiedades'),
                ),
                FilledButton.tonalIcon(
                  onPressed: () => context.push('/messages'),
                  icon: const Icon(Icons.inbox_outlined),
                  label: const Text('Mensajes'),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text('Pendientes de aprobación', style: context.texts.titleLarge),
            const SizedBox(height: 8),
            pending.when(
              loading: () => const LoadingView(),
              error: (e, _) => Text('$e'),
              data: (items) {
                if (items.isEmpty) {
                  return const EmptyView(message: 'No hay pendientes');
                }
                return Column(
                  children: items
                      .map(
                        (p) => Card(
                          child: ListTile(
                            leading: SizedBox(
                              width: 56,
                              height: 56,
                              child: AppNetworkImage(url: p.coverPhoto),
                            ),
                            title: Text(p.title),
                            subtitle: Text(p.agentName),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Aprobar',
                                  onPressed: () async {
                                    await ref
                                        .read(propertyRepositoryProvider)
                                        .approve(p.id);
                                    if (context.mounted) {
                                      context.showSnack('Propiedad aprobada');
                                    }
                                  },
                                  icon: const Icon(
                                    Icons.check_circle,
                                    color: Colors.green,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Rechazar',
                                  onPressed: () async {
                                    await ref
                                        .read(propertyRepositoryProvider)
                                        .approve(p.id, approve: false);
                                  },
                                  icon: const Icon(
                                    Icons.cancel,
                                    color: Colors.red,
                                  ),
                                ),
                              ],
                            ),
                            onTap: () => context.push('/property/${p.id}'),
                          ),
                        ),
                      )
                      .toList(),
                );
              },
            ),
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }
}

class AdminUsersScreen extends ConsumerWidget {
  const AdminUsersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usersAsync = ref.watch(usersListProvider(null));

    return Scaffold(
      appBar: AppBar(title: const Text('Administrar usuarios')),
      body: usersAsync.when(
        loading: () => const LoadingView(),
        error: (e, _) => EmptyView(message: '$e'),
        data: (users) {
          return ListView.separated(
            itemCount: users.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final u = users[index];
              return ListTile(
                leading: CircleAvatar(
                  child: Text(u.name.isNotEmpty ? u.name[0] : '?'),
                ),
                title: Text(u.name),
                subtitle: Text('${u.email}\n${u.role.label}'),
                isThreeLine: true,
                trailing: PopupMenuButton<String>(
                  onSelected: (value) async {
                    final repo = ref.read(userRepositoryProvider);
                    if (value == 'disable') {
                      await repo.setActive(u.id, !u.isActive);
                    } else if (value.startsWith('role:')) {
                      final role = UserRole.fromString(value.split(':').last);
                      await repo.setRole(u.id, role);
                    }
                    ref.invalidate(usersListProvider(null));
                    ref.invalidate(dashboardStatsProvider);
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'disable',
                      child: Text(u.isActive ? 'Desactivar' : 'Activar'),
                    ),
                    const PopupMenuDivider(),
                    ...UserRole.values.map(
                      (r) => PopupMenuItem(
                        value: 'role:${r.name}',
                        child: Text('Rol: ${r.label}'),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class AdminPropertiesScreen extends ConsumerStatefulWidget {
  const AdminPropertiesScreen({super.key});

  @override
  ConsumerState<AdminPropertiesScreen> createState() =>
      _AdminPropertiesScreenState();
}

class _AdminPropertiesScreenState extends ConsumerState<AdminPropertiesScreen> {
  List<Property> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final result = await ref
          .read(propertyRepositoryProvider)
          .search(publicOnly: false, limit: 50);
      setState(() => _items = result.items);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Todas las propiedades'),
        actions: [
          IconButton(
            onPressed: () => context.push('/property-form'),
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: _loading
          ? const LoadingView()
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _items.length,
                itemBuilder: (context, index) {
                  final p = _items[index];
                  return Card(
                    child: Column(
                      children: [
                        PropertyCard(property: p),
                        OverflowBar(
                          children: [
                            TextButton(
                              onPressed: () =>
                                  context.push('/property-form?id=${p.id}'),
                              child: const Text('Editar'),
                            ),
                            PopupMenuButton<PropertyStatus>(
                              onSelected: (status) async {
                                await ref
                                    .read(propertyRepositoryProvider)
                                    .changeStatus(p.id, status);
                                await _load();
                              },
                              itemBuilder: (_) => PropertyStatus.values
                                  .where((s) => s != PropertyStatus.rechazado)
                                  .map(
                                    (s) => PopupMenuItem(
                                      value: s,
                                      child: Text(s.label),
                                    ),
                                  )
                                  .toList(),
                              child: const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 12),
                                child: Text('Estado'),
                              ),
                            ),
                            TextButton(
                              onPressed: () async {
                                final ok = await showDialog<bool>(
                                  context: context,
                                  builder: (_) => AlertDialog(
                                    title: const Text('Eliminar propiedad'),
                                    content: Text('¿Eliminar "${p.title}"?'),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(context, false),
                                        child: const Text('Cancelar'),
                                      ),
                                      FilledButton(
                                        onPressed: () =>
                                            Navigator.pop(context, true),
                                        child: const Text('Eliminar'),
                                      ),
                                    ],
                                  ),
                                );
                                if (ok == true) {
                                  await ref
                                      .read(propertyRepositoryProvider)
                                      .delete(p);
                                  await _load();
                                }
                              },
                              child: Text(
                                'Eliminar',
                                style: TextStyle(color: context.colors.error),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
    );
  }
}
