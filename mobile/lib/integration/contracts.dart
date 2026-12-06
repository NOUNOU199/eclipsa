import 'dart:math';

import '../shared/models.dart';

typedef Json = Map<String, dynamic>;

Json object(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

List<Json> rows(Object? value) =>
    (value as List? ?? const []).map(object).toList();

List<String> strings(Object? value) =>
    (value as List? ?? const []).whereType<String>().toList();

DateTime? instant(Object? value) =>
    value is String ? DateTime.tryParse(value)?.toLocal() : null;

Coordinates? point(Object? value) {
  final row = object(value);
  final lat = row['lat'];
  final lon = row['lon'];
  return lat is num && lon is num
      ? Coordinates(lat.toDouble(), lon.toDouble())
      : null;
}

Json coordinates(Coordinates value) => {
  'lat': value.latitude,
  'lon': value.longitude,
};

String newUuid() {
  final random = Random.secure();
  final bytes = List.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 15) | 64;
  bytes[8] = (bytes[8] & 63) | 128;
  final hex = bytes.map((v) => v.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

CelestialTarget catalogueTarget(Json row) {
  final type = (row['objectType'] as String? ?? '').toLowerCase();
  final kind = TargetKind.values.firstWhere(
    (item) => type.contains(item.name),
    orElse: () => TargetKind.other,
  );
  return CelestialTarget(
    id: row['id'] as String,
    name: (row['commonName'] ?? row['name']) as String,
    kind: kind,
    description: [
      row['objectType'],
      row['sourceId'],
    ].whereType<String>().join(' · '),
    constellation: row['constellation'] as String? ?? 'Unknown',
    image: 'carina.jpg',
    magnitude: (row['apparentMagnitude'] as num?)?.toDouble(),
  );
}

Priority priority(Json row) {
  if (row['mustSee'] == true || ((row['priority'] as num?) ?? 3) >= 4) {
    return Priority.high;
  }
  return ((row['priority'] as num?) ?? 3) <= 2 ? Priority.low : Priority.medium;
}

TargetRequest targetRequest(Json row) => TargetRequest(
  targetId: row['targetId'] as String,
  minutes: (row['requiredMinutes'] as num?)?.toInt() ?? 20,
  priority: priority(row),
);

ObserverProfile publicObserver(Json row) {
  final handle = row['handle'] as String;
  return ObserverProfile(
    user: User(id: handle, username: handle),
    name: row['displayName'] as String? ?? handle,
    bio: row['bio'] as String? ?? '',
    image: row['avatarUrl'] as String?,
  );
}

CommunityPost postFrom(Json row, {String? missionId, ObserverProfile? owner}) {
  final card = object(row['card']);
  return CommunityPost(
    id: missionId ?? row['id'] as String,
    observer: owner ?? publicObserver(object(row['author'])),
    date:
        instant(card['observingDate']) ??
        instant(row['publishedAt']) ??
        DateTime.now(),
    region: card['broadRegion'] as String? ?? '',
    targets: rows(
      card['observedTargets'],
    ).map((r) => r['name'] as String).toList(),
    equipment: [if (card['gear'] is String) card['gear'] as String],
    minutes: ((card['activeSeconds'] as num? ?? 0) / 60).round(),
    description: (card['caption'] ?? card['title'] ?? '') as String,
  );
}

SkyDarkness darknessFrom(Json row) => SkyDarkness(
  source: !['organizerEstimate', 'atlasEstimate'].contains(row['status'])
      ? DataSource.unavailable
      : DataSource.backend,
  bortle: (row['estimatedBortle'] as num?)?.round(),
  brightness: (row['brightnessMagPerArcsec2'] as num?)?.toDouble(),
  explanation: row['source'] as String? ?? 'Sky darkness is unavailable.',
);

AtmosphericConditions weatherFrom(Json row) {
  final m = object(row['measurements']);
  return AtmosphericConditions(
    source: row['status'] == 'available'
        ? DataSource.backend
        : DataSource.unavailable,
    updatedAt: instant(row['issuedAt'] ?? row['fetchedAt'] ?? row['validAt']),
    summary: row['source'] as String? ?? 'No weather evidence.',
    cloudPercent: (m['cloudCoverPct'] as num?)?.round(),
    humidityPercent: (m['humidityPct'] as num?)?.round(),
    windKmh: (m['windSpeedKmh'] as num?)?.toDouble(),
    temperatureC: (m['temperatureC'] as num?)?.toDouble(),
  );
}

List<ScheduledTarget> slotsFor(Json option, List<Json> requests) {
  final byId = {for (final row in requests) row['id']: row};
  final slots = <ScheduledTarget>[];
  for (final slot in rows(option['slots'])) {
    final request = byId[slot['planTargetId']];
    final start = instant(slot['startsAt']);
    final end = instant(slot['endsAt']);
    if (slot['kind'] != 'observe' ||
        request == null ||
        start == null ||
        end == null) {
      continue;
    }
    slots.add(
      ScheduledTarget(
        targetId: request['targetId'] as String,
        start: start,
        end: end,
        priority: priority(request),
        visibility: AstronomicalVisibility(
          label: 'Scheduled',
          source: DataSource.backend,
        ),
        advice: 'Follow the current Flight Deck guidance.',
      ),
    );
  }
  return slots;
}

CandidateLocation optionFrom(Json option, List<Json> requests) {
  final site = object(option['site']);
  final location = ObservationLocation(
    coordinates: point(site)!,
    name: site['name'] as String?,
    elevationMeters: (site['elevationMeters'] as num?)?.toDouble(),
  );
  final conditions = rows(option['conditions']).firstOrNull;
  final outbound = object(option['outbound']);
  return CandidateLocation(
    evaluation: LocationEvaluation(
      location: location,
      darkness: darknessFrom(object(option['baseline'])),
      atmosphere: weatherFrom(conditions ?? {}),
    ),
    schedule: PreliminaryObservationSchedule(
      targets: slotsFor(option, requests),
      requestedCount: requests.length,
    ),
    distanceKm: (outbound['distanceMeters'] as num?)?.toDouble() != null
        ? (outbound['distanceMeters'] as num) / 1000
        : null,
    advantages: [if (option['rank'] != null) 'Backend rank ${option['rank']}'],
    drawbacks: [...strings(option['reasons']), ...strings(option['warnings'])],
  );
}
