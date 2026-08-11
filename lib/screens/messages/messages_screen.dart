import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors/app_failure.dart';
import '../../core/extensions/context_extensions.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../../utils/validators.dart';
import '../../widgets/common/common_widgets.dart';

class RequestInfoSheet extends ConsumerStatefulWidget {
  const RequestInfoSheet({super.key, required this.property});

  final Property property;

  @override
  ConsumerState<RequestInfoSheet> createState() => _RequestInfoSheetState();
}

class _RequestInfoSheetState extends ConsumerState<RequestInfoSheet> {
  final _formKey = GlobalKey<FormState>();
  final _message = TextEditingController();
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _message.text =
        'Hola, me interesa recibir más información sobre "${widget.property.title}".';
  }

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_formKey.currentState!.validate()) return;
    final user = ref.read(currentUserProvider);
    if (user == null) {
      context.push('/login');
      return;
    }
    setState(() => _loading = true);
    try {
      await ref
          .read(messageRepositoryProvider)
          .send(
            AppMessage(
              id: '',
              propertyId: widget.property.id,
              propertyTitle: widget.property.title,
              senderId: user.id,
              senderName: user.name,
              senderEmail: user.email,
              senderPhone: user.phone,
              receiverId: widget.property.agentId,
              content: _message.text.trim(),
            ),
          );
      if (mounted) {
        context.showSnack('Mensaje enviado al agente');
        Navigator.pop(context);
      }
    } on AppFailure catch (e) {
      if (mounted) context.showSnack(e.message, isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottom),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Solicitar información', style: context.texts.titleLarge),
            const SizedBox(height: 12),
            TextFormField(
              controller: _message,
              maxLines: 4,
              validator: (v) => Validators.required(v, 'Mensaje'),
              decoration: const InputDecoration(
                labelText: 'Tu mensaje',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _loading ? null : _send,
              child: _loading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Enviar mensaje'),
            ),
          ],
        ),
      ),
    );
  }
}

class MessagesScreen extends ConsumerWidget {
  const MessagesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inbox = ref.watch(inboxProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Mensajes')),
      body: inbox.when(
        loading: () => const LoadingView(),
        error: (e, _) => EmptyView(message: '$e'),
        data: (messages) {
          if (messages.isEmpty) {
            return const EmptyView(
              message: 'No tienes mensajes',
              icon: Icons.mail_outline,
            );
          }
          return ListView.separated(
            itemCount: messages.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final m = messages[index];
              return ListTile(
                leading: CircleAvatar(
                  child: Text(m.senderName.isNotEmpty ? m.senderName[0] : '?'),
                ),
                title: Text(m.propertyTitle),
                subtitle: Text(
                  m.content,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: m.isRead
                    ? null
                    : const Icon(Icons.circle, size: 10, color: Colors.blue),
                onTap: () async {
                  await ref.read(messageRepositoryProvider).markRead(m.id);
                  if (context.mounted) {
                    showDialog(
                      context: context,
                      builder: (_) => AlertDialog(
                        title: Text(m.senderName),
                        content: Text(m.content),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Cerrar'),
                          ),
                        ],
                      ),
                    );
                  }
                },
              );
            },
          );
        },
      ),
    );
  }
}
