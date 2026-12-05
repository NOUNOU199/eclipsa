import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets.dart';
import '../../shared/providers.dart';
import '../../shared/repositories.dart';
import 'api_models.dart';
import 'event_queue.dart';
import 'live_api.dart';
import 'live_sharing.dart';
import 'live_widgets.dart';

typedef TripKey = ({String observerId, String tripId});

final tripListProvider = FutureProvider.autoDispose
    .family<List<TripDto>, String>((ref, observerId) {
      final token = CancelToken();
      ref.onDispose(token.cancel);
      return ref.watch(liveApiProvider).trips(observerId);
    }, retry: serviceRetry);

final liveTripProvider = FutureProvider.autoDispose.family<LiveDto, TripKey>((
  ref,
  key,
) {
  final token = CancelToken();
  ref.onDispose(token.cancel);
  return ref.watch(liveApiProvider).live(key.observerId, key.tripId);
}, retry: serviceRetry);

final tripSummaryProvider = FutureProvider.autoDispose
    .family<SummaryDto, TripKey>((ref, key) {
      final token = CancelToken();
      ref.onDispose(token.cancel);
      return ref.watch(liveApiProvider).tripSummary(key.observerId, key.tripId);
    }, retry: serviceRetry);

final pendingEventsProvider = FutureProvider.autoDispose
    .family<List<PendingTripEvent>, TripKey>((ref, key) {
      return ref
          .watch(tripEventQueueProvider)
          .loadTrip(key.observerId, key.tripId);
    });

class LiveTripPage extends ConsumerStatefulWidget {
  const LiveTripPage({
    super.key,
    required this.observerId,
    required this.tripId,
  });

  final String observerId;
  final String tripId;

  @override
  ConsumerState<LiveTripPage> createState() => _LiveTripPageState();
}

class _LiveTripPageState extends ConsumerState<LiveTripPage>
    with WidgetsBindingObserver {
  bool _busy = false;
  bool _syncing = false;

  TripKey get _key => (observerId: widget.observerId, tripId: widget.tripId);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncQueued());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _syncQueued();
  }

  /// Replays queued events after a restart or when the app returns to the
  /// foreground. The server keys each event by its stable `clientEventId`, so
  /// retrying an already-acknowledged action is safe.
  Future<void> _syncQueued() async {
    if (_syncing || _busy) return;
    _syncing = true;
    try {
      final queued = await ref
          .read(tripEventQueueProvider)
          .loadTrip(widget.observerId, widget.tripId);
      if (queued.isEmpty || !mounted) return;
      final result = await ref
          .read(eventSyncProvider)
          .flush(widget.observerId, widget.tripId);
      if (!mounted) return;
      ref.invalidate(pendingEventsProvider(_key));
      if (result.sent > 0 || result.error != null) {
        ref.invalidate(liveTripProvider(_key));
      }
      if (result.error?.statusCode == 409) {
        showMessage(
          context,
          'The trip changed on another device. Reloaded the live state.',
        );
      }
    } finally {
      _syncing = false;
    }
  }

  Future<void> _act(
    String kind, {
    String? planTargetId,
    String? note,
    HorizonSectorDto? sector,
  }) async {
    if (_busy || _syncing) return;
    setState(() => _busy = true);
    final queue = ref.read(tripEventQueueProvider);
    final sync = ref.read(eventSyncProvider);
    try {
      final event = PendingTripEvent(
        clientEventId: newClientEventId(),
        tripId: widget.tripId,
        kind: kind,
        occurredAt: DateTime.now().toUtc(),
        planTargetId: planTargetId,
        note: note,
        sector: sector,
      );
      await queue.enqueue(widget.observerId, event);
      final result = await sync.flush(widget.observerId, widget.tripId);
      if (!mounted) return;
      final error = result.error;
      final queuedLocally =
          result.pending > 0 &&
          error != null &&
          (error.offline ||
              error.transient ||
              (error.statusCode != null &&
                  (error.statusCode == 429 || error.statusCode! >= 500)));
      if (error?.statusCode == 409) {
        showMessage(
          context,
          'The trip changed on another device. Reloading the live state.',
        );
      } else if (queuedLocally) {
        showMessage(
          context,
          'Event saved on this device. ${result.pending} event(s) waiting to sync.',
        );
      } else if (error != null) {
        showMessage(context, error.message);
      }
      // Keep the last live snapshot visible while offline; it is the only
      // accepted schedule available until the queue drains.
      if (!queuedLocally) ref.invalidate(liveTripProvider(_key));
      ref.invalidate(pendingEventsProvider(_key));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _noteDialog() async {
    final controller = TextEditingController();
    final note = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add a note'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Save note'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (note != null && note.isNotEmpty) await _act('note', note: note);
  }

  Future<void> _obstructionDialog() async {
    final from = TextEditingController();
    final to = TextEditingController();
    final altitude = TextEditingController(text: '10');
    final sector = await showDialog<HorizonSectorDto>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Report an obstruction'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: from,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Azimuth from (°)'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: to,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Azimuth to (°)'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: altitude,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Minimum clear altitude (°)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final fromValue = double.tryParse(from.text);
              final toValue = double.tryParse(to.text);
              final altitudeValue = double.tryParse(altitude.text);
              if (fromValue == null ||
                  toValue == null ||
                  altitudeValue == null) {
                return;
              }
              Navigator.pop(context, (
                azimuthFromDeg: fromValue,
                azimuthToDeg: toValue,
                minimumClearAltitudeDeg: altitudeValue,
              ));
            },
            child: const Text('Report'),
          ),
        ],
      ),
    );
    from.dispose();
    to.dispose();
    altitude.dispose();
    if (sector != null) await _act('reportObstruction', sector: sector);
  }

  Future<void> _completeTarget(
    List<({String id, String label})> targets,
  ) async {
    final chosen = await showDialog<({String id, String label})>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Complete target'),
        children: [
          for (final target in targets)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, target),
              child: Text(target.label),
            ),
        ],
      ),
    );
    if (chosen != null) await _act('complete', planTargetId: chosen.id);
  }

  Future<void> _skipTarget(List<({String id, String label})> targets) async {
    final chosen = await showDialog<({String id, String label})>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Skip target'),
        children: [
          for (final target in targets)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, target),
              child: Text(target.label),
            ),
        ],
      ),
    );
    if (chosen != null) await _act('skip', planTargetId: chosen.id);
  }

  Future<void> _startExposure(List<({String id, String label})> targets) async {
    final chosen = await showDialog<({String id, String label})>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Start exposure'),
        children: [
          for (final target in targets)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, target),
              child: Text(target.label),
            ),
        ],
      ),
    );
    if (chosen != null) await _act('startExposure', planTargetId: chosen.id);
  }

  Future<void> _decide(RevisionDto revision, bool accept) async {
    try {
      await ref
          .read(liveApiProvider)
          .decideRevision(widget.observerId, widget.tripId, revision.version, {
            'expectedScheduleVersion':
                ref
                    .read(liveTripProvider(_key))
                    .asData
                    ?.value
                    .trip
                    .scheduleVersion ??
                1,
            'decision': accept ? 'accept' : 'decline',
          });
      if (!mounted) return;
      showMessage(
        context,
        accept ? 'Revision accepted.' : 'Revision declined.',
      );
      ref.invalidate(liveTripProvider(_key));
    } on FeatureException catch (error) {
      if (mounted) showMessage(context, error.message);
    }
  }

  Future<void> _proposeRevision() async {
    final controller = TextEditingController(text: 'Conditions changed');
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Request a revised schedule'),
        content: TextField(controller: controller),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Request revision'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (reason == null || reason.isEmpty) return;
    final live = ref.read(liveTripProvider(_key)).asData?.value;
    if (live == null) return;
    try {
      await ref
          .read(liveApiProvider)
          .proposeRevision(widget.observerId, widget.tripId, {
            'expectedScheduleVersion': live.trip.scheduleVersion ?? 1,
            'fromAt': DateTime.now().toUtc().toIso8601String(),
            'reason': reason,
          });
      if (!mounted) return;
      showMessage(context, 'Revision requested.');
      ref.invalidate(liveTripProvider(_key));
    } on FeatureException catch (error) {
      if (mounted) showMessage(context, error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final live = ref.watch(liveTripProvider(_key));
    final pending = ref.watch(pendingEventsProvider(_key));
    return Scaffold(
      appBar: AppBar(
        title: const Text('Flight Deck'),
        actions: [
          IconButton(
            tooltip: 'Refresh live state',
            onPressed: () => ref.invalidate(liveTripProvider(_key)),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: LiveAsync(
          value: live,
          retry: () => ref.invalidate(liveTripProvider(_key)),
          loadingLabel: 'Loading the live trip…',
          builder: (live) => _buildLive(context, live, pending),
        ),
      ),
    );
  }

  Widget _buildLive(
    BuildContext context,
    LiveDto live,
    AsyncValue<List<PendingTripEvent>> pending,
  ) {
    final trip = live.trip;
    final phase = trip.phase ?? 'saved';
    final timeZone = trip.timeZone;
    final targets = <({String id, String label})>[
      for (final slot in live.accepted.slots)
        if (slot.kind == 'observe')
          if (slot.planTargetId case final id?) (id: id, label: shortId(id)),
    ];
    final uniqueTargets = <String, ({String id, String label})>{
      for (final target in targets) target.id: target,
    }.values.toList();
    final exposureTarget = trip.exposure?.planTargetId;
    final actionableTargets = exposureTarget == null
        ? uniqueTargets
        : [
            for (final target in uniqueTargets)
              if (target.id == exposureTarget) target,
          ];
    final nameFor = {
      for (final target in uniqueTargets) target.id: target.label,
    };
    final exposureActive = trip.exposure != null;
    return LivePage(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                titleCase(phase),
                style: Theme.of(context).textTheme.headlineLarge,
              ),
            ),
            LiveBadge(label: 'Schedule v${trip.scheduleVersion ?? 1}'),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Site: ${live.accepted.site.name} · ${live.accepted.site.private ? 'Private pin' : 'Catalogue'}',
        ),
        if (live.pointing case final pointing?)
          Text(
            'Pointing ${pointing.altitudeDeg.toStringAsFixed(0)}° altitude · '
            '${pointing.azimuthDeg.toStringAsFixed(0)}° azimuth',
          ),
        if (live.usableMinutes != null)
          Text('Usable minutes remaining: ${live.usableMinutes}'),
        if (live.now case final now?)
          Text(
            'Now: ${titleCase(now.kind)}'
            '${now.planTargetId == null ? '' : ' · ${nameFor[now.planTargetId] ?? shortId(now.planTargetId!)}'}'
            ' · until ${liveDate(now.endsAt, timeZone: timeZone)}',
          ),
        if (live.next case final next?)
          Text(
            'Next: ${titleCase(next.kind)}'
            '${next.planTargetId == null ? '' : ' · ${nameFor[next.planTargetId] ?? shortId(next.planTargetId!)}'}'
            ' · from ${liveDate(next.startsAt, timeZone: timeZone)}',
          ),
        if (trip.session case final session?)
          Text(
            'Session active since ${liveDate(session.activeSince ?? session.startedAt, timeZone: timeZone)} · '
            '${(session.recordedActiveSeconds / 60).floor()} min recorded',
          ),
        if (live.weather case final weather?) ...[
          Text(
            'Weather: ${observationalSummary(weather)}'
            '${live.weatherAgeSeconds == null ? '' : ' · ${(live.weatherAgeSeconds! / 60).floor()} min old'}',
          ),
          if (weather.measurements case final m?)
            if (m.dewPointC != null || m.gustSpeedKmh != null)
              Text(
                [
                  if (m.dewPointC case final dew?)
                    'Dew point ${dew.toStringAsFixed(1)} °C',
                  if (m.gustSpeedKmh case final gust?)
                    'Gusts ${gust.toStringAsFixed(1)} km/h',
                ].join(' · '),
              ),
        ],
        if (live.equipmentActions.isNotEmpty)
          Text('Gear advice: ${live.equipmentActions.join(' · ')}'),
        if (live.warnings.isNotEmpty) ...[
          const SizedBox(height: 8),
          for (final warning in live.warnings)
            Text(
              '⚠ $warning',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ],
        pending.maybeWhen(
          data: (events) => events.isEmpty
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    '${events.length} event(s) pending synchronization.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
          orElse: () => const SizedBox.shrink(),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (phase == 'saved') ...[
              FilledButton(
                onPressed: _busy ? null : () => _act('depart'),
                child: const Text('Depart'),
              ),
              OutlinedButton(
                onPressed: _busy ? null : () => _act('arrive'),
                child: const Text('Already there'),
              ),
            ],
            if (phase == 'traveling') ...[
              OutlinedButton(
                onPressed: _busy ? null : () => _act('reachParking'),
                child: const Text('Reach parking'),
              ),
              FilledButton(
                onPressed: _busy ? null : () => _act('arrive'),
                child: const Text('Arrive'),
              ),
            ],
            if (phase == 'walking')
              FilledButton(
                onPressed: _busy ? null : () => _act('arrive'),
                child: const Text('Arrive'),
              ),
            if (phase == 'arrived')
              FilledButton(
                onPressed: _busy ? null : () => _act('ready'),
                child: const Text('Ready'),
              ),
            if (phase == 'observing') ...[
              OutlinedButton(
                onPressed: _busy || exposureActive ? null : () => _act('pause'),
                child: const Text('Pause'),
              ),
              OutlinedButton(
                onPressed: _busy
                    ? null
                    : () => trip.exposure == null
                          ? _startExposure(uniqueTargets)
                          : _act('interruptExposure'),
                child: Text(
                  trip.exposure == null
                      ? 'Start exposure'
                      : 'Interrupt exposure',
                ),
              ),
              OutlinedButton(
                onPressed: _busy || actionableTargets.isEmpty
                    ? null
                    : () => _completeTarget(actionableTargets),
                child: const Text('Complete target'),
              ),
              OutlinedButton(
                onPressed: _busy || exposureActive || uniqueTargets.isEmpty
                    ? null
                    : () => _skipTarget(uniqueTargets),
                child: const Text('Skip target'),
              ),
              OutlinedButton(
                onPressed: _busy ? null : _noteDialog,
                child: const Text('Note'),
              ),
              OutlinedButton(
                onPressed: _busy ? null : _obstructionDialog,
                child: const Text('Report obstruction'),
              ),
              FilledButton(
                onPressed: _busy || exposureActive
                    ? null
                    : () => _act('finish'),
                child: const Text('Finish'),
              ),
              if (exposureActive)
                Text(
                  'Interrupt or complete the running exposure before pausing, skipping, finishing, or cancelling.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
            ],
            if (phase == 'paused') ...[
              FilledButton(
                onPressed: _busy ? null : () => _act('resume'),
                child: const Text('Resume'),
              ),
              OutlinedButton(
                onPressed: _busy ? null : () => _act('finish'),
                child: const Text('Finish'),
              ),
            ],
            if (phase != 'finished' && phase != 'cancelled')
              OutlinedButton(
                onPressed: _busy || exposureActive
                    ? null
                    : () => _act('cancel'),
                child: const Text('Cancel trip'),
              ),
            if (phase == 'finished' || phase == 'cancelled')
              OutlinedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => LiveTripSummaryPage(
                      observerId: widget.observerId,
                      tripId: widget.tripId,
                    ),
                  ),
                ),
                child: const Text('Open summary'),
              ),
          ],
        ),
        const SizedBox(height: 18),
        if (live.pending case final pendingRevision?) ...[
          const SectionHeading('Pending revision'),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Revision ${pendingRevision.version} · ${pendingRevision.reason}',
                ),
                Text(
                  'From ${liveDate(pendingRevision.fromAt, timeZone: timeZone)}',
                ),
                const SizedBox(height: 8),
                Text(
                  'Proposed slots: ${pendingRevision.schedule.slots.length}',
                ),
                for (final slot in pendingRevision.schedule.slots.take(8))
                  Text(
                    '${liveDate(slot.startsAt, timeZone: timeZone)} – ${liveDate(slot.endsAt, timeZone: timeZone)} · '
                    '${titleCase(slot.kind)}'
                    '${slot.planTargetId == null ? '' : ' · ${nameFor[slot.planTargetId] ?? shortId(slot.planTargetId!)}'}',
                  ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    FilledButton(
                      onPressed: () => _decide(pendingRevision, true),
                      child: const Text('Accept revision'),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: () => _decide(pendingRevision, false),
                      child: const Text('Decline'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ] else if (phase == 'observing' || phase == 'paused') ...[
          const SectionHeading('Schedule revision'),
          OutlinedButton(
            onPressed: _busy ? null : _proposeRevision,
            child: const Text('Request revised schedule'),
          ),
        ],
        const SectionHeading('Accepted schedule'),
        if (live.accepted.slots.isEmpty)
          const Text('No slots in the accepted schedule.'),
        for (final slot in live.accepted.slots)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              '${liveDate(slot.startsAt, timeZone: timeZone)} – ${liveDate(slot.endsAt, timeZone: timeZone)}',
            ),
            subtitle: Text(
              '${titleCase(slot.kind)}'
              '${slot.planTargetId == null ? '' : ' · ${nameFor[slot.planTargetId] ?? shortId(slot.planTargetId!)}'}',
            ),
            leading: Icon(
              slot.kind == 'observe'
                  ? Icons.visibility_outlined
                  : Icons.schedule,
            ),
          ),
        const SizedBox(height: 16),
        if (trip.session?.id case final sessionId?)
          FilledButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => LiveSessionSharePage(
                  observerId: widget.observerId,
                  sessionId: sessionId,
                ),
              ),
            ),
            icon: const Icon(Icons.share_outlined),
            label: const Text('Review and share this session'),
          ),
      ],
    );
  }
}

class LiveTripSummaryPage extends ConsumerWidget {
  const LiveTripSummaryPage({
    super.key,
    required this.observerId,
    required this.tripId,
  });

  final String observerId;
  final String tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = (observerId: observerId, tripId: tripId);
    final summary = ref.watch(tripSummaryProvider(key));
    return Scaffold(
      appBar: AppBar(title: const Text('Trip summary')),
      body: SafeArea(
        child: LiveAsync(
          value: summary,
          retry: () => ref.invalidate(tripSummaryProvider(key)),
          loadingLabel: 'Loading the private summary…',
          builder: (summary) {
            final timeZone = summary.trip.timeZone;
            return LivePage(
              children: [
                Text(
                  '${titleCase(summary.trip.phase ?? 'finished')} trip',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                Text(
                  'Created ${liveDate(summary.trip.createdAt, timeZone: timeZone)}',
                ),
                if (summary.trip.finishedAt != null)
                  Text(
                    'Finished ${liveDate(summary.trip.finishedAt, timeZone: timeZone)}',
                  ),
                const SizedBox(height: 14),
                const SectionHeading('Targets'),
                for (final target in summary.targets)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(target.name ?? shortId(target.targetId)),
                    subtitle: Text(
                      '${target.requiredMinutes ?? 0} min · priority ${target.priority ?? 3}',
                    ),
                  ),
                if (summary.trip.completed.isNotEmpty ||
                    summary.trip.skipped.isNotEmpty) ...[
                  const SectionHeading('Recorded target outcomes'),
                  for (final id in summary.trip.completed)
                    Text('Completed · ${shortId(id)}'),
                  for (final id in summary.trip.skipped)
                    Text('Skipped · ${shortId(id)}'),
                ],
                const SectionHeading('Original schedule'),
                if (summary.original.slots.isEmpty)
                  const Text('No original comparator schedule.')
                else
                  for (final slot in summary.original.slots)
                    Text(
                      '${liveDate(slot.startsAt, timeZone: timeZone)} – '
                      '${liveDate(slot.endsAt, timeZone: timeZone)} · '
                      '${titleCase(slot.kind)}',
                    ),
                const SectionHeading('Accepted schedule'),
                if (summary.accepted.slots.isEmpty)
                  const Text('No accepted slots.')
                else
                  for (final slot in summary.accepted.slots)
                    Text(
                      '${liveDate(slot.startsAt, timeZone: timeZone)} – '
                      '${liveDate(slot.endsAt, timeZone: timeZone)} · '
                      '${titleCase(slot.kind)}',
                    ),
                const SectionHeading('Events'),
                if (summary.events.isEmpty) const Text('No events recorded.'),
                for (final event in summary.events)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: Text(
                      titleCase(event.kind.replaceAll('Exposure', ' exposure')),
                    ),
                    subtitle: Text(
                      liveDate(event.occurredAt, timeZone: timeZone),
                    ),
                  ),
                if (summary.revisions.isNotEmpty) ...[
                  const SectionHeading('Revisions'),
                  for (final revision in summary.revisions)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        'Revision ${revision.version} · ${revision.status}',
                      ),
                      subtitle: Text(revision.reason),
                    ),
                ],
                if (summary.trip.session?.id case final sessionId?)
                  FilledButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => LiveSessionSharePage(
                          observerId: observerId,
                          sessionId: sessionId,
                        ),
                      ),
                    ),
                    icon: const Icon(Icons.share_outlined),
                    label: const Text('Review and share this session'),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
