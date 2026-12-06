import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets.dart';
import '../../integration/contracts.dart';
import '../../integration/hosted_workspace.dart';
import '../../shared/providers.dart';
import '../missions/missions_page.dart';

final inboxProvider = FutureProvider.autoDispose<Json>((ref) {
  final hosted = ref.watch(hostedWorkspaceProvider);
  return hosted == null ? Future.value({}) : hosted.get('/me/notifications');
});

class InboxPage extends ConsumerStatefulWidget {
  const InboxPage({super.key});

  @override
  ConsumerState<InboxPage> createState() => _InboxPageState();
}

class _InboxPageState extends ConsumerState<InboxPage> {
  bool busy = false;

  Future<void> _update(Future<void> Function() action) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await action();
      if (mounted) ref.invalidate(inboxProvider);
    } catch (error) {
      if (mounted) showMessage(context, error.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hosted = ref.watch(hostedWorkspaceProvider);
    final inbox = ref.watch(inboxProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: PageBody(
        children: [
          if (hosted != null)
            OutlinedButton.icon(
              onPressed: busy
                  ? null
                  : () => _update(() async {
                      await hosted.write('POST', '/me/notifications/read-all');
                    }),
              icon: const Icon(Icons.done_all),
              label: const Text('Mark all read'),
            ),
          inbox.when(
            loading: () => const LoadingPanel(label: 'Loading notifications…'),
            error: (error, _) =>
                ErrorPanel(error, retry: () => ref.invalidate(inboxProvider)),
            data: (data) {
              final items = rows(data['items']);
              if (items.isEmpty) {
                return const EmptyPanel(
                  title: 'You’re all caught up',
                  description:
                      'Departure reminders and session updates appear here.',
                );
              }
              return Column(
                children: [
                  for (final row in items)
                    ListTile(
                      leading: Icon(
                        row['readAt'] == null
                            ? Icons.notifications_active_outlined
                            : Icons.notifications_none,
                      ),
                      title: Text(switch (row['kind']) {
                        'departureReminder' => 'Departure reminder',
                        'scheduleRevisionReady' => 'Schedule revision ready',
                        'sessionCompleted' => 'Session completed',
                        _ => 'Observing update',
                      }),
                      subtitle: Text(
                        instant(row['availableAt'])?.toLocal().toString() ?? '',
                      ),
                      onTap: busy || hosted == null
                          ? null
                          : () => _update(() async {
                              if (row['readAt'] == null) {
                                await hosted.write(
                                  'PUT',
                                  '/me/notifications/${row['id']}/read',
                                );
                              }
                              await ref
                                  .read(workspaceProvider.notifier)
                                  .reload();
                              if (!context.mounted) return;
                              final id = hosted.missionForTrip(
                                row['tripId'] as String,
                              );
                              final mission = id == null
                                  ? null
                                  : ref.read(missionProvider(id));
                              if (mission != null) {
                                context.push(missionRoute(mission));
                              }
                            }),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
