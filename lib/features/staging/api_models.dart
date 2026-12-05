import 'dart:convert';

// Minimal, contract-faithful DTOs for the live (staging) API.
// Field names follow /api/v1/openapi.json. Unknown fields are ignored
// deliberately; missing required fields throw FormatException instead of
// silently returning demo values.

typedef Json = Map<String, dynamic>;

Json jsonObject(Object? body, [String context = 'response']) {
  if (body is Json) return body;
  if (body is String && body.isNotEmpty) {
    final decoded = jsonDecode(body);
    if (decoded is Json) return decoded;
  }
  throw FormatException('Expected a JSON object for $context.');
}

List<Json> jsonList(Object? body, [String context = 'response']) {
  if (body is List) {
    return [for (final item in body) jsonObject(item, context)];
  }
  throw FormatException('Expected a JSON array for $context.');
}

String str(Json json, String key) {
  final value = json[key];
  if (value is String) return value;
  throw FormatException('Missing string "$key".');
}

String? strOrNull(Json json, String key) {
  final value = json[key];
  return value is String ? value : null;
}

int integer(Json json, String key) {
  final value = json[key];
  if (value is int) return value;
  if (value is num) return value.toInt();
  throw FormatException('Missing integer "$key".');
}

int? intOrNull(Json json, String key) {
  final value = json[key];
  if (value is int) return value;
  if (value is num) return value.toInt();
  return null;
}

double number(Json json, String key) {
  final value = json[key];
  if (value is num) return value.toDouble();
  throw FormatException('Missing number "$key".');
}

double? numberOrNull(Json json, String key) {
  final value = json[key];
  return value is num ? value.toDouble() : null;
}

bool boolean(Json json, String key, {bool fallback = false}) {
  final value = json[key];
  return value is bool ? value : fallback;
}

DateTime instant(Json json, String key) =>
    DateTime.parse(str(json, key)).toUtc();

DateTime? instantOrNull(Json json, String key) {
  final value = strOrNull(json, key);
  return value == null ? null : DateTime.parse(value).toUtc();
}

Json? objectOrNull(Json json, String key) {
  final value = json[key];
  return value is Json ? value : null;
}

List<Json> objects(Json json, String key) {
  final value = json[key];
  if (value is! List) return const [];
  return value.whereType<Json>().toList(growable: false);
}

// ---------------------------------------------------------------------------
// Targets
// ---------------------------------------------------------------------------

typedef TargetDto = ({
  String id,
  String source,
  String sourceId,
  String name,
  String? commonName,
  String objectType,
  double raDegrees,
  double decDegrees,
  double? apparentMagnitude,
  String? spectralType,
  double? angularSizeArcmin,
  int? recommendedExposureMinutes,
});

TargetDto decodeTarget(Json json) => (
  id: str(json, 'id'),
  source: str(json, 'source'),
  sourceId: str(json, 'sourceId'),
  name: str(json, 'name'),
  commonName: strOrNull(json, 'commonName'),
  objectType: str(json, 'objectType'),
  raDegrees: number(json, 'raDegrees'),
  decDegrees: number(json, 'decDegrees'),
  apparentMagnitude: numberOrNull(json, 'apparentMagnitude'),
  spectralType: strOrNull(json, 'spectralType'),
  angularSizeArcmin: numberOrNull(json, 'angularSizeArcmin'),
  recommendedExposureMinutes: intOrNull(json, 'recommendedExposureMinutes'),
);

// ---------------------------------------------------------------------------
// Sites, darkness, evidence
// ---------------------------------------------------------------------------

typedef HorizonSectorDto = ({
  double azimuthFromDeg,
  double azimuthToDeg,
  double minimumClearAltitudeDeg,
});

HorizonSectorDto decodeSector(Json json) => (
  azimuthFromDeg: number(json, 'azimuthFromDeg'),
  azimuthToDeg: number(json, 'azimuthToDeg'),
  minimumClearAltitudeDeg: number(json, 'minimumClearAltitudeDeg'),
);

typedef SiteDto = ({
  String id,
  String name,
  double lat,
  double lon,
  double? elevationMeters,
  int? estimatedBortle,
  String? roadAccess,
  String? groundType,
  String? safetyRating,
  String? notes,
  bool private,
  double? distanceKm,
  List<HorizonSectorDto> horizonSectors,
  String skylineCoverage,
  List<({double lat, double lon, String kind, String? notes})> accessPoints,
});

SiteDto decodeSite(Json json) => (
  id: str(json, 'id'),
  name: str(json, 'name'),
  lat: number(json, 'lat'),
  lon: number(json, 'lon'),
  elevationMeters: numberOrNull(json, 'elevationMeters'),
  estimatedBortle: intOrNull(json, 'estimatedBortle'),
  roadAccess: strOrNull(json, 'roadAccess'),
  groundType: strOrNull(json, 'groundType'),
  safetyRating: strOrNull(json, 'safetyRating'),
  notes: strOrNull(json, 'notes'),
  private: boolean(json, 'private'),
  distanceKm: numberOrNull(json, 'distanceKm'),
  horizonSectors: [
    for (final item in objects(json, 'horizonSectors')) decodeSector(item),
  ],
  skylineCoverage: strOrNull(json, 'skylineCoverage') ?? 'unknown',
  accessPoints: [
    for (final item in objects(json, 'accessPoints'))
      (
        lat: number(item, 'lat'),
        lon: number(item, 'lon'),
        kind: str(item, 'kind'),
        notes: strOrNull(item, 'notes'),
      ),
  ],
);

typedef BaselineDto = ({
  String status,
  int? estimatedBortle,
  double? brightnessMagPerArcsec2,
  String? source,
  String? reason,
  DateTime? referenceDate,
  double? uncertainty,
});

BaselineDto decodeBaseline(Json json) => (
  status: str(json, 'status'),
  estimatedBortle: intOrNull(json, 'estimatedBortle'),
  brightnessMagPerArcsec2: numberOrNull(json, 'brightnessMagPerArcsec2'),
  source: strOrNull(json, 'source'),
  reason: strOrNull(json, 'reason'),
  referenceDate: instantOrNull(json, 'referenceDate'),
  uncertainty: numberOrNull(json, 'uncertainty'),
);

typedef ConditionsDto = ({
  String status,
  String sourceKind,
  String source,
  DateTime validAt,
  DateTime? fetchedAt,
  DateTime? issuedAt,
  String? reason,
  ({
    double? temperatureC,
    double? dewPointC,
    int? cloudCoverPct,
    double? windSpeedKmh,
    double? gustSpeedKmh,
    int? humidityPct,
    double? precipitationMm,
    double? seeingArcsec,
    double? transparency,
  })?
  measurements,
});

ConditionsDto decodeConditions(Json json) {
  final m = objectOrNull(json, 'measurements');
  return (
    status: str(json, 'status'),
    sourceKind: str(json, 'sourceKind'),
    source: str(json, 'source'),
    validAt: instant(json, 'validAt'),
    fetchedAt: instantOrNull(json, 'fetchedAt'),
    issuedAt: instantOrNull(json, 'issuedAt'),
    reason: strOrNull(json, 'reason'),
    measurements: m == null
        ? null
        : (
            temperatureC: numberOrNull(m, 'temperatureC'),
            dewPointC: numberOrNull(m, 'dewPointC'),
            cloudCoverPct: intOrNull(m, 'cloudCoverPct'),
            windSpeedKmh: numberOrNull(m, 'windSpeedKmh'),
            gustSpeedKmh: numberOrNull(m, 'gustSpeedKmh'),
            humidityPct: intOrNull(m, 'humidityPct'),
            precipitationMm: numberOrNull(m, 'precipitationMm'),
            seeingArcsec: numberOrNull(m, 'seeingArcsec'),
            transparency: numberOrNull(m, 'transparency'),
          ),
  );
}

typedef SkyDto = ({
  DateTime at,
  String source,
  double sunAltitudeDeg,
  String twilight,
  DateTime? nextAstronomicalDusk,
  DateTime? nextAstronomicalDawn,
  double moonAltitudeDeg,
  double moonAzimuthDeg,
  double moonIlluminationPct,
  double? targetAltitudeDeg,
  double? targetAzimuthDeg,
  double? moonSeparationDeg,
});

SkyDto decodeSky(Json json) => (
  at: instant(json, 'at'),
  source: str(json, 'source'),
  sunAltitudeDeg: number(json, 'sunAltitudeDeg'),
  twilight: str(json, 'twilight'),
  nextAstronomicalDusk: instantOrNull(json, 'nextAstronomicalDusk'),
  nextAstronomicalDawn: instantOrNull(json, 'nextAstronomicalDawn'),
  moonAltitudeDeg: number(json, 'moonAltitudeDeg'),
  moonAzimuthDeg: number(json, 'moonAzimuthDeg'),
  moonIlluminationPct: number(json, 'moonIlluminationPct'),
  targetAltitudeDeg: numberOrNull(json, 'targetAltitudeDeg'),
  targetAzimuthDeg: numberOrNull(json, 'targetAzimuthDeg'),
  moonSeparationDeg: numberOrNull(json, 'moonSeparationDeg'),
);

typedef LimitsDto = ({
  String? wind,
  double? dewSpreadC,
  bool? condensationWatch,
  bool? trackingAvailable,
  bool? flipRequired,
  int? setupMinutes,
  double? slewSeconds,
  String? targetSkyline,
});

LimitsDto? decodeLimits(Json? json) {
  if (json == null) return null;
  return (
    wind: strOrNull(json, 'wind'),
    dewSpreadC: numberOrNull(json, 'dewSpreadC'),
    condensationWatch: json['condensationWatch'] is bool
        ? json['condensationWatch'] as bool
        : null,
    trackingAvailable: json['trackingAvailable'] is bool
        ? json['trackingAvailable'] as bool
        : null,
    flipRequired: json['flipRequired'] is bool
        ? json['flipRequired'] as bool
        : null,
    setupMinutes: intOrNull(json, 'setupMinutes'),
    slewSeconds: numberOrNull(json, 'slewSeconds'),
    targetSkyline: strOrNull(json, 'targetSkyline'),
  );
}

typedef EvidenceDto = ({
  String siteId,
  BaselineDto baseline,
  SkyDto sky,
  ConditionsDto conditions,
  bool provisional,
  LimitsDto? equipment,
  double? elevationAssumedMeters,
});

EvidenceDto decodeEvidence(Json json) => (
  siteId: str(json, 'siteId'),
  baseline: decodeBaseline(objectOrNull(json, 'baseline') ?? const {}),
  sky: decodeSky(objectOrNull(json, 'sky') ?? const {}),
  conditions: decodeConditions(objectOrNull(json, 'conditions') ?? const {}),
  provisional: boolean(json, 'provisional'),
  equipment: decodeLimits(objectOrNull(json, 'equipment')),
  elevationAssumedMeters: numberOrNull(json, 'elevationAssumedMeters'),
);

// ---------------------------------------------------------------------------
// Plans
// ---------------------------------------------------------------------------

typedef PlanSummaryDto = ({String id, DateTime createdAt, int inputVersion});

PlanSummaryDto decodePlanSummary(Json json) => (
  id: str(json, 'id'),
  createdAt: instant(json, 'createdAt'),
  inputVersion: integer(json, 'inputVersion'),
);

typedef SiteSelectionDto = ({String mode, String? siteId, double? radiusKm});

SiteSelectionDto? decodeSiteSelection(Json? json) {
  if (json == null) return null;
  return (
    mode: str(json, 'mode'),
    siteId: strOrNull(json, 'siteId'),
    radiusKm: numberOrNull(json, 'radiusKm'),
  );
}

typedef SavedTargetDto = ({
  String id,
  String targetId,
  String? name,
  int? requiredMinutes,
  int? priority,
  bool? mustSee,
  String? technique,
  DateTime? eventWindowStart,
  DateTime? eventWindowEnd,
});

SavedTargetDto decodeSavedTarget(Json json) => (
  id: str(json, 'id'),
  targetId: str(json, 'targetId'),
  name: strOrNull(json, 'name'),
  requiredMinutes: intOrNull(json, 'requiredMinutes'),
  priority: intOrNull(json, 'priority'),
  mustSee: json['mustSee'] is bool ? json['mustSee'] as bool : null,
  technique: strOrNull(json, 'technique'),
  eventWindowStart: instantOrNull(json, 'eventWindowStart'),
  eventWindowEnd: instantOrNull(json, 'eventWindowEnd'),
);

typedef GearSnapshotDto = ({
  String id,
  String? profileId,
  String? presetId,
  DateTime capturedAt,
  ({
    String instrumentType,
    double? apertureMm,
    double? focalLengthMm,
    String? mountType,
    bool? tracking,
    double? slewSeconds,
    int? setupMinutes,
    double? windThresholdKmh,
    List<String> accessories,
  })
  configuration,
});

GearSnapshotDto decodeGearSnapshot(Json json) {
  final config = objectOrNull(json, 'configuration') ?? const {};
  return (
    id: str(json, 'id'),
    profileId: strOrNull(json, 'profileId'),
    presetId: strOrNull(json, 'presetId'),
    capturedAt: instant(json, 'capturedAt'),
    configuration: (
      instrumentType: strOrNull(config, 'instrumentType') ?? 'other',
      apertureMm: numberOrNull(config, 'apertureMm'),
      focalLengthMm: numberOrNull(config, 'focalLengthMm'),
      mountType: strOrNull(config, 'mountType'),
      tracking: config['tracking'] is bool ? config['tracking'] as bool : null,
      slewSeconds: numberOrNull(config, 'slewSeconds'),
      setupMinutes: intOrNull(config, 'setupMinutes'),
      windThresholdKmh: numberOrNull(config, 'windThresholdKmh'),
      accessories: [
        for (final item in (config['accessories'] as List? ?? const []))
          if (item is String) item,
      ],
    ),
  );
}

typedef SavedPlanDto = ({
  String id,
  DateTime createdAt,
  int inputVersion,
  ({double lat, double lon})? origin,
  String? timeZone,
  DateTime? earliestDepartureAt,
  DateTime? latestFinishAt,
  DateTime? latestReturnAt,
  int? maxTravelMinutes,
  String? accessNeeds,
  SiteSelectionDto? siteSelection,
  List<SavedTargetDto> targets,
  String? currentGearId,
  List<GearSnapshotDto> gearSnapshots,
});

SavedPlanDto decodeSavedPlan(Json json) {
  final origin = objectOrNull(json, 'origin');
  return (
    id: str(json, 'id'),
    createdAt: instant(json, 'createdAt'),
    inputVersion: integer(json, 'inputVersion'),
    origin: origin == null
        ? null
        : (lat: number(origin, 'lat'), lon: number(origin, 'lon')),
    timeZone: strOrNull(json, 'timeZone'),
    earliestDepartureAt: instantOrNull(json, 'earliestDepartureAt'),
    latestFinishAt: instantOrNull(json, 'latestFinishAt'),
    latestReturnAt: instantOrNull(json, 'latestReturnAt'),
    maxTravelMinutes: intOrNull(json, 'maxTravelMinutes'),
    accessNeeds: strOrNull(json, 'accessNeeds'),
    siteSelection: decodeSiteSelection(objectOrNull(json, 'siteSelection')),
    targets: [
      for (final item in objects(json, 'targets')) decodeSavedTarget(item),
    ],
    currentGearId: strOrNull(json, 'currentGearId'),
    gearSnapshots: [
      for (final item in objects(json, 'gearSnapshots'))
        decodeGearSnapshot(item),
    ],
  );
}

typedef SlotDto = ({
  DateTime startsAt,
  DateTime endsAt,
  String kind,
  String? planTargetId,
});

SlotDto decodeSlot(Json json) => (
  startsAt: instant(json, 'startsAt'),
  endsAt: instant(json, 'endsAt'),
  kind: str(json, 'kind'),
  planTargetId: strOrNull(json, 'planTargetId'),
);

typedef OptionDto = ({
  String? id,
  String? scheduleId,
  String? gearSnapshotId,
  SiteDto site,
  BaselineDto baseline,
  List<SlotDto> slots,
  List<String> reasons,
  List<String> warnings,
  int? rank,
  int? observedMinutes,
  int? mustSeeScheduled,
  int? priorityCovered,
  DateTime? readyAt,
  DateTime? finishBy,
  int? walkMinutes,
  ({
    DateTime? startsAt,
    DateTime? endsAt,
    int? distanceMeters,
    int? durationSeconds,
    String? status,
  })?
  outbound,
  ({
    DateTime? startsAt,
    DateTime? endsAt,
    int? distanceMeters,
    int? durationSeconds,
    String? status,
  })?
  inbound,
});

OptionDto decodeOption(Json json) {
  final route = objectOrNull(json, 'outbound');
  final inboundRoute = objectOrNull(json, 'inbound');
  return (
    id: strOrNull(json, 'id'),
    scheduleId: strOrNull(json, 'scheduleId'),
    gearSnapshotId: strOrNull(json, 'gearSnapshotId'),
    site: decodeSite(objectOrNull(json, 'site') ?? const {}),
    baseline: decodeBaseline(objectOrNull(json, 'baseline') ?? const {}),
    slots: [for (final item in objects(json, 'slots')) decodeSlot(item)],
    reasons: [
      for (final item in (json['reasons'] as List? ?? const []))
        if (item is String) item,
    ],
    warnings: [
      for (final item in (json['warnings'] as List? ?? const []))
        if (item is String) item,
    ],
    rank: intOrNull(json, 'rank'),
    observedMinutes: intOrNull(json, 'observedMinutes'),
    mustSeeScheduled: intOrNull(json, 'mustSeeScheduled'),
    priorityCovered: intOrNull(json, 'priorityCovered'),
    readyAt: instantOrNull(json, 'readyAt'),
    finishBy: instantOrNull(json, 'finishBy'),
    walkMinutes: intOrNull(json, 'walkMinutes'),
    outbound: route == null
        ? null
        : (
            startsAt: instantOrNull(route, 'startsAt'),
            endsAt: instantOrNull(route, 'endsAt'),
            distanceMeters: intOrNull(route, 'distanceMeters'),
            durationSeconds: intOrNull(route, 'durationSeconds'),
            status: strOrNull(route, 'status'),
          ),
    inbound: inboundRoute == null
        ? null
        : (
            startsAt: instantOrNull(inboundRoute, 'startsAt'),
            endsAt: instantOrNull(inboundRoute, 'endsAt'),
            distanceMeters: intOrNull(inboundRoute, 'distanceMeters'),
            durationSeconds: intOrNull(inboundRoute, 'durationSeconds'),
            status: strOrNull(inboundRoute, 'status'),
          ),
  );
}

typedef ComparisonDto = ({
  String id,
  DateTime createdAt,
  String algorithmVersion,
  SavedPlanDto plan,
  List<OptionDto> options,
  String status,
  List<String> reasons,
});

ComparisonDto decodeComparison(Json json) => (
  id: str(json, 'id'),
  createdAt: instant(json, 'createdAt'),
  algorithmVersion: str(json, 'algorithmVersion'),
  plan: decodeSavedPlan(objectOrNull(json, 'plan') ?? const {}),
  options: [for (final item in objects(json, 'options')) decodeOption(item)],
  status: str(json, 'status'),
  reasons: [
    for (final item in (json['reasons'] as List? ?? const []))
      if (item is String) item,
  ],
);

// ---------------------------------------------------------------------------
// Trips
// ---------------------------------------------------------------------------

typedef SessionDto = ({
  String? id,
  DateTime startedAt,
  DateTime? endedAt,
  DateTime? activeSince,
  double recordedActiveSeconds,
});

SessionDto decodeSession(Json json) => (
  id: strOrNull(json, 'id'),
  startedAt: instant(json, 'startedAt'),
  endedAt: instantOrNull(json, 'endedAt'),
  activeSince: instantOrNull(json, 'activeSince'),
  recordedActiveSeconds: numberOrNull(json, 'recordedActiveSeconds') ?? 0,
);

typedef TripDto = ({
  String? id,
  String planId,
  String comparisonId,
  String optionId,
  String gearSnapshotId,
  String timeZone,
  DateTime createdAt,
  String? phase,
  int? scheduleVersion,
  int? eventCount,
  DateTime? lastEventAt,
  DateTime? finishedAt,
  SessionDto? session,
  List<String> completed,
  List<String> skipped,
  SlotDto? exposure,
  List<HorizonSectorDto> obstructions,
});

TripDto decodeTrip(Json json) {
  final session = objectOrNull(json, 'session');
  final exposure = objectOrNull(json, 'exposure');
  return (
    id: strOrNull(json, 'id'),
    planId: str(json, 'planId'),
    comparisonId: str(json, 'comparisonId'),
    optionId: str(json, 'optionId'),
    gearSnapshotId: str(json, 'gearSnapshotId'),
    timeZone: str(json, 'timeZone'),
    createdAt: instant(json, 'createdAt'),
    phase: strOrNull(json, 'phase'),
    scheduleVersion: intOrNull(json, 'scheduleVersion'),
    eventCount: intOrNull(json, 'eventCount'),
    lastEventAt: instantOrNull(json, 'lastEventAt'),
    finishedAt: instantOrNull(json, 'finishedAt'),
    session: session == null ? null : decodeSession(session),
    completed: [
      for (final item in (json['completed'] as List? ?? const []))
        if (item is String) item,
    ],
    skipped: [
      for (final item in (json['skipped'] as List? ?? const []))
        if (item is String) item,
    ],
    exposure: exposure == null ? null : decodeSlot(exposure),
    obstructions: [
      for (final item in objects(json, 'obstructions')) decodeSector(item),
    ],
  );
}

typedef PointingDto = ({
  String planTargetId,
  double altitudeDeg,
  double azimuthDeg,
});

typedef RevisionDto = ({
  int version,
  int baseVersion,
  int eventCount,
  String reason,
  DateTime fromAt,
  String status,
  OptionDto schedule,
});

RevisionDto decodeRevision(Json json) => (
  version: integer(json, 'version'),
  baseVersion: integer(json, 'baseVersion'),
  eventCount: integer(json, 'eventCount'),
  reason: str(json, 'reason'),
  fromAt: instant(json, 'fromAt'),
  status: strOrNull(json, 'status') ?? 'pending',
  schedule: decodeOption(objectOrNull(json, 'schedule') ?? const {}),
);

typedef LiveDto = ({
  DateTime at,
  TripDto trip,
  OptionDto accepted,
  SlotDto? now,
  SlotDto? next,
  PointingDto? pointing,
  int? usableMinutes,
  ConditionsDto? weather,
  int? weatherAgeSeconds,
  List<String> equipmentActions,
  List<String> warnings,
  RevisionDto? pending,
});

LiveDto decodeLive(Json json) {
  final now = objectOrNull(json, 'now');
  final next = objectOrNull(json, 'next');
  final pointing = objectOrNull(json, 'pointing');
  final weather = objectOrNull(json, 'weather');
  final pending = objectOrNull(json, 'pending');
  return (
    at: instant(json, 'at'),
    trip: decodeTrip(objectOrNull(json, 'trip') ?? const {}),
    accepted: decodeOption(objectOrNull(json, 'accepted') ?? const {}),
    now: now == null ? null : decodeSlot(now),
    next: next == null ? null : decodeSlot(next),
    pointing: pointing == null
        ? null
        : (
            planTargetId: str(pointing, 'planTargetId'),
            altitudeDeg: number(pointing, 'altitudeDeg'),
            azimuthDeg: number(pointing, 'azimuthDeg'),
          ),
    usableMinutes: intOrNull(json, 'usableMinutes'),
    weather: weather == null ? null : decodeConditions(weather),
    weatherAgeSeconds: intOrNull(json, 'weatherAgeSeconds'),
    equipmentActions: [
      for (final item in (json['equipmentActions'] as List? ?? const []))
        if (item is String) item,
    ],
    warnings: [
      for (final item in (json['warnings'] as List? ?? const []))
        if (item is String) item,
    ],
    pending: pending == null ? null : decodeRevision(pending),
  );
}

typedef EventDto = ({
  String clientEventId,
  String kind,
  DateTime occurredAt,
  String? planTargetId,
  String? note,
});

EventDto decodeEvent(Json json) => (
  clientEventId: str(json, 'clientEventId'),
  kind: str(json, 'kind'),
  occurredAt: instant(json, 'occurredAt'),
  planTargetId: strOrNull(json, 'planTargetId'),
  note: strOrNull(json, 'note'),
);

typedef SummaryDto = ({
  TripDto trip,
  OptionDto original,
  OptionDto accepted,
  List<SavedTargetDto> targets,
  List<TargetDto> catalogue,
  List<EventDto> events,
  List<RevisionDto> revisions,
});

SummaryDto decodeSummary(Json json) => (
  trip: decodeTrip(objectOrNull(json, 'trip') ?? const {}),
  original: decodeOption(objectOrNull(json, 'original') ?? const {}),
  accepted: decodeOption(objectOrNull(json, 'accepted') ?? const {}),
  targets: [
    for (final item in objects(json, 'targets')) decodeSavedTarget(item),
  ],
  catalogue: [
    for (final item in objects(json, 'catalogue')) decodeTarget(item),
  ],
  events: [for (final item in objects(json, 'events')) decodeEvent(item)],
  revisions: [
    for (final item in objects(json, 'revisions')) decodeRevision(item),
  ],
);

// ---------------------------------------------------------------------------
// Community, profile, notifications, equipment, darkness quiz
// ---------------------------------------------------------------------------

typedef CardDto = ({
  String title,
  DateTime observingDate,
  double activeSeconds,
  List<({String targetId, String name, String sourceId})> observedTargets,
  String? caption,
  String? gear,
  String? broadRegion,
});

CardDto decodeCard(Json json) => (
  title: str(json, 'title'),
  observingDate: instant(json, 'observingDate'),
  activeSeconds: numberOrNull(json, 'activeSeconds') ?? 0,
  observedTargets: [
    for (final item in objects(json, 'observedTargets'))
      (
        targetId: str(item, 'targetId'),
        name: str(item, 'name'),
        sourceId: str(item, 'sourceId'),
      ),
  ],
  caption: strOrNull(json, 'caption'),
  gear: strOrNull(json, 'gear'),
  broadRegion: strOrNull(json, 'broadRegion'),
);

typedef ObserverDto = ({
  String handle,
  String displayName,
  String? avatarUrl,
  String? bio,
});

ObserverDto decodeObserver(Json json) => (
  handle: str(json, 'handle'),
  displayName: str(json, 'displayName'),
  avatarUrl: strOrNull(json, 'avatarUrl'),
  bio: strOrNull(json, 'bio'),
);

typedef ActivityDto = ({
  String id,
  ObserverDto author,
  DateTime publishedAt,
  CardDto card,
});

ActivityDto decodeActivity(Json json) => (
  id: str(json, 'id'),
  author: decodeObserver(objectOrNull(json, 'author') ?? const {}),
  publishedAt: instant(json, 'publishedAt'),
  card: decodeCard(objectOrNull(json, 'card') ?? const {}),
);

typedef ActivityPageDto = ({List<ActivityDto> items, String? nextCursor});

ActivityPageDto decodeActivityPage(Json json) => (
  items: [for (final item in objects(json, 'items')) decodeActivity(item)],
  nextCursor: strOrNull(json, 'nextCursor'),
);

typedef MyProfileDto = ({
  String? handle,
  String? displayName,
  String? avatarUrl,
  String? bio,
  bool discoverable,
});

MyProfileDto decodeMyProfile(Json json) => (
  handle: strOrNull(json, 'handle'),
  displayName: strOrNull(json, 'displayName'),
  avatarUrl: strOrNull(json, 'avatarUrl'),
  bio: strOrNull(json, 'bio'),
  discoverable: boolean(json, 'discoverable'),
);

typedef NoticeDto = ({
  String id,
  String kind,
  String tripId,
  int? revisionVersion,
  String? sessionId,
  DateTime availableAt,
  DateTime? readAt,
});

NoticeDto decodeNotice(Json json) => (
  id: str(json, 'id'),
  kind: str(json, 'kind'),
  tripId: str(json, 'tripId'),
  revisionVersion: intOrNull(json, 'revisionVersion'),
  sessionId: strOrNull(json, 'sessionId'),
  availableAt: instant(json, 'availableAt'),
  readAt: instantOrNull(json, 'readAt'),
);

typedef InboxDto = ({List<NoticeDto> items, int unreadCount});

InboxDto decodeInbox(Json json) => (
  items: [for (final item in objects(json, 'items')) decodeNotice(item)],
  unreadCount: integer(json, 'unreadCount'),
);

typedef GearDto = ({
  String instrumentType,
  double? apertureMm,
  double? focalLengthMm,
  String? mountType,
  bool? tracking,
  double? slewSeconds,
  int? setupMinutes,
  double? windThresholdKmh,
  List<String> accessories,
});

GearDto decodeGear(Json json) => (
  instrumentType: strOrNull(json, 'instrumentType') ?? 'other',
  apertureMm: numberOrNull(json, 'apertureMm'),
  focalLengthMm: numberOrNull(json, 'focalLengthMm'),
  mountType: strOrNull(json, 'mountType'),
  tracking: json['tracking'] is bool ? json['tracking'] as bool : null,
  slewSeconds: numberOrNull(json, 'slewSeconds'),
  setupMinutes: intOrNull(json, 'setupMinutes'),
  windThresholdKmh: numberOrNull(json, 'windThresholdKmh'),
  accessories: [
    for (final item in (json['accessories'] as List? ?? const []))
      if (item is String) item,
  ],
);

typedef PresetDto = ({String id, String name, GearDto configuration});

PresetDto decodePreset(Json json) => (
  id: str(json, 'id'),
  name: str(json, 'name'),
  configuration: decodeGear(objectOrNull(json, 'configuration') ?? const {}),
);

typedef EquipmentProfileDto = ({
  String id,
  String name,
  GearDto configuration,
  String? presetId,
  int version,
});

EquipmentProfileDto decodeEquipmentProfile(Json json) => (
  id: str(json, 'id'),
  name: str(json, 'name'),
  configuration: decodeGear(objectOrNull(json, 'configuration') ?? const {}),
  presetId: strOrNull(json, 'presetId'),
  version: integer(json, 'version'),
);

typedef QuizOptionDto = ({String text, int bortleScore});

typedef QuestionDto = ({
  String id,
  String question,
  List<QuizOptionDto> options,
});

typedef QuizDto = ({String version, List<QuestionDto> questions});

QuizDto decodeQuiz(Json json) => (
  version: str(json, 'version'),
  questions: [
    for (final item in objects(json, 'questions'))
      (
        id: str(item, 'q_id'),
        question: str(item, 'question'),
        options: [
          for (final option in objects(item, 'options'))
            (
              text: str(option, 'text'),
              bortleScore: integer(option, 'bortle_score'),
            ),
        ],
      ),
  ],
);

typedef DarknessReportDto = ({
  String id,
  int low,
  int high,
  String? sourceKind,
  DateTime observedAt,
});

DarknessReportDto decodeDarknessReport(Json json) => (
  id: str(json, 'id'),
  low: integer(json, 'low'),
  high: integer(json, 'high'),
  sourceKind: strOrNull(json, 'sourceKind'),
  observedAt: instant(json, 'observedAt'),
);

typedef SharePreviewDto = ({String previewId, String? audience, CardDto card});

SharePreviewDto decodeSharePreview(Json json) => (
  previewId: str(json, 'previewId'),
  audience: strOrNull(json, 'audience'),
  card: decodeCard(objectOrNull(json, 'card') ?? const {}),
);

typedef PublicationDto = ({String id, DateTime publishedAt});

PublicationDto? decodePublication(Object? body) {
  final Json? json;
  if (body is Json) {
    final nested = objectOrNull(body, 'activity');
    json = nested ?? body;
  } else {
    json = null;
  }
  if (json == null) return null;
  return (id: str(json, 'id'), publishedAt: instant(json, 'publishedAt'));
}
