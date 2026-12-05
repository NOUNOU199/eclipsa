import 'models.dart';

abstract interface class AuthRepository {
  Future<bool> hasLocalObserver();
  Future<void> createLocalObserver(String displayName);
  Future<void> signIn();
  Future<void> signOut();
}

abstract interface class WorkspaceSource {
  Future<ObserverWorkspace> read();
}

abstract interface class WorkspaceStorage {
  Future<ObserverWorkspace?> load();
  Future<void> save(ObserverWorkspace workspace);
}

abstract interface class MissionRepository {
  Future<List<ObservationMission>> list();
  Future<void> save(ObservationMission mission);
}

abstract interface class LocationRepository {
  Future<List<ObservationLocation>> search(String query);
  Future<LocationEvaluation> evaluate(Coordinates coordinates);
}

abstract interface class AstronomyRepository {
  List<CelestialTarget> get catalog;
  AtmosphericConditions get tonight;
  SkyDarkness get tonightDarkness;
}

abstract interface class EquipmentRepository {
  Future<void> saveEquipment(Equipment equipment);
  Future<void> saveProfile(EquipmentProfile profile);
  Future<void> deleteEquipment(String id);
  Future<void> deleteProfile(String id);
}

abstract interface class RecommendationRepository {
  Future<LocationRecommendation> recommend(ObservationMission mission);
}

abstract interface class ObservationPlanRepository {
  Future<ObservationPlan> create(CandidateLocation location);
}

abstract interface class FlightDeckRepository {
  Future<AtmosphericConditions> conditions(ObservationMission mission);
  Future<ScheduleVersion> propose(ObservationMission mission);
}

abstract interface class CommunityRepository {
  List<CommunityPost> get demoFeed;
  List<ObserverProfile> get observers;
  Future<void> publish(CommunityPost post);
  Future<void> unpublish(String id);
  Future<void> setFollowing(String id, bool follow);
}

abstract interface class ProfileRepository {
  Future<void> saveProfileDetails(ObserverProfile profile);
  Future<void> saveSettings(ObserverSettings settings);
}

class CopilotContext {
  const CopilotContext(
    this.section, {
    this.coordinates,
    this.missionId,
    this.targetId,
    this.missionName,
  });
  final String section;
  final Coordinates? coordinates;
  final String? missionId;
  final String? targetId;
  final String? missionName;
}

abstract interface class AICopilotRepository {
  Future<AIMessage> reply(List<AIMessage> history, CopilotContext context);
}

class FeatureException implements Exception {
  const FeatureException(
    this.message, {
    this.offline = false,
    this.statusCode,
    this.transient = false,
  });
  final String message;
  final bool offline;
  final int? statusCode;

  /// A failure that may succeed if the same request is retried later.
  final bool transient;
  @override
  String toString() => message;
}

abstract interface class ObservationForecastRepository {
  Future<ObservationForecast> forecast(Coordinates point, DateTime night);
  Future<List<TargetOutlook>> outlook(Coordinates point, DateTime night);
  Future<List<ObservationLocation>> nearby(Coordinates origin);
}

abstract interface class EquipmentCatalogRepository {
  List<EquipmentCatalogEntry> search(String query, {EquipmentKind? kind});
}
