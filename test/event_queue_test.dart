import 'package:astrogaze/core/api_client.dart';
import 'package:astrogaze/features/staging/api_models.dart';
import 'package:astrogaze/features/staging/event_queue.dart';
import 'package:astrogaze/features/staging/live_api.dart';
import 'package:astrogaze/shared/repositories.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

TripDto _trip() => (
  id: 'trip-1',
  planId: 'plan-1',
  comparisonId: 'comparison-1',
  optionId: 'option-1',
  gearSnapshotId: 'gear-1',
  timeZone: 'Africa/Algiers',
  createdAt: DateTime.utc(2026, 12, 5, 19),
  phase: 'saved',
  scheduleVersion: 1,
  eventCount: null,
  lastEventAt: null,
  finishedAt: null,
  session: null,
  completed: const [],
  skipped: const [],
  exposure: null,
  obstructions: const [],
);

class _RecordingLiveApi extends LiveApi {
  _RecordingLiveApi() : super(ApiClient(Dio(), const NoAccessToken()));

  final posted = <Json>[];
  final failures = <String, FeatureException>{};

  @override
  Future<TripDto> postEvent(
    String observerId,
    String tripId,
    Json event,
  ) async {
    posted.add(Map<String, dynamic>.from(event));
    final clientEventId = event['clientEventId'] as String;
    final failure = failures.remove(clientEventId);
    if (failure != null) throw failure;
    return _trip();
  }
}

PendingTripEvent _event(
  String id, {
  String tripId = 'trip-1',
  String kind = 'depart',
}) => PendingTripEvent(
  clientEventId: id,
  tripId: tripId,
  kind: kind,
  occurredAt: DateTime.utc(2026, 12, 5, 19, 30),
);

void main() {
  late TripEventQueue queue;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    queue = TripEventQueue(SharedPreferencesAsync());
  });

  test('client event identifiers are RFC 4122 version 4 UUIDs', () {
    final pattern = RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    );
    expect(pattern.hasMatch(newClientEventId()), isTrue);
    expect(newClientEventId(), isNot(newClientEventId()));
  });

  test(
    'a timed-out event is replayed with its original clientEventId',
    () async {
      final api = _RecordingLiveApi();
      api.failures['event-1'] = const FeatureException(
        'The request timed out. Try again.',
        transient: true,
      );
      final sync = EventSync(api, queue);
      await queue.enqueue('observer-a', _event('event-1'));

      final first = await sync.flush('observer-a', 'trip-1');

      expect(first.sent, 0);
      expect(first.pending, 1);
      expect(first.error?.message, contains('timed out'));
      expect(api.posted.single['clientEventId'], 'event-1');
      expect((await queue.load('observer-a')).single.clientEventId, 'event-1');

      final second = await sync.flush('observer-a', 'trip-1');

      expect(second.sent, 1);
      expect(second.pending, 0);
      expect(second.error, isNull);
      expect(api.posted.map((event) => event['clientEventId']), [
        'event-1',
        'event-1',
      ]);
      expect(await queue.load('observer-a'), isEmpty);
    },
  );

  test(
    'a 409 removes the conflicting event and unblocks later events',
    () async {
      final api = _RecordingLiveApi();
      api.failures['event-1'] = const FeatureException(
        'The trip changed on another device.',
        statusCode: 409,
      );
      final sync = EventSync(api, queue);
      await queue.enqueue('observer-a', _event('event-1'));
      await queue.enqueue('observer-a', _event('event-2', kind: 'arrive'));

      final first = await sync.flush('observer-a', 'trip-1');

      expect(first.sent, 0);
      expect(first.pending, 1);
      expect(first.error?.statusCode, 409);
      expect(
        (await queue.load('observer-a')).map((event) => event.clientEventId),
        ['event-2'],
      );

      final second = await sync.flush('observer-a', 'trip-1');

      expect(second.sent, 1);
      expect(second.pending, 0);
      expect(api.posted.map((event) => event['clientEventId']), [
        'event-1',
        'event-2',
      ]);
    },
  );

  test('server failures keep earlier events queued in order', () async {
    final api = _RecordingLiveApi();
    api.failures['event-2'] = const FeatureException(
      'The service is temporarily unavailable.',
      statusCode: 503,
    );
    final sync = EventSync(api, queue);
    await queue.enqueue('observer-a', _event('event-1'));
    await queue.enqueue('observer-a', _event('event-2', kind: 'arrive'));
    await queue.enqueue('observer-a', _event('event-3', kind: 'ready'));

    final first = await sync.flush('observer-a', 'trip-1');

    expect(first.sent, 1);
    expect(first.pending, 2);
    expect(
      (await queue.load('observer-a')).map((event) => event.clientEventId),
      ['event-2', 'event-3'],
    );
    expect(api.posted.map((event) => event['clientEventId']), [
      'event-1',
      'event-2',
    ]);
  });

  test('queues are isolated per observer and cleared per account', () async {
    final api = _RecordingLiveApi();
    final sync = EventSync(api, queue);
    await queue.enqueue('observer-a', _event('event-a1'));
    await queue.enqueue('observer-b', _event('event-b1', kind: 'arrive'));
    await queue.enqueue('observer-a', _event('event-a2', kind: 'ready'));

    expect(await queue.loadTrip('observer-a', 'trip-1'), hasLength(2));
    expect(await queue.loadTrip('observer-b', 'trip-1'), hasLength(1));

    await sync.flush('observer-a', 'trip-1');

    expect(api.posted.map((event) => event['clientEventId']), [
      'event-a1',
      'event-a2',
    ]);
    expect(
      (await queue.load('observer-b')).map((event) => event.clientEventId),
      ['event-b1'],
    );

    await queue.clear('observer-a');

    expect(await queue.load('observer-a'), isEmpty);
    expect(await queue.load('observer-b'), hasLength(1));
  });

  test(
    'queued events survive a fresh queue instance in occurrence order',
    () async {
      await queue.enqueue('observer-a', _event('event-1'));
      await queue.enqueue('observer-a', _event('event-2', kind: 'arrive'));

      final restored = TripEventQueue(SharedPreferencesAsync());

      expect(
        (await restored.load('observer-a')).map((event) => event.clientEventId),
        ['event-1', 'event-2'],
      );
    },
  );

  test('event timestamps keep their instant when decoded and re-encoded', () {
    final event = PendingTripEvent.fromJson({
      'clientEventId': 'event-1',
      'tripId': 'trip-1',
      'kind': 'depart',
      'occurredAt': '2026-12-05T21:30:00+01:00',
      'sector': {
        'azimuthFromDeg': 90.0,
        'azimuthToDeg': 120.0,
        'minimumClearAltitudeDeg': 15.0,
      },
    });

    expect(event.occurredAt, DateTime.utc(2026, 12, 5, 20, 30));
    expect(event.toRequest()['occurredAt'], '2026-12-05T20:30:00.000Z');
    expect(event.toRequest()['sector'], {
      'azimuthFromDeg': 90.0,
      'azimuthToDeg': 120.0,
      'minimumClearAltitudeDeg': 15.0,
    });
  });
}
