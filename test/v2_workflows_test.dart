import 'dart:convert';

import 'package:astrogaze/shared/availability.dart';
import 'package:astrogaze/shared/demo_catalog.dart';
import 'package:astrogaze/shared/demo_services.dart';
import 'package:astrogaze/shared/equipment_catalog.dart';
import 'package:astrogaze/shared/models.dart';
import 'package:astrogaze/shared/providers.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final night = DateTime(2026, 12, 4, 21);
  final draft = newMission(homeOrigin, null, now: night).copyWith(
    requirements: ObservationRequirements(
      start: night,
      end: DateTime(2026, 12, 5, 4),
      origin: homeOrigin,
    ),
    targets: const [
      TargetRequest(targetId: 'M31', mustSee: true),
      TargetRequest(targetId: 'M42'),
    ],
  );

  test(
    'availability distinguishes now and all night and respects an overnight return deadline',
    () {
      final now = selectAvailability(
        draft.requirements.copyWith(setupMinutes: 15),
        AvailabilityMode.now,
        night,
      );
      expect(now.readyAt, DateTime(2026, 12, 4, 21, 15));
      expect(now.availableMinutes, now.minutes);
      final allNight = selectAvailability(
        draft.requirements,
        AvailabilityMode.allNight,
        night,
      );
      expect(allNight.start, DateTime(2026, 12, 4, 19));
      expect(allNight.end, DateTime(2026, 12, 5, 7));
      expect(
        allNight
            .copyWith(returnDeadline: DateTime(2026, 12, 5, 1))
            .availableMinutes,
        360,
      );
      expect(
        selectAvailability(allNight, AvailabilityMode.flexible, night).end,
        allNight.end,
      );
    },
  );

  test(
    'a missing required target creates a traceable infeasible result before selection',
    () async {
      final result = await DemoServices(
        DemoScenario.partialVisibility,
      ).recommend(draft);
      final candidate = result.candidates.single;
      final review = candidate.assessment!;
      expect(candidate.schedule.targets, hasLength(1));
      expect(review.status, AssessmentStatus.infeasible);
      expect(review.canUseSchedule, isFalse);
      expect(review.affectedTargetIds, ['M31']);
      expect(review.affectedWindow!.start, night);
      expect(review.alternatives, isNotEmpty);
    },
  );

  test(
    'poor conditions and lack of forecast coverage remain distinct',
    () async {
      final weather = await DemoServices(
        DemoScenario.unfavorableWeather,
      ).recommend(draft);
      expect(
        weather.candidates.single.assessment!.status,
        AssessmentStatus.poorConditions,
      );
      expect(weather.candidates.single.assessment!.canUseSchedule, isFalse);
      const point = Coordinates(38.1234567, 4.9876543);
      final service = DemoServices(DemoScenario.successful);
      final sample = await service.forecast(point, night);
      expect(sample.point, point);
      expect(sample.source, DataSource.unavailable);
      expect(sample.overall, isNull);
      final result = await service.recommend(
        draft.copyWith(
          requirements: draft.requirements.copyWith(origin: point),
        ),
      );
      expect(
        result.candidates.single.assessment!.status,
        AssessmentStatus.insufficientData,
      );
    },
  );

  test(
    'forecast samples cross midnight and serialize missing readings',
    () async {
      final sample = await DemoServices(
        DemoScenario.successful,
      ).forecast(homeOrigin, night);
      expect(sample.source, DataSource.demo);
      expect(sample.issuedAt!.isBefore(sample.hours.first.time), isTrue);
      expect(sample.hours.last.time.day, 5);
      expect(sample.darkness!.end.day, 5);
      expect(
        sample.readings
            .firstWhere((reading) => reading.label == 'Dust and aerosols')
            .value,
        isNull,
      );
      expect(
        ObservationForecast.fromJson(
          jsonDecode(jsonEncode(sample.toJson())) as Map<String, dynamic>,
        ),
        sample,
      );
    },
  );

  test(
    'catalog search supplies manufacturer specifications and V1 records still load',
    () {
      final entry = const BundledEquipmentCatalog()
          .search('sony 20', kind: EquipmentKind.lens)
          .single;
      expect(entry.specifications['Focal length'], '20 mm');
      expect(entry.manufacturerUrl, contains('sony.com'));
      final oldGear = Equipment.fromJson({
        'id': 'gear',
        'name': 'Original scope',
        'kind': 'telescope',
        'optional': false,
      });
      expect(oldGear.specifications, isEmpty);
      final oldTarget = TargetRequest.fromJson({
        'targetId': 'M31',
        'priority': 'medium',
        'minutes': 20,
      });
      expect(oldTarget.mustSee, isFalse);
      final oldWindow = ObservationRequirements.fromJson({
        'start': night.toIso8601String(),
        'end': night.add(const Duration(hours: 2)).toIso8601String(),
      });
      expect(oldWindow.availability, AvailabilityMode.fixed);
      expect(oldWindow.setupMinutes, 0);
    },
  );
}
