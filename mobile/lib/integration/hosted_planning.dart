part of 'hosted_workspace.dart';

class _SelectedRun {
  const _SelectedRun(this.id, this.version, this.options);
  final String id;
  final int version;
  final Map<CandidateLocation, String> options;
}

Json _gear(EquipmentProfile? profile) {
  final items = profile?.items ?? const <Equipment>[];
  final types = <String>{
    for (final item in items)
      if (item.kind == EquipmentKind.camera)
        'camera'
      else if (item.kind == EquipmentKind.telescope)
        'telescope',
  };
  return {
    'instrumentType': types.contains('telescope')
        ? 'telescope'
        : types.firstOrNull ?? (items.isEmpty ? 'nakedEye' : 'other'),
    'instrumentTypes': types.toList(),
    'setupMinutes': items.isEmpty ? 0 : 10,
    'slewSeconds': items.isEmpty ? 0 : 30,
    'accessories': items.map((item) => item.name).toList(),
  };
}

class HostedRecommendation implements RecommendationRepository {
  HostedRecommendation(this.workspace);
  final HostedWorkspace workspace;

  @override
  Future<LocationRecommendation> recommend(ObservationMission mission) async {
    final plan = await workspace._saveDraft(mission, completing: true);
    final run = await workspace
        .write('POST', '/plans/${mission.id}/recommendations', {
          'expectedVersion': plan['inputVersion'],
          'weather': 'live',
          'packMinutes': 10,
          'candidateLimit': 3,
        });
    for (final row in rows(run['catalogue'])) {
      final target = catalogueTarget(row);
      workspace._catalogue[target.id] = target;
    }
    final requests = rows(object(run['plan'])['targets']);
    final options = {
      for (final row in rows(run['options']))
        optionFrom(row, requests): row['id'] as String,
    };
    workspace._runs[mission.id] = _SelectedRun(
      run['id'] as String,
      plan['inputVersion'] as int,
      options,
    );
    return LocationRecommendation(
      origin: mission.requirements.origin!,
      mode: mission.requirements.locationMode,
      candidates: options.keys.toList(),
    );
  }
}

class HostedPlanPreview implements ObservationPlanRepository {
  @override
  Future<ObservationPlan> create(CandidateLocation location) async =>
      ObservationPlan(
        source: DataSource.backend,
        versions: [
          ScheduleVersion(
            number: 1,
            createdAt: DateTime.now(),
            reason: 'Selected from the backend comparison',
            targets: location.schedule.targets,
          ),
        ],
      );
}

extension HostedPlanning on HostedWorkspace {
  Json _target(TargetRequest target, ObservationMode mode) => {
    'targetId': target.targetId,
    'technique': mode == ObservationMode.astrophotography ? 'photo' : 'visual',
    'priority': switch (target.priority) {
      Priority.high => 5,
      Priority.medium => 3,
      Priority.low => 1,
    },
    'mustSee': target.priority == Priority.high,
    'requiredMinutes': target.minutes,
  };

  Future<Json> _saveDraft(
    ObservationMission mission, {
    bool completing = false,
  }) async {
    final id = mission.id;
    final previous = _plans[id];
    final expected = _editingVersions[id] ?? previous?['inputVersion'];
    if (previous != null && expected != previous['inputVersion']) {
      throw const FeatureException(
        'This plan changed on another device. Reopen it before editing.',
        statusCode: 409,
      );
    }
    final req = mission.requirements;
    if (req.end.isBefore(req.start) || req.end.isAtSameMomentAs(req.start)) {
      throw const FeatureException('Choose an end time after the start.');
    }
    if (req.mode == ObservationMode.both) {
      throw const FeatureException(
        'Choose visual or astrophotography before saving.',
      );
    }
    final origin = req.origin;
    final oldOrigin = point(previous?['origin']);
    final oldMode = object(previous?['siteSelection'])['mode'];
    final sameMode = req.locationMode == LocationMode.exact
        ? oldMode == 'fixed'
        : oldMode == 'nearby';
    final sameSite =
        sameMode &&
        oldOrigin == origin &&
        (req.locationMode == LocationMode.exact ||
            (previous?['maxTravelMinutes'] as num?)?.toDouble() ==
                req.maxTravelKm);
    final dateChanged =
        previous == null ||
        !req.start.isAtSameMomentAs(
          instant(previous['earliestDepartureAt']) ?? DateTime(1900),
        ) ||
        !req.end.isAtSameMomentAs(
          instant(previous['latestFinishAt'] ?? previous['latestReturnAt']) ??
              DateTime(1900),
        );
    final priorTargets = rows(previous?['targets']);
    final targetMap = {
      for (final target in mission.targets)
        target.targetId: _target(target, req.mode),
    };
    final oldCatalogIds = priorTargets.map((row) => row['targetId']).toSet();
    final additions = [
      for (final item in targetMap.entries)
        if (!oldCatalogIds.contains(item.key)) item.value,
    ];
    final edits = <Json>[];
    final removals = <String>[];
    for (final old in priorTargets) {
      final next = targetMap[old['targetId']];
      if (next == null) {
        removals.add(old['id'] as String);
      } else {
        final original = targetRequest(old);
        final edited = mission.targets.firstWhere(
          (value) => value.targetId == original.targetId,
        );
        final originalMode =
            priorTargets.isNotEmpty &&
                priorTargets.every((row) => row['technique'] == 'photo')
            ? ObservationMode.astrophotography
            : ObservationMode.visual;
        final changed = <String, dynamic>{
          if (edited.priority != original.priority ||
              (completing && old['priority'] == null))
            'priority': next['priority'],
          if (edited.priority != original.priority ||
              (completing && old['mustSee'] == null))
            'mustSee': next['mustSee'],
          if (edited.minutes != original.minutes ||
              (completing && old['requiredMinutes'] == null))
            'requiredMinutes': next['requiredMinutes'],
          if (req.mode != originalMode ||
              (completing && old['technique'] == null))
            'technique': next['technique'],
        };
        if (changed.isNotEmpty) edits.add({'id': old['id'], ...changed});
      }
    }
    final snapshot = rows(previous?['gearSnapshots']).firstWhere(
      (g) => g['id'] == previous?['currentGearId'],
      orElse: () => {},
    );
    final selectedGear = mission.equipment?.id;
    final unchangedGear =
        previous != null &&
        snapshot.isNotEmpty &&
        (selectedGear == snapshot['profileId'] ||
            selectedGear == previous['currentGearId']);
    final body = <String, dynamic>{
      if (previous == null || oldOrigin != origin)
        'origin': origin == null ? null : coordinates(origin),
      if (dateChanged) ...{
        'timeZone': previous?['timeZone'] ?? observingZone,
        'earliestDepartureAt': req.start.toUtc().toIso8601String(),
        'latestFinishAt': req.end.toUtc().toIso8601String(),
        'latestReturnAt': null,
        if (previous != null) 'candidateNights': [],
      },
      if (!sameSite || previous == null) ...{
        'siteSelection': origin == null
            ? null
            : req.locationMode == LocationMode.exact
            ? {
                'mode': 'privatePin',
                ...coordinates(origin),
                'name': req.name.trim().isEmpty
                    ? 'Observing point'
                    : req.name.trim().substring(
                        0,
                        req.name.trim().length.clamp(0, 200).toInt(),
                      ),
              }
            : {'mode': 'nearby', 'radiusKm': req.maxTravelKm ?? 30},
        'maxTravelMinutes': req.locationMode == LocationMode.alternatives
            ? (req.maxTravelKm ?? 30).ceil()
            : null,
      },
      if (previous?['accessNeeds'] !=
          (req.accessibility.isEmpty ? null : req.accessibility))
        'accessNeeds': req.accessibility.isEmpty ? null : req.accessibility,
      if (!unchangedGear)
        'gear': _managedGear.containsKey(selectedGear)
            ? {'profileId': selectedGear}
            : {'configuration': _gear(mission.equipment)},
    };
    late final Json saved;
    if (previous == null) {
      saved = await write('POST', '/plans', {
        ...body,
        'clientId': id,
        'targets': targetMap.values.toList(),
      });
    } else if (body.isNotEmpty ||
        additions.isNotEmpty ||
        edits.isNotEmpty ||
        removals.isNotEmpty) {
      saved = await write('PATCH', '/plans/$id', {
        ...body,
        // Web falls back to the shared fields when its editor-only state is stale.
        'editorState': null,
        'expectedVersion': expected,
        'targets': {'add': additions, 'edit': edits, 'remove': removals},
      });
    } else {
      saved = previous;
    }
    _plans[id] = saved;
    _editingVersions[id] = saved['inputVersion'] as int;
    final local = await _local('plan.$id');
    await _store('plan.$id', {
      ...local,
      'name': req.name,
      'checklist': mission.checklist.toJson(),
    });
    return saved;
  }

  Future<void> _saveMission(ObservationMission mission) async {
    if (_trips.containsKey(mission.id)) {
      final local = await _local('plan.${mission.id}');
      await _store('plan.${mission.id}', {
        ...local,
        'checklist': mission.checklist.toJson(),
        if (mission.session != null) 'photos': mission.session!.photoPaths,
        if (mission.session != null) 'privateNotes': mission.session!.notes,
      });
      return;
    }
    if (mission.status == MissionStatus.draft) {
      await _saveDraft(mission);
      return;
    }
    final run = _runs[mission.id];
    final option = run?.options[mission.selectedLocation];
    if (run == null || option == null) {
      throw const FeatureException(
        'Compare the current plan before selecting a site.',
      );
    }
    await write('POST', '/plans/${mission.id}/trips', {
      'comparisonId': run.id,
      'optionId': option,
      'expectedVersion': run.version,
    });
    _runs.remove(mission.id);
  }
}
