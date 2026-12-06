import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../integration/hosted_workspace.dart';
import '../../shared/models.dart';
import '../../shared/providers.dart';
import '../../shared/repositories.dart';

final flightControllerProvider = Provider((ref) => FlightController(ref));

class FlightController {
  FlightController(this.ref);
  final Ref ref;
  final _busy = <String>{};
  HostedWorkspace? get _hosted => ref.read(hostedWorkspaceProvider);

  Future<void> _send(
    String id,
    Future<void> Function(HostedWorkspace) command,
  ) async {
    if (!_busy.add(id)) return;
    try {
      final hosted = _hosted;
      if (hosted == null) return;
      try {
        await command(hosted);
      } on FeatureException catch (error) {
        if (error.statusCode == 409) {
          await ref.read(workspaceProvider.notifier).reload();
        }
        rethrow;
      }
      await ref.read(workspaceProvider.notifier).reload();
    } finally {
      _busy.remove(id);
    }
  }

  Future<void> travel(String id, String action) =>
      _send(id, (hosted) => hosted.recordTripEvent(id, action));

  Future<void> retry(String id) =>
      _send(id, (hosted) => hosted.retryTripEvent(id));

  Future<void> _update(
    String id,
    ObservationMission Function(ObservationMission, DateTime) change,
  ) async {
    if (!_busy.add(id)) return;
    try {
      final current = ref.read(missionProvider(id));
      if (current == null) {
        throw const FeatureException('This mission is unavailable.');
      }
      final next = change(current, DateTime.now());
      if (next != current) {
        await ref.read(workspaceProvider.notifier).saveMission(next);
      }
    } finally {
      _busy.remove(id);
    }
  }

  Future<void> start(String id) => _hosted != null
      ? travel(id, 'ready')
      : _update(id, (mission, now) {
          if (mission.status != MissionStatus.upcoming ||
              mission.plan == null) {
            return mission;
          }
          return mission.copyWith(
            status: MissionStatus.active,
            startedAt: now,
            runningSince: now,
          );
        });

  Future<void> resume(String id) => _hosted != null
      ? travel(id, 'resume')
      : _update(
          id,
          (mission, now) =>
              mission.status == MissionStatus.active &&
                  mission.runningSince == null
              ? mission.copyWith(runningSince: now)
              : mission,
        );

  Future<void> pause(String id) => _hosted != null
      ? travel(id, 'pause')
      : _update(
          id,
          (mission, now) => mission.status == MissionStatus.active
              ? mission.copyWith(
                  runningSince: null,
                  elapsedSeconds: _elapsed(mission, now),
                )
              : mission,
        );

  Future<void> record(String id, String targetId, TargetOutcome outcome) =>
      _hosted != null
      ? _send(
          id,
          (hosted) => hosted.recordTripEvent(
            id,
            outcome == TargetOutcome.observed ? 'complete' : 'skip',
            targetId: targetId,
          ),
        )
      : _update(id, (mission, now) {
          if (mission.status != MissionStatus.active ||
              mission.runningSince == null ||
              mission.results.any((result) => result.targetId == targetId) ||
              !(mission.plan?.current.targets.any(
                    (slot) => slot.targetId == targetId,
                  ) ??
                  false)) {
            return mission;
          }
          return mission.copyWith(
            results: [
              ...mission.results,
              SessionResult(
                targetId: targetId,
                outcome: outcome,
                recordedAt: now,
              ),
            ],
          );
        });

  Future<void> notes(String id, String notes) => _hosted != null
      ? _send(
          id,
          (hosted) => hosted.recordTripEvent(id, 'note', note: notes.trim()),
        )
      : _update(
          id,
          (mission, _) => mission.status == MissionStatus.active
              ? mission.copyWith(notes: notes)
              : mission,
        );

  Future<void> accept(String id, ScheduleVersion version) => _hosted != null
      ? _send(id, (hosted) => hosted.decideRevision(id, version.number, true))
      : _update(id, (mission, _) {
          final plan = mission.plan;
          if (mission.status != MissionStatus.active ||
              plan == null ||
              plan.current.number + 1 != version.number) {
            throw const FeatureException(
              'The schedule changed. Request a new proposal.',
            );
          }
          if (mission.results.any(
            (result) => version.affectedTargetIds.contains(result.targetId),
          )) {
            throw const FeatureException(
              'An affected target was already logged. Request a new proposal.',
            );
          }
          return mission.copyWith(
            plan: plan.copyWith(versions: [...plan.versions, version]),
          );
        });

  Future<void> finish(String id) => _hosted != null
      ? travel(id, 'finish')
      : _update(id, (mission, now) {
          if (mission.status != MissionStatus.active ||
              mission.startedAt == null ||
              mission.plan == null) {
            return mission;
          }
          final logged = mission.results.map((item) => item.targetId).toSet();
          final original = mission.plan!.versions.first.targets;
          final results = [
            ...mission.results,
            for (final slot in original.where(
              (slot) => !logged.contains(slot.targetId),
            ))
              SessionResult(
                targetId: slot.targetId,
                outcome: TargetOutcome.skipped,
                recordedAt: now,
              ),
          ];
          return mission.copyWith(
            status: MissionStatus.completed,
            runningSince: null,
            results: results,
            session: ObservationSession(
              startedAt: mission.startedAt!,
              endedAt: now,
              elapsedSeconds: _elapsed(mission, now),
              results: results,
              notes: mission.notes,
            ),
          );
        });

  int _elapsed(ObservationMission mission, DateTime now) {
    final started = mission.runningSince;
    if (started == null || now.isBefore(started)) return mission.elapsedSeconds;
    return mission.elapsedSeconds + now.difference(started).inSeconds;
  }
}

List<ScheduledTarget> pendingTargets(ObservationMission mission) {
  final completed = mission.results.map((result) => result.targetId).toSet();
  return mission.plan?.current.targets
          .where((slot) => !completed.contains(slot.targetId))
          .toList() ??
      [];
}

final flightConditionsProvider = FutureProvider.autoDispose
    .family<AtmosphericConditions, String>((ref, id) {
      final mission = ref.read(missionProvider(id));
      if (mission == null) {
        throw const FeatureException('This mission is unavailable.');
      }
      return ref.watch(flightRepositoryProvider).conditions(mission);
    });
