import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../shared/providers.dart';
import '../../shared/repositories.dart';
import 'api_models.dart';
import 'live_api.dart';

/// RFC 4122 version 4 UUID for idempotent trip events.
String newClientEventId() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  String hex(int value) => value.toRadixString(16).padLeft(2, '0');
  return '${hex(bytes[0])}${hex(bytes[1])}${hex(bytes[2])}${hex(bytes[3])}-'
      '${hex(bytes[4])}${hex(bytes[5])}-'
      '${hex(bytes[6])}${hex(bytes[7])}-'
      '${hex(bytes[8])}${hex(bytes[9])}-'
      '${hex(bytes[10])}${hex(bytes[11])}${hex(bytes[12])}${hex(bytes[13])}'
      '${hex(bytes[14])}${hex(bytes[15])}';
}

/// A trip event that has not been acknowledged by the backend yet.
///
/// The backend replays events idempotently by `clientEventId`; the queue keeps
/// that identifier stable across retries and app restarts.
class PendingTripEvent {
  const PendingTripEvent({
    required this.clientEventId,
    required this.tripId,
    required this.kind,
    required this.occurredAt,
    this.planTargetId,
    this.note,
    this.sector,
  });

  final String clientEventId;
  final String tripId;
  final String kind;
  final DateTime occurredAt;
  final String? planTargetId;
  final String? note;
  final HorizonSectorDto? sector;

  Json toJson() => {
    'clientEventId': clientEventId,
    'tripId': tripId,
    'kind': kind,
    'occurredAt': occurredAt.toUtc().toIso8601String(),
    'planTargetId': ?planTargetId,
    'note': ?note,
    if (sector case final sector?)
      'sector': {
        'azimuthFromDeg': sector.azimuthFromDeg,
        'azimuthToDeg': sector.azimuthToDeg,
        'minimumClearAltitudeDeg': sector.minimumClearAltitudeDeg,
      },
  };

  /// Request body sent to `POST /trips/{id}/events`.
  Json toRequest() => {
    'clientEventId': clientEventId,
    'kind': kind,
    'occurredAt': occurredAt.toUtc().toIso8601String(),
    'planTargetId': ?planTargetId,
    'note': ?note,
    if (sector case final sector?)
      'sector': {
        'azimuthFromDeg': sector.azimuthFromDeg,
        'azimuthToDeg': sector.azimuthToDeg,
        'minimumClearAltitudeDeg': sector.minimumClearAltitudeDeg,
      },
  };

  static PendingTripEvent fromJson(Json json) => PendingTripEvent(
    clientEventId: str(json, 'clientEventId'),
    tripId: str(json, 'tripId'),
    kind: str(json, 'kind'),
    occurredAt: DateTime.parse(str(json, 'occurredAt')).toUtc(),
    planTargetId: strOrNull(json, 'planTargetId'),
    note: strOrNull(json, 'note'),
    sector: switch (json['sector']) {
      final Json sector => decodeSector(sector),
      _ => null,
    },
  );
}

class TripEventQueue {
  TripEventQueue(this._prefs);
  final SharedPreferencesAsync _prefs;

  static String _key(String observerId) =>
      'astrogaze.pendingTripEvents.$observerId';

  Future<List<PendingTripEvent>> load(String observerId) async {
    final raw = await _prefs.getString(_key(observerId));
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [
        for (final item in decoded)
          if (item is Json) PendingTripEvent.fromJson(item),
      ];
    } on FormatException {
      return const [];
    }
  }

  Future<List<PendingTripEvent>> loadTrip(
    String observerId,
    String tripId,
  ) async => [
    for (final event in await load(observerId))
      if (event.tripId == tripId) event,
  ];

  Future<void> enqueue(String observerId, PendingTripEvent event) async {
    final events = [...await load(observerId)];
    final duplicate = events.any(
      (item) => item.clientEventId == event.clientEventId,
    );
    if (!duplicate) events.add(event);
    await _write(observerId, events);
  }

  Future<void> remove(String observerId, String clientEventId) async {
    final events = [
      for (final event in await load(observerId))
        if (event.clientEventId != clientEventId) event,
    ];
    await _write(observerId, events);
  }

  Future<void> clear(String observerId) => _prefs.remove(_key(observerId));

  Future<void> _write(String observerId, List<PendingTripEvent> events) =>
      _prefs.setString(
        _key(observerId),
        jsonEncode([for (final event in events) event.toJson()]),
      );
}

final tripEventQueueProvider = Provider<TripEventQueue>(
  (ref) => TripEventQueue(SharedPreferencesAsync()),
);

class EventSyncResult {
  const EventSyncResult({
    required this.sent,
    required this.pending,
    this.error,
  });
  final int sent;
  final int pending;
  final FeatureException? error;
}

final eventSyncProvider = Provider<EventSync>((ref) {
  final sync = EventSync(
    ref.watch(liveApiProvider),
    ref.watch(tripEventQueueProvider),
  );
  return sync;
});

/// Sends queued events sequentially, preserving order and identifiers.
class EventSync {
  const EventSync(this._api, this._queue);
  final LiveApi _api;
  final TripEventQueue _queue;

  Future<EventSyncResult> flush(String observerId, String tripId) async {
    final pending = await _queue.loadTrip(observerId, tripId);
    var sent = 0;
    for (final event in pending) {
      try {
        await _api.postEvent(observerId, tripId, event.toRequest());
        await _queue.remove(observerId, event.clientEventId);
        sent++;
      } on FeatureException catch (error) {
        final retryable =
            error.offline ||
            error.transient ||
            (error.statusCode != null && error.statusCode! >= 500);
        if (retryable) {
          return EventSyncResult(
            sent: sent,
            pending: pending.length - sent,
            error: error,
          );
        }
        // A 4xx (409/422) means this event can never be accepted as-is.
        // Keep it out of the queue so later events are not blocked, and let
        // the screen surface the conflict after reloading server state.
        await _queue.remove(observerId, event.clientEventId);
        return EventSyncResult(
          sent: sent,
          pending: pending.length - sent - 1,
          error: error,
        );
      }
    }
    return EventSyncResult(sent: sent, pending: 0);
  }
}

/// Retry policy used by live providers: never retry deterministic client
/// errors, retry transient failures.
Duration? Function(int, Object) get liveRetry => serviceRetry;
