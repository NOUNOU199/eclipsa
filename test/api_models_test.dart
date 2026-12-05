import 'package:astrogaze/features/staging/api_models.dart';
import 'package:astrogaze/features/staging/live_equipment.dart';
import 'package:astrogaze/features/staging/live_widgets.dart';
import 'package:astrogaze/features/staging/time_zones.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('equipment profiles preserve every configuration field', () {
    final profile = decodeEquipmentProfile({
      'id': 'profile-1',
      'name': 'Travel rig',
      'presetId': 'preset-1',
      'version': 4,
      'configuration': {
        'instrumentType': 'telescope',
        'apertureMm': 102.0,
        'focalLengthMm': 714.0,
        'mountType': 'equatorial',
        'tracking': true,
        'slewSeconds': 12.5,
        'setupMinutes': 25,
        'windThresholdKmh': 28.0,
        'accessories': ['flattener', 'dew heater'],
      },
    });

    expect(profile.version, 4);
    expect(profile.presetId, 'preset-1');
    expect(gearConfiguration(profile.configuration), {
      'instrumentType': 'telescope',
      'apertureMm': 102.0,
      'focalLengthMm': 714.0,
      'mountType': 'equatorial',
      'tracking': true,
      'slewSeconds': 12.5,
      'setupMinutes': 25,
      'windThresholdKmh': 28.0,
      'accessories': ['flattener', 'dew heater'],
    });
  });

  test('an IANA observing zone converts wall time to the correct instant', () {
    final algiers = wallClockToUtc(DateTime(2026, 7, 1, 21), 'Africa/Algiers');
    final paris = wallClockToUtc(DateTime(2026, 7, 1, 21), 'Europe/Paris');

    expect(algiers, DateTime.utc(2026, 7, 1, 20));
    expect(paris, DateTime.utc(2026, 7, 1, 19));
  });

  test('winter and summer offsets are applied for the selected date', () {
    expect(
      wallClockToUtc(DateTime(2026, 1, 15, 21), 'Africa/Algiers'),
      DateTime.utc(2026, 1, 15, 20),
    );
    expect(
      wallClockToUtc(DateTime(2026, 7, 15, 21), 'Africa/Algiers'),
      DateTime.utc(2026, 7, 15, 20),
    );
    expect(
      wallClockToUtc(DateTime(2026, 1, 15, 21), 'Europe/Paris'),
      DateTime.utc(2026, 1, 15, 20),
    );
    expect(
      wallClockToUtc(DateTime(2026, 7, 15, 21), 'Europe/Paris'),
      DateTime.utc(2026, 7, 15, 19),
    );
  });

  test(
    'timestamps render in the observing zone rather than the device zone',
    () {
      final instant = DateTime.utc(2026, 7, 1, 19);

      expect(liveDate(instant, timeZone: 'Europe/Paris'), '2026-07-01 21:00');
      expect(liveDate(instant, timeZone: 'Africa/Algiers'), '2026-07-01 20:00');
      expect(liveDate(instant, timeZone: 'Invalid/Zone'), isNotEmpty);
    },
  );

  test('plan summaries and accepted options decode the summary envelope', () {
    final summary = decodeSummary({
      'trip': {
        'id': 'trip-1',
        'planId': 'plan-1',
        'comparisonId': 'comparison-1',
        'optionId': 'option-1',
        'gearSnapshotId': 'gear-1',
        'timeZone': 'Africa/Algiers',
        'createdAt': '2026-12-05T19:00:00Z',
        'phase': 'finished',
        'scheduleVersion': 2,
      },
      'original': {
        'id': 'option-1',
        'site': {
          'id': 'site-1',
          'name': 'Chrea',
          'lat': 36.42,
          'lon': 2.87,
          'private': false,
        },
        'baseline': {'status': 'modelled'},
        'slots': [],
      },
      'accepted': {
        'id': 'option-2',
        'site': {
          'id': 'site-1',
          'name': 'Chrea',
          'lat': 36.42,
          'lon': 2.87,
          'private': false,
        },
        'baseline': {'status': 'modelled'},
        'slots': [],
      },
      'targets': [],
      'catalogue': [],
      'events': [],
      'revisions': [],
    });

    expect(summary.trip.timeZone, 'Africa/Algiers');
    expect(summary.original.site.name, 'Chrea');
    expect(summary.accepted.site.name, 'Chrea');
  });
}
