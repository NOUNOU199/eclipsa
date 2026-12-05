import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/widgets.dart';
import '../../shared/providers.dart';
import 'event_queue.dart';
import 'live_plans.dart';
import 'live_profile.dart';
import 'live_trips.dart';
import 'staging_auth.dart';

typedef DashboardPlan = ({String id, DateTime createdAt, int inputVersion});
typedef DashboardTrip = ({
  String? id,
  String phase,
  DateTime createdAt,
  DateTime? finishedAt,
});
typedef DashboardSession = ({
  String? id,
  DateTime startedAt,
  double recordedActiveSeconds,
});
typedef SavedPlanDetails = ({
  DashboardPlan plan,
  String? timeZone,
  int targets,
  bool hasGear,
  String? siteSelection,
});
typedef DashboardActivity = ({String title, String author});

typedef ObserverDashboard = ({
  DashboardPlan? activePlan,
  DashboardTrip? activeTrip,
  List<DashboardPlan> savedPlans,
  DashboardTrip? latestTrip,
  DashboardSession? latestSession,
  List<DashboardActivity> followedActivity,
});

final stagingDashboardProvider = FutureProvider.autoDispose
    .family<ObserverDashboard, String>((ref, observerId) {
      final token = CancelToken();
      ref.onDispose(token.cancel);
      return ref
          .watch(apiClientProvider)
          .request(
            '/me/dashboard',
            _decodeDashboard,
            observerId: observerId,
            cancelToken: token,
          );
    }, retry: serviceRetry);

final _savedPlanProvider = FutureProvider.autoDispose
    .family<SavedPlanDetails, ({String observerId, String planId})>((ref, key) {
      final token = CancelToken();
      ref.onDispose(token.cancel);
      return ref
          .watch(apiClientProvider)
          .request(
            '/plans/${Uri.encodeComponent(key.planId)}',
            (body) {
              final json = body as Map<String, dynamic>;
              final site = json['siteSelection'] as Map<String, dynamic>?;
              return (
                plan: _decodePlan(json),
                timeZone: json['timeZone'] as String?,
                targets: (json['targets'] as List<dynamic>).length,
                hasGear: json['currentGearId'] != null,
                siteSelection: site?['mode'] as String?,
              );
            },
            observerId: key.observerId,
            cancelToken: token,
          );
    }, retry: serviceRetry);

ObserverDashboard _decodeDashboard(Object? body) {
  final json = body as Map<String, dynamic>;
  final activePlan = json['activePlan'] as Map<String, dynamic>?;
  final activeTrip = json['activeTrip'] as Map<String, dynamic>?;
  final latestTrip = json['latestTrip'] as Map<String, dynamic>?;
  final latestSessionTrip = json['latestSession'] as Map<String, dynamic>?;
  final session = latestSessionTrip?['session'] as Map<String, dynamic>?;
  final feed = json['followedActivity'] as Map<String, dynamic>;

  return (
    activePlan: activePlan == null ? null : _decodePlan(activePlan),
    activeTrip: activeTrip == null ? null : _decodeTrip(activeTrip),
    savedPlans: [
      for (final plan in json['savedPlans'] as List<dynamic>)
        _decodePlan(plan as Map<String, dynamic>),
    ],
    latestTrip: latestTrip == null ? null : _decodeTrip(latestTrip),
    latestSession: session == null
        ? null
        : (
            id: session['id'] as String?,
            startedAt: DateTime.parse(session['startedAt'] as String),
            recordedActiveSeconds: (session['recordedActiveSeconds'] as num)
                .toDouble(),
          ),
    followedActivity: [
      for (final activity
          in (feed['items'] as List<dynamic>).cast<Map<String, dynamic>>())
        (
          title: (activity['card'] as Map<String, dynamic>)['title'] as String,
          author:
              (activity['author'] as Map<String, dynamic>)['displayName']
                  as String,
        ),
    ],
  );
}

DashboardPlan _decodePlan(Map<String, dynamic> json) => (
  id: json['id'] as String,
  createdAt: DateTime.parse(json['createdAt'] as String),
  inputVersion: json['inputVersion'] as int,
);

DashboardTrip _decodeTrip(Map<String, dynamic> json) => (
  id: json['id'] as String?,
  phase: json['phase'] as String,
  createdAt: DateTime.parse(json['createdAt'] as String),
  finishedAt: json['finishedAt'] == null
      ? null
      : DateTime.parse(json['finishedAt'] as String),
);

class StagingDashboard extends ConsumerWidget {
  const StagingDashboard({
    super.key,
    required this.observerId,
    this.embedded = false,
  });

  final String observerId;
  final bool embedded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = stagingDashboardProvider(observerId);
    final dashboard = ref.watch(provider);
    final content = SafeArea(
      child: PageBody(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Dashboard',
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
              ),
              IconButton(
                onPressed: dashboard.isLoading
                    ? null
                    : () => ref.invalidate(provider),
                tooltip: 'Refresh dashboard',
                icon: const Icon(Icons.refresh),
              ),
              TextButton(
                onPressed: () async {
                  final confirmed = await confirmAction(
                    context,
                    title: 'Sign out?',
                    description:
                        'Private caches and pending trip events for this account are cleared.',
                    action: 'Sign out',
                  );
                  if (!confirmed || !context.mounted) return;
                  try {
                    await ref.read(tripEventQueueProvider).clear(observerId);
                    await ref.read(stagingAuthProvider).signOut();
                  } catch (error) {
                    if (context.mounted) showMessage(context, error.toString());
                  }
                },
                child: const Text('Sign out'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          dashboard.when(
            loading: () => const LoadingPanel(label: 'Opening your dashboard…'),
            error: (error, _) =>
                ErrorPanel(error, retry: () => ref.invalidate(provider)),
            data: (data) => _DashboardSummary(data, observerId),
          ),
        ],
      ),
    );
    if (embedded) return content;
    return Scaffold(
      appBar: AppBar(
        title: const Text('AstroGaze'),
        actions: [
          IconButton(
            onPressed: dashboard.isLoading
                ? null
                : () => ref.invalidate(provider),
            tooltip: 'Refresh dashboard',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: content,
    );
  }
}

class _DashboardSummary extends StatelessWidget {
  const _DashboardSummary(this.data, this.observerId);

  final ObserverDashboard data;
  final String observerId;

  @override
  Widget build(BuildContext context) {
    final active = data.activeTrip;
    final activePlan = data.activePlan;
    final latest = data.latestTrip;
    final session = data.latestSession;
    final empty =
        active == null &&
        latest == null &&
        session == null &&
        data.savedPlans.isEmpty &&
        data.followedActivity.isEmpty;

    if (empty) {
      return const EmptyPanel(
        title: 'Your dashboard is empty',
        description: 'Plans saved to this account will appear here.',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (active != null) ...[
          const SectionHeading('Active trip'),
          Panel(
            child: ListTile(
              title: Text(_tripPhase(active.phase)),
              subtitle: Text(
                activePlan == null
                    ? dateLabel(context, active.createdAt)
                    : 'Plan version ${activePlan.inputVersion}',
              ),
              trailing: active.id == null
                  ? null
                  : const Icon(Icons.chevron_right),
              onTap: active.id == null
                  ? null
                  : () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => LiveTripPage(
                          observerId: observerId,
                          tripId: active.id!,
                        ),
                      ),
                    ),
            ),
          ),
        ],
        const SectionHeading('Saved plans'),
        if (data.savedPlans.isEmpty) const Text('No saved plans.'),
        for (final plan in data.savedPlans) ...[
          Panel(
            child: ExpansionTile(
              key: ValueKey(plan.id),
              title: Text('Plan from ${dateLabel(context, plan.createdAt)}'),
              subtitle: Text('Version ${plan.inputVersion}'),
              children: [
                _SavedPlanDetails(observerId: observerId, planId: plan.id),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
        if (latest != null) ...[
          const SectionHeading('Latest trip'),
          Panel(
            child: ListTile(
              title: Text(_tripPhase(latest.phase)),
              subtitle: Text(
                dateLabel(context, latest.finishedAt ?? latest.createdAt),
              ),
              trailing: latest.id == null
                  ? null
                  : const Icon(Icons.chevron_right),
              onTap: latest.id == null
                  ? null
                  : () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => LiveTripPage(
                          observerId: observerId,
                          tripId: latest.id!,
                        ),
                      ),
                    ),
            ),
          ),
        ],
        if (session != null) ...[
          const SectionHeading('Latest observing session'),
          Panel(
            child: ListTile(
              title: Text(dateLabel(context, session.startedAt)),
              subtitle: Text(
                '${(session.recordedActiveSeconds / 60).floor()} min observing',
              ),
              trailing: session.id == null
                  ? null
                  : const Icon(Icons.chevron_right),
              onTap: session.id == null
                  ? null
                  : () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => LiveSessionPage(
                          observerId: observerId,
                          sessionId: session.id!,
                        ),
                      ),
                    ),
            ),
          ),
        ],
        if (data.followedActivity.isNotEmpty) ...[
          const SectionHeading('Followed activity'),
          for (final activity in data.followedActivity)
            ListTile(
              title: Text(activity.title),
              subtitle: Text(activity.author),
            ),
        ],
      ],
    );
  }
}

class _SavedPlanDetails extends ConsumerWidget {
  const _SavedPlanDetails({required this.observerId, required this.planId});

  final String observerId;
  final String planId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = _savedPlanProvider((
      observerId: observerId,
      planId: planId,
    ));
    return ref
        .watch(provider)
        .when(
          loading: () => const LoadingPanel(label: 'Opening the saved plan…'),
          error: (error, _) =>
              ErrorPanel(error, retry: () => ref.invalidate(provider)),
          data: (data) => Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SelectableText('Plan ID ${data.plan.id}'),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 20,
                  runSpacing: 12,
                  children: [
                    Metric(
                      'Current version',
                      data.plan.inputVersion.toString(),
                    ),
                    Metric('Targets', data.targets.toString()),
                    Metric('Observing time zone', data.timeZone ?? 'Not set'),
                    Metric('Equipment', data.hasGear ? 'Saved' : 'Not set'),
                    Metric('Site selection', switch (data.siteSelection) {
                      'fixed' => 'Fixed site',
                      'nearby' => 'Nearby search',
                      _ => 'Not set',
                    }),
                  ],
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => LivePlanPage(
                        observerId: observerId,
                        planId: data.plan.id,
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.edit_note),
                  label: const Text('Open plan'),
                ),
              ],
            ),
          ),
        );
  }
}

String _tripPhase(String phase) => switch (phase) {
  'saved' => 'Saved',
  'traveling' => 'Traveling',
  'walking' => 'Walking to the observing site',
  'arrived' => 'Arrived',
  'observing' => 'Observing',
  'paused' => 'Paused',
  'finished' => 'Finished',
  'cancelled' => 'Cancelled',
  _ => 'Status unavailable',
};
