import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/providers.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/property/property_widgets.dart';

class AgentPropertiesScreen extends ConsumerWidget {
  const AgentPropertiesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncProps = ref.watch(agentPropertiesProvider);
    final user = ref.watch(currentUserProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis propiedades'),
        actions: [
          IconButton(
            onPressed: () => context.push('/messages'),
            icon: const Icon(Icons.inbox_outlined),
          ),
          IconButton(
            onPressed: () => context.go('/'),
            icon: const Icon(Icons.storefront_outlined),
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
        icon: const Icon(Icons.add),
        label: const Text('Registrar'),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
      ),
      body: asyncProps.when(
        loading: () => const LoadingView(),
        error: (e, _) => EmptyView(message: '$e'),
        data: (items) {
          if (items.isEmpty) {
            return EmptyView(
              message: 'Aún no registraste propiedades',
              action: FilledButton(
                onPressed: () => context.push('/property-form'),
                child: const Text('Crear primera propiedad'),
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(agentPropertiesProvider),
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final p = items[index];
                final canEdit = user != null &&
                    (user.isAdmin || p.agentId == user.id);
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    children: [
                      PropertyCard(property: p),
                      if (canEdit)
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: () =>
                                context.push('/property-form?id=${p.id}'),
                            icon: const Icon(Icons.edit_outlined),
                            label: const Text('Editar'),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
