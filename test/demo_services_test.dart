import 'dart:convert';

import 'package:astrogaze/shared/demo_catalog.dart';
import 'package:astrogaze/shared/demo_services.dart';
import 'package:astrogaze/shared/models.dart';
import 'package:astrogaze/shared/providers.dart';
import 'package:astrogaze/shared/repositories.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final draft = newMission(homeOrigin, null, now: DateTime(2026, 10, 12))
      .copyWith(
        targets: const [
          TargetRequest(targetId: 'M31', priority: Priority.low),
          TargetRequest(targetId: 'M42', priority: Priority.high),
        ],
      );

  test(
    'the exact origin is preserved and unknown darkness stays unavailable',
    () async {
      final service = DemoServices(DemoScenario.successful);
      const point = Coordinates(34.123456789, 2.876543219);
      final result = await service.recommend(
        draft.copyWith(
          requirements: draft.requirements.copyWith(origin: point),
        ),
      );
      expect(result.origin, point);
      expect(result.candidates.single.evaluation.location.coordinates, point);
      expect(result.candidates.single.evaluation.darkness.bortle, isNull);
      expect(
        result.candidates.single.evaluation.darkness.source,
        DataSource.unavailable,
      );
      expect(
        result.candidates.single.schedule.targets.map(
          (target) => target.priority,
        ),
        [Priority.low, Priority.high],
      );
    },
  );

  test(
    'comparison carries a preliminary schedule for each separate candidate',
    () async {
      final mission = draft.copyWith(
        requirements: draft.requirements.copyWith(
          locationMode: LocationMode.alternatives,
        ),
      );
      final result = await DemoServices(
        DemoScenario.successful,
      ).recommend(mission);
      expect(result.origin, homeOrigin);
      expect(
        result.candidates.map((site) => site.evaluation.location.coordinates),
        isNot(contains(homeOrigin)),
      );
      expect(result.candidates.map((site) => site.schedule.targets.length), [
        2,
        1,
      ]);
      expect(result.candidates.map((site) => site.score), [88, 73]);
      final unavailable = await DemoServices(
        DemoScenario.noLocations,
      ).recommend(mission);
      expect(unavailable.candidates, isEmpty);
    },
  );

  test(
    'partial visibility, weather, service errors and offline are distinct',
    () async {
      final partial = await DemoServices(
        DemoScenario.partialVisibility,
      ).recommend(draft);
      expect(partial.candidates.single.schedule.targets, hasLength(1));
      final weather = await DemoServices(
        DemoScenario.unfavorableWeather,
      ).recommend(draft);
      expect(weather.candidates.single.schedule.targets, isEmpty);
      expect(
        weather.candidates.single.evaluation.atmosphere.cloudPercent,
        greaterThan(80),
      );
      await expectLater(
        DemoServices(DemoScenario.failedRequest).evaluate(homeOrigin),
        throwsA(
          isA<FeatureException>().having((e) => e.offline, 'offline', false),
        ),
      );
      await expectLater(
        DemoServices(DemoScenario.offline).evaluate(homeOrigin),
        throwsA(
          isA<FeatureException>().having((e) => e.offline, 'offline', true),
        ),
      );
    },
  );

  test(
    'workspace JSON round-trips a nested plan and original schedule',
    () async {
      final service = DemoServices(DemoScenario.changedConditions);
      final candidate = (await service.recommend(draft)).candidates.single;
      final original = await service.create(candidate);
      final mission = draft.copyWith(
        plan: original,
        selectedLocation: candidate,
      );
      final proposed = await service.propose(mission);
      final workspace = ObserverWorkspace(
        profile: demoObserver,
        missions: [
          mission.copyWith(
            plan: original.copyWith(versions: [...original.versions, proposed]),
          ),
        ],
      );
      final restored = ObserverWorkspace.fromJson(
        jsonDecode(jsonEncode(workspace.toJson())) as Map<String, dynamic>,
      );
      expect(restored, workspace);
      expect(
        restored.missions.single.plan!.versions.first.targets,
        hasLength(2),
      );
    },
  );
}
