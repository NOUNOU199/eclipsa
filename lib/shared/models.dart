import 'package:freezed_annotation/freezed_annotation.dart';

part 'models.freezed.dart';
part 'models.g.dart';

enum DataSource { demo, device, backend, estimated, measured, unavailable }

enum TargetKind { planet, star, galaxy, nebula, cluster, other }

enum Priority { high, medium, low }

enum AvailabilityMode { fixed, now, flexible, allNight }

enum AssessmentStatus { suitable, poorConditions, infeasible, insufficientData }

enum ObservationMode { visual, astrophotography, both }

enum MissionStatus { draft, upcoming, active, completed }

enum EquipmentKind {
  telescope,
  mount,
  eyepiece,
  camera,
  filter,
  barlow,
  accessory,
  lens,
  binoculars,
  spottingScope,
}

enum LocationMode { exact, alternatives }

enum TargetOutcome { observed, skipped }

enum DemoScenario {
  successful,
  noLocations,
  partialVisibility,
  unfavorableWeather,
  failedRequest,
  changedConditions,
  offline,
}

enum AssistantAction {
  createMission,
  addTarget,
  changePriority,
  compareLocations,
  replan,
}

@freezed
abstract class Coordinates with _$Coordinates {
  const Coordinates._();
  const factory Coordinates(double latitude, double longitude) = _Coordinates;
  factory Coordinates.fromJson(Map<String, dynamic> json) =>
      _$CoordinatesFromJson(json);
  String get label =>
      '${latitude.toStringAsFixed(5)}°, ${longitude.toStringAsFixed(5)}°';
}

@freezed
abstract class User with _$User {
  const factory User({required String id, required String username}) = _User;
  factory User.fromJson(Map<String, dynamic> json) => _$UserFromJson(json);
}

@freezed
abstract class ObserverProfile with _$ObserverProfile {
  const factory ObserverProfile({
    required User user,
    required String name,
    @Default('') String bio,
    String? image,
    @Default(0) int followers,
    @Default(0) int following,
  }) = _ObserverProfile;
  factory ObserverProfile.fromJson(Map<String, dynamic> json) =>
      _$ObserverProfileFromJson(json);
}

@freezed
abstract class Equipment with _$Equipment {
  const factory Equipment({
    required String id,
    required String name,
    required EquipmentKind kind,
    @Default(false) bool optional,
    String? catalogId,
    @Default({}) Map<String, String> specifications,
  }) = _Equipment;
  factory Equipment.fromJson(Map<String, dynamic> json) =>
      _$EquipmentFromJson(json);
}

@freezed
abstract class EquipmentProfile with _$EquipmentProfile {
  const factory EquipmentProfile({
    required String id,
    required String name,
    @Default([]) List<Equipment> items,
  }) = _EquipmentProfile;
  factory EquipmentProfile.fromJson(Map<String, dynamic> json) =>
      _$EquipmentProfileFromJson(json);
}

@freezed
abstract class AstronomicalVisibility with _$AstronomicalVisibility {
  const factory AstronomicalVisibility({
    required String label,
    @Default(DataSource.demo) DataSource source,
    DateTime? start,
    DateTime? end,
  }) = _AstronomicalVisibility;
  factory AstronomicalVisibility.fromJson(Map<String, dynamic> json) =>
      _$AstronomicalVisibilityFromJson(json);
}

@freezed
abstract class CelestialTarget with _$CelestialTarget {
  const factory CelestialTarget({
    required String id,
    required String name,
    required TargetKind kind,
    required String description,
    required String constellation,
    required String image,
    double? magnitude,
    String? angularSize,
    AstronomicalVisibility? visibility,
    @Default([]) List<String> suitableEquipment,
  }) = _CelestialTarget;
  factory CelestialTarget.fromJson(Map<String, dynamic> json) =>
      _$CelestialTargetFromJson(json);
}

@freezed
abstract class TargetRequest with _$TargetRequest {
  const factory TargetRequest({
    required String targetId,
    @Default(Priority.medium) Priority priority,
    @Default(20) int minutes,
    @Default('') String preferences,
    @Default(false) bool mustSee,
  }) = _TargetRequest;
  factory TargetRequest.fromJson(Map<String, dynamic> json) =>
      _$TargetRequestFromJson(json);
}

@freezed
abstract class ObservationRequirements with _$ObservationRequirements {
  const factory ObservationRequirements({
    @Default('') String name,
    required DateTime start,
    required DateTime end,
    @Default(120) int minutes,
    @Default(AvailabilityMode.fixed) AvailabilityMode availability,
    @Default(0) int setupMinutes,
    DateTime? returnDeadline,
    @Default(ObservationMode.visual) ObservationMode mode,
    Coordinates? origin,
    @Default(LocationMode.exact) LocationMode locationMode,
    double? maxTravelKm,
    @Default('') String skyPreferences,
    @Default('') String accessibility,
    @Default('') String equipmentRestrictions,
  }) = _ObservationRequirements;
  factory ObservationRequirements.fromJson(Map<String, dynamic> json) =>
      _$ObservationRequirementsFromJson(json);
}

@freezed
abstract class ObservationLocation with _$ObservationLocation {
  const factory ObservationLocation({
    required Coordinates coordinates,
    String? name,
    double? elevationMeters,
    String? terrain,
    String? access,
    String? horizon,
    String? photo,
  }) = _ObservationLocation;
  factory ObservationLocation.fromJson(Map<String, dynamic> json) =>
      _$ObservationLocationFromJson(json);
}

@freezed
abstract class AtmosphericConditions with _$AtmosphericConditions {
  const factory AtmosphericConditions({
    @Default(DataSource.demo) DataSource source,
    DateTime? updatedAt,
    String? summary,
    int? cloudPercent,
    int? humidityPercent,
    double? windKmh,
    double? temperatureC,
    String? seeing,
    String? transparency,
    int? moonPercent,
  }) = _AtmosphericConditions;
  factory AtmosphericConditions.fromJson(Map<String, dynamic> json) =>
      _$AtmosphericConditionsFromJson(json);
}

@freezed
abstract class SkyDarkness with _$SkyDarkness {
  const factory SkyDarkness({
    required DataSource source,
    int? bortle,
    double? brightness,
    String? lightPollution,
    required String explanation,
  }) = _SkyDarkness;
  factory SkyDarkness.fromJson(Map<String, dynamic> json) =>
      _$SkyDarknessFromJson(json);
}

@freezed
abstract class ScheduledTarget with _$ScheduledTarget {
  const factory ScheduledTarget({
    required String targetId,
    required DateTime start,
    required DateTime end,
    required Priority priority,
    required AstronomicalVisibility visibility,
    @Default([]) List<String> equipment,
    required String advice,
  }) = _ScheduledTarget;
  factory ScheduledTarget.fromJson(Map<String, dynamic> json) =>
      _$ScheduledTargetFromJson(json);
}

@freezed
abstract class PreliminaryObservationSchedule
    with _$PreliminaryObservationSchedule {
  const factory PreliminaryObservationSchedule({
    @Default([]) List<ScheduledTarget> targets,
    required int requestedCount,
  }) = _PreliminaryObservationSchedule;
  factory PreliminaryObservationSchedule.fromJson(Map<String, dynamic> json) =>
      _$PreliminaryObservationScheduleFromJson(json);
}

@freezed
abstract class LocationEvaluation with _$LocationEvaluation {
  const factory LocationEvaluation({
    required ObservationLocation location,
    required AtmosphericConditions atmosphere,
    required SkyDarkness darkness,
  }) = _LocationEvaluation;
  factory LocationEvaluation.fromJson(Map<String, dynamic> json) =>
      _$LocationEvaluationFromJson(json);
}

@freezed
abstract class CandidateLocation with _$CandidateLocation {
  const factory CandidateLocation({
    required LocationEvaluation evaluation,
    required PreliminaryObservationSchedule schedule,
    double? distanceKm,
    int? score,
    SuitabilityAssessment? assessment,
    @Default([]) List<String> advantages,
    @Default([]) List<String> drawbacks,
  }) = _CandidateLocation;
  factory CandidateLocation.fromJson(Map<String, dynamic> json) =>
      _$CandidateLocationFromJson(json);
}

@freezed
abstract class LocationRecommendation with _$LocationRecommendation {
  const factory LocationRecommendation({
    required Coordinates origin,
    required LocationMode mode,
    required List<CandidateLocation> candidates,
  }) = _LocationRecommendation;
  factory LocationRecommendation.fromJson(Map<String, dynamic> json) =>
      _$LocationRecommendationFromJson(json);
}

@freezed
abstract class ScheduleVersion with _$ScheduleVersion {
  const factory ScheduleVersion({
    required int number,
    required DateTime createdAt,
    required String reason,
    required List<ScheduledTarget> targets,
    @Default([]) List<String> affectedTargetIds,
  }) = _ScheduleVersion;
  factory ScheduleVersion.fromJson(Map<String, dynamic> json) =>
      _$ScheduleVersionFromJson(json);
}

@freezed
abstract class ObservationPlan with _$ObservationPlan {
  const ObservationPlan._();
  const factory ObservationPlan({
    required List<ScheduleVersion> versions,
    @Default(DataSource.demo) DataSource source,
  }) = _ObservationPlan;
  factory ObservationPlan.fromJson(Map<String, dynamic> json) =>
      _$ObservationPlanFromJson(json);
  ScheduleVersion get current => versions.last;
}

@freezed
abstract class Trip with _$Trip {
  const factory Trip({
    required Coordinates origin,
    required Coordinates destination,
    double? distanceKm,
    int? durationMinutes,
    String? route,
    DateTime? arrival,
  }) = _Trip;
  factory Trip.fromJson(Map<String, dynamic> json) => _$TripFromJson(json);
}

@freezed
abstract class EquipmentChecklist with _$EquipmentChecklist {
  const factory EquipmentChecklist({
    @Default([]) List<String> preparedIds,
    @Default([]) List<String> missingIds,
    @Default(false) bool confirmed,
  }) = _EquipmentChecklist;
  factory EquipmentChecklist.fromJson(Map<String, dynamic> json) =>
      _$EquipmentChecklistFromJson(json);
}

@freezed
abstract class SessionResult with _$SessionResult {
  const factory SessionResult({
    required String targetId,
    required TargetOutcome outcome,
    required DateTime recordedAt,
  }) = _SessionResult;
  factory SessionResult.fromJson(Map<String, dynamic> json) =>
      _$SessionResultFromJson(json);
}

@freezed
abstract class ObservationSession with _$ObservationSession {
  const factory ObservationSession({
    required DateTime startedAt,
    required DateTime endedAt,
    required int elapsedSeconds,
    required List<SessionResult> results,
    @Default('') String notes,
    @Default([]) List<String> photoPaths,
  }) = _ObservationSession;
  factory ObservationSession.fromJson(Map<String, dynamic> json) =>
      _$ObservationSessionFromJson(json);
}

@freezed
abstract class ObservationMission with _$ObservationMission {
  const factory ObservationMission({
    required String id,
    required ObservationRequirements requirements,
    @Default(MissionStatus.draft) MissionStatus status,
    @Default([]) List<TargetRequest> targets,
    EquipmentProfile? equipment,
    CandidateLocation? selectedLocation,
    ObservationPlan? plan,
    Trip? trip,
    @Default(EquipmentChecklist()) EquipmentChecklist checklist,
    DateTime? startedAt,
    DateTime? runningSince,
    @Default(0) int elapsedSeconds,
    @Default([]) List<SessionResult> results,
    @Default('') String notes,
    ObservationSession? session,
  }) = _ObservationMission;
  factory ObservationMission.fromJson(Map<String, dynamic> json) =>
      _$ObservationMissionFromJson(json);
}

@freezed
abstract class CommunityPost with _$CommunityPost {
  const factory CommunityPost({
    required String id,
    required ObserverProfile observer,
    required DateTime date,
    required String region,
    required List<String> targets,
    required List<String> equipment,
    required int minutes,
    required String description,
    @Default([]) List<String> photos,
    Coordinates? publicCoordinates,
  }) = _CommunityPost;
  factory CommunityPost.fromJson(Map<String, dynamic> json) =>
      _$CommunityPostFromJson(json);
}

@freezed
abstract class FollowRelationship with _$FollowRelationship {
  const factory FollowRelationship({
    required String observerId,
    required DateTime followedAt,
  }) = _FollowRelationship;
  factory FollowRelationship.fromJson(Map<String, dynamic> json) =>
      _$FollowRelationshipFromJson(json);
}

@freezed
abstract class AIActionProposal with _$AIActionProposal {
  const factory AIActionProposal({
    required AssistantAction action,
    required String label,
    String? missionId,
    String? targetId,
    Priority? priority,
  }) = _AIActionProposal;
  factory AIActionProposal.fromJson(Map<String, dynamic> json) =>
      _$AIActionProposalFromJson(json);
}

@freezed
abstract class AIMessage with _$AIMessage {
  const factory AIMessage({
    required String text,
    required bool fromUser,
    required DateTime sentAt,
    AIActionProposal? proposal,
  }) = _AIMessage;
  factory AIMessage.fromJson(Map<String, dynamic> json) =>
      _$AIMessageFromJson(json);
}

@freezed
abstract class ObserverSettings with _$ObserverSettings {
  const factory ObserverSettings({
    @Default(false) bool imperial,
    @Default(false) bool notifications,
    @Default(false) bool nightMode,
    @Default(false) bool shareCoordinates,
    @Default(DemoScenario.successful) DemoScenario scenario,
  }) = _ObserverSettings;
  factory ObserverSettings.fromJson(Map<String, dynamic> json) =>
      _$ObserverSettingsFromJson(json);
}

@freezed
abstract class ObserverWorkspace with _$ObserverWorkspace {
  const factory ObserverWorkspace({
    required ObserverProfile profile,
    @Default(ObserverSettings()) ObserverSettings settings,
    @Default(true) bool signedIn,
    @Default([]) List<Equipment> equipment,
    @Default([]) List<EquipmentProfile> profiles,
    @Default([]) List<ObservationMission> missions,
    @Default([]) List<CommunityPost> posts,
    @Default([]) List<FollowRelationship> follows,
  }) = _ObserverWorkspace;
  factory ObserverWorkspace.fromJson(Map<String, dynamic> json) =>
      _$ObserverWorkspaceFromJson(json);
}

@freezed
abstract class ObservationWindow with _$ObservationWindow {
  const factory ObservationWindow({
    required DateTime start,
    required DateTime end,
  }) = _ObservationWindow;
  factory ObservationWindow.fromJson(Map<String, dynamic> json) =>
      _$ObservationWindowFromJson(json);
}

@freezed
abstract class ForecastReading with _$ForecastReading {
  const factory ForecastReading({
    required String label,
    String? value,
    String? interpretation,
    required String impact,
  }) = _ForecastReading;
  factory ForecastReading.fromJson(Map<String, dynamic> json) =>
      _$ForecastReadingFromJson(json);
}

@freezed
abstract class HourlyConditions with _$HourlyConditions {
  const factory HourlyConditions({
    required DateTime time,
    int? cloudPercent,
    int? suitability,
  }) = _HourlyConditions;
  factory HourlyConditions.fromJson(Map<String, dynamic> json) =>
      _$HourlyConditionsFromJson(json);
}

@freezed
abstract class ObservationForecast with _$ObservationForecast {
  const factory ObservationForecast({
    required Coordinates point,
    required DataSource source,
    DateTime? issuedAt,
    String? provenance,
    String? summary,
    String? moonPhase,
    int? overall,
    int? atmosphere,
    ObservationWindow? darkness,
    ObservationWindow? recommended,
    @Default([]) List<ForecastReading> readings,
    @Default([]) List<HourlyConditions> hours,
  }) = _ObservationForecast;
  factory ObservationForecast.fromJson(Map<String, dynamic> json) =>
      _$ObservationForecastFromJson(json);
}

@freezed
abstract class SuitabilityFactor with _$SuitabilityFactor {
  const factory SuitabilityFactor({
    required String label,
    int? score,
    required String evidence,
  }) = _SuitabilityFactor;
  factory SuitabilityFactor.fromJson(Map<String, dynamic> json) =>
      _$SuitabilityFactorFromJson(json);
}

@freezed
abstract class SuitabilityAssessment with _$SuitabilityAssessment {
  const factory SuitabilityAssessment({
    required AssessmentStatus status,
    required String summary,
    @Default(DataSource.demo) DataSource source,
    int? overall,
    @Default([]) List<SuitabilityFactor> factors,
    @Default([]) List<HourlyConditions> hours,
    @Default([]) List<String> affectedTargetIds,
    @Default([]) List<String> alternatives,
    ObservationWindow? affectedWindow,
    @Default(true) bool canUseSchedule,
  }) = _SuitabilityAssessment;
  factory SuitabilityAssessment.fromJson(Map<String, dynamic> json) =>
      _$SuitabilityAssessmentFromJson(json);
}

@freezed
abstract class EquipmentCatalogEntry with _$EquipmentCatalogEntry {
  const factory EquipmentCatalogEntry({
    required String id,
    required String maker,
    required String model,
    required EquipmentKind kind,
    required Map<String, String> specifications,
    required String manufacturerUrl,
  }) = _EquipmentCatalogEntry;
  factory EquipmentCatalogEntry.fromJson(Map<String, dynamic> json) =>
      _$EquipmentCatalogEntryFromJson(json);
}

@freezed
abstract class TargetOutlook with _$TargetOutlook {
  const factory TargetOutlook({
    required String targetId,
    int? observability,
    ObservationWindow? window,
  }) = _TargetOutlook;
  factory TargetOutlook.fromJson(Map<String, dynamic> json) =>
      _$TargetOutlookFromJson(json);
}
