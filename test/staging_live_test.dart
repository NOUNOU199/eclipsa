import 'dart:io';

import 'package:astrogaze/core/api_client.dart';
import 'package:astrogaze/features/staging/event_queue.dart';
import 'package:astrogaze/features/staging/live_api.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

const _baseUrl = String.fromEnvironment(
  'ASTROGAZE_API_BASE_URL',
  defaultValue: 'https://astrogaze.169-58-65-198.sslip.io/api/v1',
);
const _token = String.fromEnvironment('STAGING_ACCESS_TOKEN');
const _observerId = String.fromEnvironment('STAGING_OBSERVER_ID');
const _write = bool.fromEnvironment('STAGING_WRITE');

class _FixedTokens implements AccessTokenSource {
  const _FixedTokens(this.session);

  final AccessSession session;

  @override
  AccessSession? get currentSession => session;

  @override
  Future<AccessSession?> renew(AccessSession rejected) async => null;

  @override
  Future<void> discard(AccessSession rejected) async {}
}

LiveApi _api() => LiveApi(
  ApiClient(
    Dio(
      BaseOptions(
        baseUrl: _baseUrl,
        connectTimeout: const Duration(seconds: 20),
        receiveTimeout: const Duration(seconds: 45),
      ),
    ),
    const _FixedTokens((observerId: _observerId, token: _token)),
  ),
);

/// Flutter's test binding blocks sockets by default; disabling the global
/// override lets this opt-in staging contract check reach HTTPS.
Future<T> _live<T>(Future<T> Function() body) {
  HttpOverrides.global = null;
  return body();
}

void main() {
  final configured = _token.isNotEmpty && _observerId.isNotEmpty;
  final skipReason =
      'Set STAGING_ACCESS_TOKEN and STAGING_OBSERVER_ID to test staging.';

  test(
    'authenticated staging reads decode against the served contract',
    () async {
      await _live(() async {
        final api = _api();
        final dashboard = await api.dashboard(_observerId);
        final plans = await api.plans(_observerId);
        final equipment = await api.equipmentProfiles(_observerId);
        final inbox = await api.inbox(_observerId);
        final trips = await api.trips(_observerId);
        final sessions = await api.sessions(_observerId);
        final reports = await api.myDarknessReports(_observerId);
        final profile = await api.myProfile(_observerId);
        final feed = await api.feed(observerId: _observerId);
        final observers = await api.observers(observerId: _observerId);
        final targets = await api.targets(limit: 2);
        final presets = await api.equipmentPresets();
        final quiz = await api.darknessQuiz();
        final darkness = await api.darkness(lat: 36.75, lon: 3.06);
        final sites = await api.sites(
          observerId: _observerId,
          lat: 36.75,
          lon: 3.06,
        );

        expect(dashboard.savedPlans, isA<List>());
        expect(plans, isA<List>());
        expect(equipment, isA<List>());
        expect(inbox.unreadCount, greaterThanOrEqualTo(0));
        expect(trips, isA<List>());
        expect(sessions, isA<List>());
        expect(reports, isA<List>());
        expect(profile.discoverable, isA<bool>());
        expect(feed.items, isA<List>());
        expect(observers, isA<List>());
        expect(targets, isNotEmpty);
        expect(presets, isNotEmpty);
        expect(quiz.questions, isNotEmpty);
        expect(darkness.status, isNotEmpty);
        expect(sites, isA<List>());
      });
    },
    skip: configured ? false : skipReason,
  );

  test(
    'authenticated staging write journey creates and replays a trip event',
    () async {
      await _live(() async {
        final api = _api();
        final targets = await api.targets(query: 'Andromeda Galaxy', limit: 1);
        final sites = await api.sites(
          observerId: _observerId,
          lat: 36.4251,
          lon: 2.8782,
          radiusKm: 0.5,
        );
        final presets = await api.equipmentPresets();
        expect(targets, isNotEmpty);
        expect(sites, isNotEmpty);
        expect(presets, isNotEmpty);
        final preset = presets.firstWhere(
          (item) => item.name.contains('Refractor'),
          orElse: () => presets.first,
        );

        final plan = await api.createPlan(
          _observerId,
          body: {
            'origin': {'lat': 36.4251, 'lon': 2.8782},
            'siteSelection': {'mode': 'fixed', 'siteId': sites.first.id},
            'timeZone': 'Africa/Algiers',
            'earliestDepartureAt': '2026-12-01T21:45:00+01:00',
            'latestFinishAt': '2026-12-01T23:00:00+01:00',
            'gear': {'presetId': preset.id},
            'targets': [
              {
                'targetId': targets.first.id,
                'technique': 'visual',
                'requiredMinutes': 15,
                'priority': 4,
                'mustSee': true,
              },
            ],
          },
        );
        expect(plan.id, isNotEmpty);
        expect(plan.inputVersion, 1);
        expect(plan.targets, hasLength(1));

        final patched = await api.patchPlan(_observerId, plan.id, {
          'expectedVersion': plan.inputVersion,
          'accessNeeds': 'Integration verification',
        });
        expect(patched.inputVersion, 2);
        expect(patched.accessNeeds, 'Integration verification');

        final comparison = await api.recommend(_observerId, plan.id, {
          'expectedVersion': patched.inputVersion,
          'weather': 'organizer',
          'setupMinutes': 2,
          'packMinutes': 15,
          'candidateLimit': 1,
        });
        expect(comparison.status, isNotEmpty);
        if (comparison.status == 'noFit' || comparison.options.isEmpty) return;
        final option = comparison.options.first;
        if (option.id == null) return;

        final trip = await api.startTrip(_observerId, plan.id, {
          'comparisonId': comparison.id,
          'optionId': option.id,
          'expectedVersion': patched.inputVersion,
        });
        expect(trip.id, isNotEmpty);

        final event = {
          'clientEventId': newClientEventId(),
          'kind': 'depart',
          'occurredAt': DateTime.now().toUtc().toIso8601String(),
        };
        final afterFirst = await api.postEvent(_observerId, trip.id!, event);
        final afterReplay = await api.postEvent(_observerId, trip.id!, event);
        expect(afterFirst.phase, 'traveling');
        expect(afterReplay.phase, 'traveling');

        final live = await api.live(_observerId, trip.id!);
        final summary = await api.tripSummary(_observerId, trip.id!);
        expect(live.trip.id, trip.id);
        expect(summary.trip.id, trip.id);
        expect(summary.accepted.slots, isA<List>());
      });
    },
    skip: !configured || !_write
        ? 'Set STAGING_WRITE=true with staging credentials to run writes.'
        : false,
  );
}
