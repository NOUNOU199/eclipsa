// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Coordinates _$CoordinatesFromJson(Map<String, dynamic> json) => _Coordinates(
  (json['latitude'] as num).toDouble(),
  (json['longitude'] as num).toDouble(),
);

Map<String, dynamic> _$CoordinatesToJson(_Coordinates instance) =>
    <String, dynamic>{
      'latitude': instance.latitude,
      'longitude': instance.longitude,
    };

_User _$UserFromJson(Map<String, dynamic> json) =>
    _User(id: json['id'] as String, username: json['username'] as String);

Map<String, dynamic> _$UserToJson(_User instance) => <String, dynamic>{
  'id': instance.id,
  'username': instance.username,
};

_ObserverProfile _$ObserverProfileFromJson(Map<String, dynamic> json) =>
    _ObserverProfile(
      user: User.fromJson(json['user'] as Map<String, dynamic>),
      name: json['name'] as String,
      bio: json['bio'] as String? ?? '',
      image: json['image'] as String?,
      followers: (json['followers'] as num?)?.toInt() ?? 0,
      following: (json['following'] as num?)?.toInt() ?? 0,
    );

Map<String, dynamic> _$ObserverProfileToJson(_ObserverProfile instance) =>
    <String, dynamic>{
      'user': instance.user.toJson(),
      'name': instance.name,
      'bio': instance.bio,
      'image': instance.image,
      'followers': instance.followers,
      'following': instance.following,
    };

_Equipment _$EquipmentFromJson(Map<String, dynamic> json) => _Equipment(
  id: json['id'] as String,
  name: json['name'] as String,
  kind: $enumDecode(_$EquipmentKindEnumMap, json['kind']),
  optional: json['optional'] as bool? ?? false,
  catalogId: json['catalogId'] as String?,
  specifications:
      (json['specifications'] as Map<String, dynamic>?)?.map(
        (k, e) => MapEntry(k, e as String),
      ) ??
      const {},
);

Map<String, dynamic> _$EquipmentToJson(_Equipment instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'kind': _$EquipmentKindEnumMap[instance.kind]!,
      'optional': instance.optional,
      'catalogId': instance.catalogId,
      'specifications': instance.specifications,
    };

const _$EquipmentKindEnumMap = {
  EquipmentKind.telescope: 'telescope',
  EquipmentKind.mount: 'mount',
  EquipmentKind.eyepiece: 'eyepiece',
  EquipmentKind.camera: 'camera',
  EquipmentKind.filter: 'filter',
  EquipmentKind.barlow: 'barlow',
  EquipmentKind.accessory: 'accessory',
  EquipmentKind.lens: 'lens',
  EquipmentKind.binoculars: 'binoculars',
  EquipmentKind.spottingScope: 'spottingScope',
};

_EquipmentProfile _$EquipmentProfileFromJson(Map<String, dynamic> json) =>
    _EquipmentProfile(
      id: json['id'] as String,
      name: json['name'] as String,
      items:
          (json['items'] as List<dynamic>?)
              ?.map((e) => Equipment.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
    );

Map<String, dynamic> _$EquipmentProfileToJson(_EquipmentProfile instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'items': instance.items.map((e) => e.toJson()).toList(),
    };

_AstronomicalVisibility _$AstronomicalVisibilityFromJson(
  Map<String, dynamic> json,
) => _AstronomicalVisibility(
  label: json['label'] as String,
  source:
      $enumDecodeNullable(_$DataSourceEnumMap, json['source']) ??
      DataSource.demo,
  start: json['start'] == null ? null : DateTime.parse(json['start'] as String),
  end: json['end'] == null ? null : DateTime.parse(json['end'] as String),
);

Map<String, dynamic> _$AstronomicalVisibilityToJson(
  _AstronomicalVisibility instance,
) => <String, dynamic>{
  'label': instance.label,
  'source': _$DataSourceEnumMap[instance.source]!,
  'start': instance.start?.toIso8601String(),
  'end': instance.end?.toIso8601String(),
};

const _$DataSourceEnumMap = {
  DataSource.demo: 'demo',
  DataSource.device: 'device',
  DataSource.backend: 'backend',
  DataSource.estimated: 'estimated',
  DataSource.measured: 'measured',
  DataSource.unavailable: 'unavailable',
};

_CelestialTarget _$CelestialTargetFromJson(Map<String, dynamic> json) =>
    _CelestialTarget(
      id: json['id'] as String,
      name: json['name'] as String,
      kind: $enumDecode(_$TargetKindEnumMap, json['kind']),
      description: json['description'] as String,
      constellation: json['constellation'] as String,
      image: json['image'] as String,
      magnitude: (json['magnitude'] as num?)?.toDouble(),
      angularSize: json['angularSize'] as String?,
      visibility: json['visibility'] == null
          ? null
          : AstronomicalVisibility.fromJson(
              json['visibility'] as Map<String, dynamic>,
            ),
      suitableEquipment:
          (json['suitableEquipment'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const [],
    );

Map<String, dynamic> _$CelestialTargetToJson(_CelestialTarget instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'kind': _$TargetKindEnumMap[instance.kind]!,
      'description': instance.description,
      'constellation': instance.constellation,
      'image': instance.image,
      'magnitude': instance.magnitude,
      'angularSize': instance.angularSize,
      'visibility': instance.visibility?.toJson(),
      'suitableEquipment': instance.suitableEquipment,
    };

const _$TargetKindEnumMap = {
  TargetKind.planet: 'planet',
  TargetKind.star: 'star',
  TargetKind.galaxy: 'galaxy',
  TargetKind.nebula: 'nebula',
  TargetKind.cluster: 'cluster',
  TargetKind.other: 'other',
};

_TargetRequest _$TargetRequestFromJson(Map<String, dynamic> json) =>
    _TargetRequest(
      targetId: json['targetId'] as String,
      priority:
          $enumDecodeNullable(_$PriorityEnumMap, json['priority']) ??
          Priority.medium,
      minutes: (json['minutes'] as num?)?.toInt() ?? 20,
      preferences: json['preferences'] as String? ?? '',
      mustSee: json['mustSee'] as bool? ?? false,
    );

Map<String, dynamic> _$TargetRequestToJson(_TargetRequest instance) =>
    <String, dynamic>{
      'targetId': instance.targetId,
      'priority': _$PriorityEnumMap[instance.priority]!,
      'minutes': instance.minutes,
      'preferences': instance.preferences,
      'mustSee': instance.mustSee,
    };

const _$PriorityEnumMap = {
  Priority.high: 'high',
  Priority.medium: 'medium',
  Priority.low: 'low',
};

_ObservationRequirements _$ObservationRequirementsFromJson(
  Map<String, dynamic> json,
) => _ObservationRequirements(
  name: json['name'] as String? ?? '',
  start: DateTime.parse(json['start'] as String),
  end: DateTime.parse(json['end'] as String),
  minutes: (json['minutes'] as num?)?.toInt() ?? 120,
  availability:
      $enumDecodeNullable(_$AvailabilityModeEnumMap, json['availability']) ??
      AvailabilityMode.fixed,
  setupMinutes: (json['setupMinutes'] as num?)?.toInt() ?? 0,
  returnDeadline: json['returnDeadline'] == null
      ? null
      : DateTime.parse(json['returnDeadline'] as String),
  mode:
      $enumDecodeNullable(_$ObservationModeEnumMap, json['mode']) ??
      ObservationMode.visual,
  origin: json['origin'] == null
      ? null
      : Coordinates.fromJson(json['origin'] as Map<String, dynamic>),
  locationMode:
      $enumDecodeNullable(_$LocationModeEnumMap, json['locationMode']) ??
      LocationMode.exact,
  maxTravelKm: (json['maxTravelKm'] as num?)?.toDouble(),
  skyPreferences: json['skyPreferences'] as String? ?? '',
  accessibility: json['accessibility'] as String? ?? '',
  equipmentRestrictions: json['equipmentRestrictions'] as String? ?? '',
);

Map<String, dynamic> _$ObservationRequirementsToJson(
  _ObservationRequirements instance,
) => <String, dynamic>{
  'name': instance.name,
  'start': instance.start.toIso8601String(),
  'end': instance.end.toIso8601String(),
  'minutes': instance.minutes,
  'availability': _$AvailabilityModeEnumMap[instance.availability]!,
  'setupMinutes': instance.setupMinutes,
  'returnDeadline': instance.returnDeadline?.toIso8601String(),
  'mode': _$ObservationModeEnumMap[instance.mode]!,
  'origin': instance.origin?.toJson(),
  'locationMode': _$LocationModeEnumMap[instance.locationMode]!,
  'maxTravelKm': instance.maxTravelKm,
  'skyPreferences': instance.skyPreferences,
  'accessibility': instance.accessibility,
  'equipmentRestrictions': instance.equipmentRestrictions,
};

const _$AvailabilityModeEnumMap = {
  AvailabilityMode.fixed: 'fixed',
  AvailabilityMode.now: 'now',
  AvailabilityMode.flexible: 'flexible',
  AvailabilityMode.allNight: 'allNight',
};

const _$ObservationModeEnumMap = {
  ObservationMode.visual: 'visual',
  ObservationMode.astrophotography: 'astrophotography',
  ObservationMode.both: 'both',
};

const _$LocationModeEnumMap = {
  LocationMode.exact: 'exact',
  LocationMode.alternatives: 'alternatives',
};

_ObservationLocation _$ObservationLocationFromJson(Map<String, dynamic> json) =>
    _ObservationLocation(
      coordinates: Coordinates.fromJson(
        json['coordinates'] as Map<String, dynamic>,
      ),
      name: json['name'] as String?,
      elevationMeters: (json['elevationMeters'] as num?)?.toDouble(),
      terrain: json['terrain'] as String?,
      access: json['access'] as String?,
      horizon: json['horizon'] as String?,
      photo: json['photo'] as String?,
    );

Map<String, dynamic> _$ObservationLocationToJson(
  _ObservationLocation instance,
) => <String, dynamic>{
  'coordinates': instance.coordinates.toJson(),
  'name': instance.name,
  'elevationMeters': instance.elevationMeters,
  'terrain': instance.terrain,
  'access': instance.access,
  'horizon': instance.horizon,
  'photo': instance.photo,
};

_AtmosphericConditions _$AtmosphericConditionsFromJson(
  Map<String, dynamic> json,
) => _AtmosphericConditions(
  source:
      $enumDecodeNullable(_$DataSourceEnumMap, json['source']) ??
      DataSource.demo,
  updatedAt: json['updatedAt'] == null
      ? null
      : DateTime.parse(json['updatedAt'] as String),
  summary: json['summary'] as String?,
  cloudPercent: (json['cloudPercent'] as num?)?.toInt(),
  humidityPercent: (json['humidityPercent'] as num?)?.toInt(),
  windKmh: (json['windKmh'] as num?)?.toDouble(),
  temperatureC: (json['temperatureC'] as num?)?.toDouble(),
  seeing: json['seeing'] as String?,
  transparency: json['transparency'] as String?,
  moonPercent: (json['moonPercent'] as num?)?.toInt(),
);

Map<String, dynamic> _$AtmosphericConditionsToJson(
  _AtmosphericConditions instance,
) => <String, dynamic>{
  'source': _$DataSourceEnumMap[instance.source]!,
  'updatedAt': instance.updatedAt?.toIso8601String(),
  'summary': instance.summary,
  'cloudPercent': instance.cloudPercent,
  'humidityPercent': instance.humidityPercent,
  'windKmh': instance.windKmh,
  'temperatureC': instance.temperatureC,
  'seeing': instance.seeing,
  'transparency': instance.transparency,
  'moonPercent': instance.moonPercent,
};

_SkyDarkness _$SkyDarknessFromJson(Map<String, dynamic> json) => _SkyDarkness(
  source: $enumDecode(_$DataSourceEnumMap, json['source']),
  bortle: (json['bortle'] as num?)?.toInt(),
  brightness: (json['brightness'] as num?)?.toDouble(),
  lightPollution: json['lightPollution'] as String?,
  explanation: json['explanation'] as String,
);

Map<String, dynamic> _$SkyDarknessToJson(_SkyDarkness instance) =>
    <String, dynamic>{
      'source': _$DataSourceEnumMap[instance.source]!,
      'bortle': instance.bortle,
      'brightness': instance.brightness,
      'lightPollution': instance.lightPollution,
      'explanation': instance.explanation,
    };

_ScheduledTarget _$ScheduledTargetFromJson(Map<String, dynamic> json) =>
    _ScheduledTarget(
      targetId: json['targetId'] as String,
      start: DateTime.parse(json['start'] as String),
      end: DateTime.parse(json['end'] as String),
      priority: $enumDecode(_$PriorityEnumMap, json['priority']),
      visibility: AstronomicalVisibility.fromJson(
        json['visibility'] as Map<String, dynamic>,
      ),
      equipment:
          (json['equipment'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const [],
      advice: json['advice'] as String,
    );

Map<String, dynamic> _$ScheduledTargetToJson(_ScheduledTarget instance) =>
    <String, dynamic>{
      'targetId': instance.targetId,
      'start': instance.start.toIso8601String(),
      'end': instance.end.toIso8601String(),
      'priority': _$PriorityEnumMap[instance.priority]!,
      'visibility': instance.visibility.toJson(),
      'equipment': instance.equipment,
      'advice': instance.advice,
    };

_PreliminaryObservationSchedule _$PreliminaryObservationScheduleFromJson(
  Map<String, dynamic> json,
) => _PreliminaryObservationSchedule(
  targets:
      (json['targets'] as List<dynamic>?)
          ?.map((e) => ScheduledTarget.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  requestedCount: (json['requestedCount'] as num).toInt(),
);

Map<String, dynamic> _$PreliminaryObservationScheduleToJson(
  _PreliminaryObservationSchedule instance,
) => <String, dynamic>{
  'targets': instance.targets.map((e) => e.toJson()).toList(),
  'requestedCount': instance.requestedCount,
};

_LocationEvaluation _$LocationEvaluationFromJson(Map<String, dynamic> json) =>
    _LocationEvaluation(
      location: ObservationLocation.fromJson(
        json['location'] as Map<String, dynamic>,
      ),
      atmosphere: AtmosphericConditions.fromJson(
        json['atmosphere'] as Map<String, dynamic>,
      ),
      darkness: SkyDarkness.fromJson(json['darkness'] as Map<String, dynamic>),
    );

Map<String, dynamic> _$LocationEvaluationToJson(_LocationEvaluation instance) =>
    <String, dynamic>{
      'location': instance.location.toJson(),
      'atmosphere': instance.atmosphere.toJson(),
      'darkness': instance.darkness.toJson(),
    };

_CandidateLocation _$CandidateLocationFromJson(Map<String, dynamic> json) =>
    _CandidateLocation(
      evaluation: LocationEvaluation.fromJson(
        json['evaluation'] as Map<String, dynamic>,
      ),
      schedule: PreliminaryObservationSchedule.fromJson(
        json['schedule'] as Map<String, dynamic>,
      ),
      distanceKm: (json['distanceKm'] as num?)?.toDouble(),
      score: (json['score'] as num?)?.toInt(),
      assessment: json['assessment'] == null
          ? null
          : SuitabilityAssessment.fromJson(
              json['assessment'] as Map<String, dynamic>,
            ),
      advantages:
          (json['advantages'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const [],
      drawbacks:
          (json['drawbacks'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const [],
    );

Map<String, dynamic> _$CandidateLocationToJson(_CandidateLocation instance) =>
    <String, dynamic>{
      'evaluation': instance.evaluation.toJson(),
      'schedule': instance.schedule.toJson(),
      'distanceKm': instance.distanceKm,
      'score': instance.score,
      'assessment': instance.assessment?.toJson(),
      'advantages': instance.advantages,
      'drawbacks': instance.drawbacks,
    };

_LocationRecommendation _$LocationRecommendationFromJson(
  Map<String, dynamic> json,
) => _LocationRecommendation(
  origin: Coordinates.fromJson(json['origin'] as Map<String, dynamic>),
  mode: $enumDecode(_$LocationModeEnumMap, json['mode']),
  candidates: (json['candidates'] as List<dynamic>)
      .map((e) => CandidateLocation.fromJson(e as Map<String, dynamic>))
      .toList(),
);

Map<String, dynamic> _$LocationRecommendationToJson(
  _LocationRecommendation instance,
) => <String, dynamic>{
  'origin': instance.origin.toJson(),
  'mode': _$LocationModeEnumMap[instance.mode]!,
  'candidates': instance.candidates.map((e) => e.toJson()).toList(),
};

_ScheduleVersion _$ScheduleVersionFromJson(Map<String, dynamic> json) =>
    _ScheduleVersion(
      number: (json['number'] as num).toInt(),
      createdAt: DateTime.parse(json['createdAt'] as String),
      reason: json['reason'] as String,
      targets: (json['targets'] as List<dynamic>)
          .map((e) => ScheduledTarget.fromJson(e as Map<String, dynamic>))
          .toList(),
      affectedTargetIds:
          (json['affectedTargetIds'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const [],
    );

Map<String, dynamic> _$ScheduleVersionToJson(_ScheduleVersion instance) =>
    <String, dynamic>{
      'number': instance.number,
      'createdAt': instance.createdAt.toIso8601String(),
      'reason': instance.reason,
      'targets': instance.targets.map((e) => e.toJson()).toList(),
      'affectedTargetIds': instance.affectedTargetIds,
    };

_ObservationPlan _$ObservationPlanFromJson(Map<String, dynamic> json) =>
    _ObservationPlan(
      versions: (json['versions'] as List<dynamic>)
          .map((e) => ScheduleVersion.fromJson(e as Map<String, dynamic>))
          .toList(),
      source:
          $enumDecodeNullable(_$DataSourceEnumMap, json['source']) ??
          DataSource.demo,
    );

Map<String, dynamic> _$ObservationPlanToJson(_ObservationPlan instance) =>
    <String, dynamic>{
      'versions': instance.versions.map((e) => e.toJson()).toList(),
      'source': _$DataSourceEnumMap[instance.source]!,
    };

_Trip _$TripFromJson(Map<String, dynamic> json) => _Trip(
  origin: Coordinates.fromJson(json['origin'] as Map<String, dynamic>),
  destination: Coordinates.fromJson(
    json['destination'] as Map<String, dynamic>,
  ),
  distanceKm: (json['distanceKm'] as num?)?.toDouble(),
  durationMinutes: (json['durationMinutes'] as num?)?.toInt(),
  route: json['route'] as String?,
  arrival: json['arrival'] == null
      ? null
      : DateTime.parse(json['arrival'] as String),
);

Map<String, dynamic> _$TripToJson(_Trip instance) => <String, dynamic>{
  'origin': instance.origin.toJson(),
  'destination': instance.destination.toJson(),
  'distanceKm': instance.distanceKm,
  'durationMinutes': instance.durationMinutes,
  'route': instance.route,
  'arrival': instance.arrival?.toIso8601String(),
};

_EquipmentChecklist _$EquipmentChecklistFromJson(Map<String, dynamic> json) =>
    _EquipmentChecklist(
      preparedIds:
          (json['preparedIds'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const [],
      missingIds:
          (json['missingIds'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const [],
      confirmed: json['confirmed'] as bool? ?? false,
    );

Map<String, dynamic> _$EquipmentChecklistToJson(_EquipmentChecklist instance) =>
    <String, dynamic>{
      'preparedIds': instance.preparedIds,
      'missingIds': instance.missingIds,
      'confirmed': instance.confirmed,
    };

_SessionResult _$SessionResultFromJson(Map<String, dynamic> json) =>
    _SessionResult(
      targetId: json['targetId'] as String,
      outcome: $enumDecode(_$TargetOutcomeEnumMap, json['outcome']),
      recordedAt: DateTime.parse(json['recordedAt'] as String),
    );

Map<String, dynamic> _$SessionResultToJson(_SessionResult instance) =>
    <String, dynamic>{
      'targetId': instance.targetId,
      'outcome': _$TargetOutcomeEnumMap[instance.outcome]!,
      'recordedAt': instance.recordedAt.toIso8601String(),
    };

const _$TargetOutcomeEnumMap = {
  TargetOutcome.observed: 'observed',
  TargetOutcome.skipped: 'skipped',
};

_ObservationSession _$ObservationSessionFromJson(Map<String, dynamic> json) =>
    _ObservationSession(
      startedAt: DateTime.parse(json['startedAt'] as String),
      endedAt: DateTime.parse(json['endedAt'] as String),
      elapsedSeconds: (json['elapsedSeconds'] as num).toInt(),
      results: (json['results'] as List<dynamic>)
          .map((e) => SessionResult.fromJson(e as Map<String, dynamic>))
          .toList(),
      notes: json['notes'] as String? ?? '',
      photoPaths:
          (json['photoPaths'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const [],
    );

Map<String, dynamic> _$ObservationSessionToJson(_ObservationSession instance) =>
    <String, dynamic>{
      'startedAt': instance.startedAt.toIso8601String(),
      'endedAt': instance.endedAt.toIso8601String(),
      'elapsedSeconds': instance.elapsedSeconds,
      'results': instance.results.map((e) => e.toJson()).toList(),
      'notes': instance.notes,
      'photoPaths': instance.photoPaths,
    };

_ObservationMission _$ObservationMissionFromJson(
  Map<String, dynamic> json,
) => _ObservationMission(
  id: json['id'] as String,
  requirements: ObservationRequirements.fromJson(
    json['requirements'] as Map<String, dynamic>,
  ),
  status:
      $enumDecodeNullable(_$MissionStatusEnumMap, json['status']) ??
      MissionStatus.draft,
  targets:
      (json['targets'] as List<dynamic>?)
          ?.map((e) => TargetRequest.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  equipment: json['equipment'] == null
      ? null
      : EquipmentProfile.fromJson(json['equipment'] as Map<String, dynamic>),
  selectedLocation: json['selectedLocation'] == null
      ? null
      : CandidateLocation.fromJson(
          json['selectedLocation'] as Map<String, dynamic>,
        ),
  plan: json['plan'] == null
      ? null
      : ObservationPlan.fromJson(json['plan'] as Map<String, dynamic>),
  trip: json['trip'] == null
      ? null
      : Trip.fromJson(json['trip'] as Map<String, dynamic>),
  checklist: json['checklist'] == null
      ? const EquipmentChecklist()
      : EquipmentChecklist.fromJson(json['checklist'] as Map<String, dynamic>),
  startedAt: json['startedAt'] == null
      ? null
      : DateTime.parse(json['startedAt'] as String),
  runningSince: json['runningSince'] == null
      ? null
      : DateTime.parse(json['runningSince'] as String),
  elapsedSeconds: (json['elapsedSeconds'] as num?)?.toInt() ?? 0,
  results:
      (json['results'] as List<dynamic>?)
          ?.map((e) => SessionResult.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  notes: json['notes'] as String? ?? '',
  session: json['session'] == null
      ? null
      : ObservationSession.fromJson(json['session'] as Map<String, dynamic>),
);

Map<String, dynamic> _$ObservationMissionToJson(_ObservationMission instance) =>
    <String, dynamic>{
      'id': instance.id,
      'requirements': instance.requirements.toJson(),
      'status': _$MissionStatusEnumMap[instance.status]!,
      'targets': instance.targets.map((e) => e.toJson()).toList(),
      'equipment': instance.equipment?.toJson(),
      'selectedLocation': instance.selectedLocation?.toJson(),
      'plan': instance.plan?.toJson(),
      'trip': instance.trip?.toJson(),
      'checklist': instance.checklist.toJson(),
      'startedAt': instance.startedAt?.toIso8601String(),
      'runningSince': instance.runningSince?.toIso8601String(),
      'elapsedSeconds': instance.elapsedSeconds,
      'results': instance.results.map((e) => e.toJson()).toList(),
      'notes': instance.notes,
      'session': instance.session?.toJson(),
    };

const _$MissionStatusEnumMap = {
  MissionStatus.draft: 'draft',
  MissionStatus.upcoming: 'upcoming',
  MissionStatus.active: 'active',
  MissionStatus.completed: 'completed',
};

_CommunityPost _$CommunityPostFromJson(
  Map<String, dynamic> json,
) => _CommunityPost(
  id: json['id'] as String,
  observer: ObserverProfile.fromJson(json['observer'] as Map<String, dynamic>),
  date: DateTime.parse(json['date'] as String),
  region: json['region'] as String,
  targets: (json['targets'] as List<dynamic>).map((e) => e as String).toList(),
  equipment: (json['equipment'] as List<dynamic>)
      .map((e) => e as String)
      .toList(),
  minutes: (json['minutes'] as num).toInt(),
  description: json['description'] as String,
  photos:
      (json['photos'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const [],
  publicCoordinates: json['publicCoordinates'] == null
      ? null
      : Coordinates.fromJson(json['publicCoordinates'] as Map<String, dynamic>),
);

Map<String, dynamic> _$CommunityPostToJson(_CommunityPost instance) =>
    <String, dynamic>{
      'id': instance.id,
      'observer': instance.observer.toJson(),
      'date': instance.date.toIso8601String(),
      'region': instance.region,
      'targets': instance.targets,
      'equipment': instance.equipment,
      'minutes': instance.minutes,
      'description': instance.description,
      'photos': instance.photos,
      'publicCoordinates': instance.publicCoordinates?.toJson(),
    };

_FollowRelationship _$FollowRelationshipFromJson(Map<String, dynamic> json) =>
    _FollowRelationship(
      observerId: json['observerId'] as String,
      followedAt: DateTime.parse(json['followedAt'] as String),
    );

Map<String, dynamic> _$FollowRelationshipToJson(_FollowRelationship instance) =>
    <String, dynamic>{
      'observerId': instance.observerId,
      'followedAt': instance.followedAt.toIso8601String(),
    };

_AIActionProposal _$AIActionProposalFromJson(Map<String, dynamic> json) =>
    _AIActionProposal(
      action: $enumDecode(_$AssistantActionEnumMap, json['action']),
      label: json['label'] as String,
      missionId: json['missionId'] as String?,
      targetId: json['targetId'] as String?,
      priority: $enumDecodeNullable(_$PriorityEnumMap, json['priority']),
    );

Map<String, dynamic> _$AIActionProposalToJson(_AIActionProposal instance) =>
    <String, dynamic>{
      'action': _$AssistantActionEnumMap[instance.action]!,
      'label': instance.label,
      'missionId': instance.missionId,
      'targetId': instance.targetId,
      'priority': _$PriorityEnumMap[instance.priority],
    };

const _$AssistantActionEnumMap = {
  AssistantAction.createMission: 'createMission',
  AssistantAction.addTarget: 'addTarget',
  AssistantAction.changePriority: 'changePriority',
  AssistantAction.compareLocations: 'compareLocations',
  AssistantAction.replan: 'replan',
};

_AIMessage _$AIMessageFromJson(Map<String, dynamic> json) => _AIMessage(
  text: json['text'] as String,
  fromUser: json['fromUser'] as bool,
  sentAt: DateTime.parse(json['sentAt'] as String),
  proposal: json['proposal'] == null
      ? null
      : AIActionProposal.fromJson(json['proposal'] as Map<String, dynamic>),
);

Map<String, dynamic> _$AIMessageToJson(_AIMessage instance) =>
    <String, dynamic>{
      'text': instance.text,
      'fromUser': instance.fromUser,
      'sentAt': instance.sentAt.toIso8601String(),
      'proposal': instance.proposal?.toJson(),
    };

_ObserverSettings _$ObserverSettingsFromJson(Map<String, dynamic> json) =>
    _ObserverSettings(
      imperial: json['imperial'] as bool? ?? false,
      notifications: json['notifications'] as bool? ?? false,
      nightMode: json['nightMode'] as bool? ?? false,
      shareCoordinates: json['shareCoordinates'] as bool? ?? false,
      scenario:
          $enumDecodeNullable(_$DemoScenarioEnumMap, json['scenario']) ??
          DemoScenario.successful,
    );

Map<String, dynamic> _$ObserverSettingsToJson(_ObserverSettings instance) =>
    <String, dynamic>{
      'imperial': instance.imperial,
      'notifications': instance.notifications,
      'nightMode': instance.nightMode,
      'shareCoordinates': instance.shareCoordinates,
      'scenario': _$DemoScenarioEnumMap[instance.scenario]!,
    };

const _$DemoScenarioEnumMap = {
  DemoScenario.successful: 'successful',
  DemoScenario.noLocations: 'noLocations',
  DemoScenario.partialVisibility: 'partialVisibility',
  DemoScenario.unfavorableWeather: 'unfavorableWeather',
  DemoScenario.failedRequest: 'failedRequest',
  DemoScenario.changedConditions: 'changedConditions',
  DemoScenario.offline: 'offline',
};

_ObserverWorkspace _$ObserverWorkspaceFromJson(
  Map<String, dynamic> json,
) => _ObserverWorkspace(
  profile: ObserverProfile.fromJson(json['profile'] as Map<String, dynamic>),
  settings: json['settings'] == null
      ? const ObserverSettings()
      : ObserverSettings.fromJson(json['settings'] as Map<String, dynamic>),
  signedIn: json['signedIn'] as bool? ?? true,
  equipment:
      (json['equipment'] as List<dynamic>?)
          ?.map((e) => Equipment.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  profiles:
      (json['profiles'] as List<dynamic>?)
          ?.map((e) => EquipmentProfile.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  missions:
      (json['missions'] as List<dynamic>?)
          ?.map((e) => ObservationMission.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  posts:
      (json['posts'] as List<dynamic>?)
          ?.map((e) => CommunityPost.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  follows:
      (json['follows'] as List<dynamic>?)
          ?.map((e) => FollowRelationship.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
);

Map<String, dynamic> _$ObserverWorkspaceToJson(_ObserverWorkspace instance) =>
    <String, dynamic>{
      'profile': instance.profile.toJson(),
      'settings': instance.settings.toJson(),
      'signedIn': instance.signedIn,
      'equipment': instance.equipment.map((e) => e.toJson()).toList(),
      'profiles': instance.profiles.map((e) => e.toJson()).toList(),
      'missions': instance.missions.map((e) => e.toJson()).toList(),
      'posts': instance.posts.map((e) => e.toJson()).toList(),
      'follows': instance.follows.map((e) => e.toJson()).toList(),
    };

_ObservationWindow _$ObservationWindowFromJson(Map<String, dynamic> json) =>
    _ObservationWindow(
      start: DateTime.parse(json['start'] as String),
      end: DateTime.parse(json['end'] as String),
    );

Map<String, dynamic> _$ObservationWindowToJson(_ObservationWindow instance) =>
    <String, dynamic>{
      'start': instance.start.toIso8601String(),
      'end': instance.end.toIso8601String(),
    };

_ForecastReading _$ForecastReadingFromJson(Map<String, dynamic> json) =>
    _ForecastReading(
      label: json['label'] as String,
      value: json['value'] as String?,
      interpretation: json['interpretation'] as String?,
      impact: json['impact'] as String,
    );

Map<String, dynamic> _$ForecastReadingToJson(_ForecastReading instance) =>
    <String, dynamic>{
      'label': instance.label,
      'value': instance.value,
      'interpretation': instance.interpretation,
      'impact': instance.impact,
    };

_HourlyConditions _$HourlyConditionsFromJson(Map<String, dynamic> json) =>
    _HourlyConditions(
      time: DateTime.parse(json['time'] as String),
      cloudPercent: (json['cloudPercent'] as num?)?.toInt(),
      suitability: (json['suitability'] as num?)?.toInt(),
    );

Map<String, dynamic> _$HourlyConditionsToJson(_HourlyConditions instance) =>
    <String, dynamic>{
      'time': instance.time.toIso8601String(),
      'cloudPercent': instance.cloudPercent,
      'suitability': instance.suitability,
    };

_ObservationForecast _$ObservationForecastFromJson(
  Map<String, dynamic> json,
) => _ObservationForecast(
  point: Coordinates.fromJson(json['point'] as Map<String, dynamic>),
  source: $enumDecode(_$DataSourceEnumMap, json['source']),
  issuedAt: json['issuedAt'] == null
      ? null
      : DateTime.parse(json['issuedAt'] as String),
  provenance: json['provenance'] as String?,
  summary: json['summary'] as String?,
  moonPhase: json['moonPhase'] as String?,
  overall: (json['overall'] as num?)?.toInt(),
  atmosphere: (json['atmosphere'] as num?)?.toInt(),
  darkness: json['darkness'] == null
      ? null
      : ObservationWindow.fromJson(json['darkness'] as Map<String, dynamic>),
  recommended: json['recommended'] == null
      ? null
      : ObservationWindow.fromJson(json['recommended'] as Map<String, dynamic>),
  readings:
      (json['readings'] as List<dynamic>?)
          ?.map((e) => ForecastReading.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  hours:
      (json['hours'] as List<dynamic>?)
          ?.map((e) => HourlyConditions.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
);

Map<String, dynamic> _$ObservationForecastToJson(
  _ObservationForecast instance,
) => <String, dynamic>{
  'point': instance.point.toJson(),
  'source': _$DataSourceEnumMap[instance.source]!,
  'issuedAt': instance.issuedAt?.toIso8601String(),
  'provenance': instance.provenance,
  'summary': instance.summary,
  'moonPhase': instance.moonPhase,
  'overall': instance.overall,
  'atmosphere': instance.atmosphere,
  'darkness': instance.darkness?.toJson(),
  'recommended': instance.recommended?.toJson(),
  'readings': instance.readings.map((e) => e.toJson()).toList(),
  'hours': instance.hours.map((e) => e.toJson()).toList(),
};

_SuitabilityFactor _$SuitabilityFactorFromJson(Map<String, dynamic> json) =>
    _SuitabilityFactor(
      label: json['label'] as String,
      score: (json['score'] as num?)?.toInt(),
      evidence: json['evidence'] as String,
    );

Map<String, dynamic> _$SuitabilityFactorToJson(_SuitabilityFactor instance) =>
    <String, dynamic>{
      'label': instance.label,
      'score': instance.score,
      'evidence': instance.evidence,
    };

_SuitabilityAssessment _$SuitabilityAssessmentFromJson(
  Map<String, dynamic> json,
) => _SuitabilityAssessment(
  status: $enumDecode(_$AssessmentStatusEnumMap, json['status']),
  summary: json['summary'] as String,
  source:
      $enumDecodeNullable(_$DataSourceEnumMap, json['source']) ??
      DataSource.demo,
  overall: (json['overall'] as num?)?.toInt(),
  factors:
      (json['factors'] as List<dynamic>?)
          ?.map((e) => SuitabilityFactor.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  hours:
      (json['hours'] as List<dynamic>?)
          ?.map((e) => HourlyConditions.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  affectedTargetIds:
      (json['affectedTargetIds'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const [],
  alternatives:
      (json['alternatives'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const [],
  affectedWindow: json['affectedWindow'] == null
      ? null
      : ObservationWindow.fromJson(
          json['affectedWindow'] as Map<String, dynamic>,
        ),
  canUseSchedule: json['canUseSchedule'] as bool? ?? true,
);

Map<String, dynamic> _$SuitabilityAssessmentToJson(
  _SuitabilityAssessment instance,
) => <String, dynamic>{
  'status': _$AssessmentStatusEnumMap[instance.status]!,
  'summary': instance.summary,
  'source': _$DataSourceEnumMap[instance.source]!,
  'overall': instance.overall,
  'factors': instance.factors.map((e) => e.toJson()).toList(),
  'hours': instance.hours.map((e) => e.toJson()).toList(),
  'affectedTargetIds': instance.affectedTargetIds,
  'alternatives': instance.alternatives,
  'affectedWindow': instance.affectedWindow?.toJson(),
  'canUseSchedule': instance.canUseSchedule,
};

const _$AssessmentStatusEnumMap = {
  AssessmentStatus.suitable: 'suitable',
  AssessmentStatus.poorConditions: 'poorConditions',
  AssessmentStatus.infeasible: 'infeasible',
  AssessmentStatus.insufficientData: 'insufficientData',
};

_EquipmentCatalogEntry _$EquipmentCatalogEntryFromJson(
  Map<String, dynamic> json,
) => _EquipmentCatalogEntry(
  id: json['id'] as String,
  maker: json['maker'] as String,
  model: json['model'] as String,
  kind: $enumDecode(_$EquipmentKindEnumMap, json['kind']),
  specifications: Map<String, String>.from(json['specifications'] as Map),
  manufacturerUrl: json['manufacturerUrl'] as String,
);

Map<String, dynamic> _$EquipmentCatalogEntryToJson(
  _EquipmentCatalogEntry instance,
) => <String, dynamic>{
  'id': instance.id,
  'maker': instance.maker,
  'model': instance.model,
  'kind': _$EquipmentKindEnumMap[instance.kind]!,
  'specifications': instance.specifications,
  'manufacturerUrl': instance.manufacturerUrl,
};

_TargetOutlook _$TargetOutlookFromJson(Map<String, dynamic> json) =>
    _TargetOutlook(
      targetId: json['targetId'] as String,
      observability: (json['observability'] as num?)?.toInt(),
      window: json['window'] == null
          ? null
          : ObservationWindow.fromJson(json['window'] as Map<String, dynamic>),
    );

Map<String, dynamic> _$TargetOutlookToJson(_TargetOutlook instance) =>
    <String, dynamic>{
      'targetId': instance.targetId,
      'observability': instance.observability,
      'window': instance.window?.toJson(),
    };
