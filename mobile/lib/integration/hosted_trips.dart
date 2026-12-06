part of 'hosted_workspace.dart';

class HostedFlightDeck implements FlightDeckRepository {
  HostedFlightDeck(this.workspace);
  final HostedWorkspace workspace;

  @override
  Future<AtmosphericConditions> conditions(ObservationMission mission) async {
    final live = await workspace.liveTrip(mission.id);
    return weatherFrom(object(live['weather']));
  }

  @override
  Future<ScheduleVersion> propose(ObservationMission mission) =>
      workspace.proposeRevision(mission.id);
}

extension HostedTrips on HostedWorkspace {
  Future<ObservationMission> _missionFrom(
    Json plan,
    Json? summary, {
    String? viewId,
  }) async {
    final id = viewId ?? plan['id'] as String;
    final local = await _local('plan.$id');
    final trip = object(summary?['trip']);
    final session = object(trip['session']);
    final accepted = object(summary?['accepted']);
    final original = object(summary?['original']);
    final phase = trip['phase'];
    final requests = rows(summary?['targets'] ?? plan['targets']);
    final option = accepted.isEmpty ? null : optionFrom(accepted, requests);
    final origin = point(plan['origin']);
    final destination = option?.evaluation.location.coordinates;
    final events = rows(summary?['events']);
    final results = <SessionResult>[];
    final requestsById = {
      for (final row in requests) row['id']: row['targetId'] as String,
    };
    for (final kind in ['complete', 'skip']) {
      for (final event in events.where((e) => e['kind'] == kind)) {
        final target = requestsById[event['planTargetId']];
        final at = instant(event['occurredAt']);
        if (target != null && at != null) {
          results.add(
            SessionResult(
              targetId: target,
              recordedAt: at,
              outcome: kind == 'complete'
                  ? TargetOutcome.observed
                  : TargetOutcome.skipped,
            ),
          );
        }
      }
    }
    final note =
        events.where((e) => e['kind'] == 'note').lastOrNull?['note']
            as String? ??
        '';
    final started = instant(session['startedAt']);
    final ended = instant(session['endedAt']);
    final elapsed = (session['recordedActiveSeconds'] as num?)?.round() ?? 0;
    final version = trip['scheduleVersion'] as int? ?? 1;
    final schedule = option == null
        ? null
        : ObservationPlan(
            source: DataSource.backend,
            versions: [
              ScheduleVersion(
                number: 1,
                createdAt: instant(trip['createdAt']) ?? DateTime.now(),
                reason: 'Original accepted schedule',
                targets: slotsFor(original, requests),
              ),
              if (version != 1)
                ScheduleVersion(
                  number: version,
                  createdAt: instant(trip['lastEventAt']) ?? DateTime.now(),
                  reason: 'Current backend schedule',
                  targets: option.schedule.targets,
                ),
            ],
          );
    if (trip.isNotEmpty) {
      _trips[id] = trip;
      _tripTargets[id] = requests;
    }
    for (final row in rows(summary?['catalogue'])) {
      final target = catalogueTarget(row);
      _catalogue[target.id] = target;
    }
    final selection = object(plan['siteSelection']);
    var siteName = option?.evaluation.location.name;
    if (siteName == null && selection['siteId'] is String) {
      final site = await get('/sites/${selection['siteId']}');
      siteName = site['name'] as String?;
    }
    final snapshot = object(summary?['gear']).isNotEmpty
        ? object(summary?['gear'])
        : rows(plan['gearSnapshots']).firstWhere(
            (g) => g['id'] == plan['currentGearId'],
            orElse: () => {},
          );
    final profile = snapshot.isEmpty
        ? null
        : _equipmentProfile({
            ...snapshot,
            'id': snapshot['profileId'] ?? snapshot['id'],
            'name':
                _managedGear[snapshot['profileId']]?['name'] ??
                object(snapshot['configuration'])['instrumentType'] ??
                'Saved equipment',
          });
    final weather = object(accepted['outbound']);
    final start =
        instant(plan['earliestDepartureAt']) ??
        instant(plan['createdAt']) ??
        DateTime.now();
    final end =
        instant(plan['latestFinishAt'] ?? plan['latestReturnAt']) ??
        start.add(const Duration(hours: 3));
    final duration = end.difference(start).inMinutes;
    return ObservationMission(
      id: id,
      requirements: ObservationRequirements(
        name: local['name'] as String? ?? siteName ?? 'Observing plan',
        start: start,
        end: end,
        minutes: duration > 0 ? duration : 120,
        origin: origin,
        mode:
            requests.isNotEmpty &&
                requests.every((r) => r['technique'] == 'photo')
            ? ObservationMode.astrophotography
            : ObservationMode.visual,
        locationMode: selection['mode'] == 'nearby'
            ? LocationMode.alternatives
            : LocationMode.exact,
        maxTravelKm: (plan['maxTravelMinutes'] as num?)?.toDouble(),
        accessibility: plan['accessNeeds'] as String? ?? '',
      ),
      status: switch (phase) {
        'observing' || 'paused' => MissionStatus.active,
        'finished' || 'cancelled' => MissionStatus.completed,
        'saved' ||
        'traveling' ||
        'walking' ||
        'arrived' => MissionStatus.upcoming,
        _ => MissionStatus.draft,
      },
      targets: rows(plan['targets']).map(targetRequest).toList(),
      equipment: profile,
      selectedLocation: option,
      plan: schedule,
      checklist: EquipmentChecklist.fromJson(object(local['checklist'])),
      trip: origin != null && destination != null
          ? Trip(
              origin: origin,
              destination: destination,
              distanceKm: option?.distanceKm,
              durationMinutes: (weather['durationSeconds'] as num?) == null
                  ? null
                  : ((weather['durationSeconds'] as num) / 60).round(),
              arrival: instant(
                events
                    .where((event) => event['kind'] == 'arrive')
                    .lastOrNull?['occurredAt'],
              ),
            )
          : null,
      startedAt: started,
      runningSince: instant(session['activeSince']),
      elapsedSeconds: elapsed,
      results: results,
      notes: note,
      session: started != null && ended != null
          ? ObservationSession(
              startedAt: started,
              endedAt: ended,
              elapsedSeconds: elapsed,
              results: results,
              notes: local['privateNotes'] as String? ?? note,
              photoPaths: strings(local['photos']),
            )
          : null,
    );
  }

  String? tripPhase(String missionId) => _trips[missionId]?['phase'] as String?;
  String? missionForTrip(String tripId) => _trips.entries
      .where((entry) => entry.value['id'] == tripId)
      .firstOrNull
      ?.key;

  String _tripPath(String missionId) {
    final tripId = _trips[missionId]?['id'];
    if (tripId is! String) {
      throw const FeatureException('This trip is unavailable.');
    }
    return '/trips/$tripId';
  }

  Future<Json> liveTrip(String id) => get('${_tripPath(id)}/live');

  Future<ScheduleVersion> proposeRevision(String id) async {
    final version = _trips[id]?['scheduleVersion'];
    final proposal = await write('POST', '${_tripPath(id)}/revisions', {
      'expectedScheduleVersion': version,
      'fromAt': DateTime.now().toUtc().toIso8601String(),
      'reason': 'Observer requested a schedule review',
    });
    return ScheduleVersion(
      number: proposal['version'] as int,
      createdAt: instant(proposal['fromAt']) ?? DateTime.now(),
      reason: proposal['reason'] as String,
      targets: slotsFor(object(proposal['schedule']), _tripTargets[id] ?? []),
    );
  }

  Future<void> decideRevision(String id, int version, bool accept) async {
    await write('POST', '${_tripPath(id)}/revisions/$version/decision', {
      'expectedScheduleVersion': _trips[id]?['scheduleVersion'],
      'decision': accept ? 'accept' : 'decline',
    });
  }

  Future<void> recordTripEvent(
    String id,
    String kind, {
    String? targetId,
    String? note,
  }) async {
    final match = _tripTargets[id]?.firstWhere(
      (row) => row['targetId'] == targetId,
      orElse: () => {},
    );
    if (targetId != null && match?['id'] == null) {
      throw const FeatureException(
        'This target is unavailable in the accepted plan.',
      );
    }
    final path = _tripPath(id);
    final slot = 'pending.${_trips[id]!['id']}';
    final pending = await _local(slot);
    if (pending.isNotEmpty &&
        (pending['kind'] != kind ||
            pending['planTargetId'] != match?['id'] ||
            pending['note'] != note)) {
      throw FeatureException(
        'Retry the pending ${pending['kind']} action before sending another one.',
      );
    }
    final event = pending.isNotEmpty
        ? pending
        : {
            'clientEventId': newUuid(),
            'occurredAt': DateTime.now().toUtc().toIso8601String(),
            'kind': kind,
            if (targetId != null) 'planTargetId': match!['id'],
            'note': ?note,
          };
    await _commitTripEvent(path, slot, event);
  }

  Future<bool> hasPendingTripEvent(String id) async {
    final trip = _trips[id];
    return trip != null && (await _local('pending.${trip['id']}')).isNotEmpty;
  }

  Future<void> retryTripEvent(String id) async {
    final path = _tripPath(id);
    final slot = 'pending.${_trips[id]!['id']}';
    final pending = await _local(slot);
    if (pending.isNotEmpty) await _commitTripEvent(path, slot, pending);
  }

  Future<void> _commitTripEvent(String path, String slot, Json event) async {
    final key = _key(slot);
    await preferences.setString(key, jsonEncode(event));
    try {
      await write('POST', '$path/events', event);
      await preferences.remove(key);
    } on FeatureException catch (error) {
      if (error.statusCode == 409 ||
          error.statusCode == 422 ||
          error.statusCode == 404) {
        await preferences.remove(key);
      }
      rethrow;
    }
  }
}
