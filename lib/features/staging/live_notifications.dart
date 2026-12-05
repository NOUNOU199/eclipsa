import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets.dart';
import '../../shared/providers.dart';
import '../../shared/repositories.dart';
import 'api_models.dart';
import 'live_api.dart';
import 'live_sharing.dart';
import 'live_trips.dart';
import 'live_widgets.dart';

final inboxProvider = FutureProvider.autoDispose.family<InboxDto, String>((
  ref,
  observerId,
) {
  final token = CancelToken();
  ref.onDispose(token.cancel);
  return ref.watch(liveApiProvider).inbox(observerId);
}, retry: serviceRetry);

String noticeLabel(String kind) => switch (kind) {
  'departureReminder' => 'Departure reminder',
  'scheduleRevisionReady' => 'Schedule revision ready',
  'sessionCompleted' => 'Session completed',
  _ => 'Notification',
};

class LiveNotificationsPage extends ConsumerWidget {
  const LiveNotificationsPage({super.key, required this.observerId});
  final String observerId;

  Future<void> _open(
    BuildContext context,
    WidgetRef ref,
    NoticeDto notice,
  ) async {
    if (notice.readAt == null) {
      try {
        await ref.read(liveApiProvider).markRead(observerId, notice.id);
        ref.invalidate(inboxProvider(observerId));
      } on FeatureException catch (error) {
        if (context.mounted) showMessage(context, error.message);
      }
    }
    if (!context.mounted) return;
    if (notice.sessionId case final sessionId?) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => LiveSessionSharePage(
            observerId: observerId,
            sessionId: sessionId,
          ),
        ),
      );
    } else {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              LiveTripPage(observerId: observerId, tripId: notice.tripId),
        ),
      );
    }
    ref.invalidate(inboxProvider(observerId));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inbox = ref.watch(inboxProvider(observerId));
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () => ref.invalidate(inboxProvider(observerId)),
            icon: const Icon(Icons.refresh),
          ),
          TextButton(
            onPressed: () async {
              try {
                await ref.read(liveApiProvider).markAllRead(observerId);
                ref.invalidate(inboxProvider(observerId));
              } on FeatureException catch (error) {
                if (context.mounted) showMessage(context, error.message);
              }
            },
            child: const Text('Mark all read'),
          ),
        ],
      ),
      body: SafeArea(
        child: LiveAsync(
          value: inbox,
          retry: () => ref.invalidate(inboxProvider(observerId)),
          loadingLabel: 'Opening the notification inbox…',
          builder: (inbox) => LivePage(
            children: [
              Text(
                inbox.unreadCount == 0
                    ? 'No unread notifications'
                    : '${inbox.unreadCount} unread',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              if (inbox.items.isEmpty)
                const EmptyPanel(
                  title: 'Inbox empty',
                  description:
                      'Departure reminders, revision proposals, and completed sessions appear here.',
                )
              else
                for (final notice in inbox.items)
                  Panel(
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(switch (notice.kind) {
                        'departureReminder' => Icons.directions_car_outlined,
                        'scheduleRevisionReady' => Icons.update,
                        'sessionCompleted' => Icons.check_circle_outline,
                        _ => Icons.notifications_none,
                      }),
                      title: Text(noticeLabel(notice.kind)),
                      subtitle: Text(
                        '${liveDate(notice.availableAt)}'
                        '${notice.readAt == null ? '' : ' · read'}'
                        '${notice.revisionVersion == null ? '' : ' · revision ${notice.revisionVersion}'}',
                      ),
                      trailing: notice.readAt == null
                          ? const Icon(Icons.circle, size: 10)
                          : null,
                      onTap: () => _open(context, ref, notice),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}
