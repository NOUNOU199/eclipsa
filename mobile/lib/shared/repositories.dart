import 'models.dart';

abstract interface class AuthRepository {
  Future<void> signIn({String? email, String? password});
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

  /// Matches the web's saved-plans rule: only drafts without comparisons or
  /// trips can be deleted.
  bool canDeleteDraft(ObservationMission mission);

  /// Deletes the draft on every device. Throws a [FeatureException] with
  /// status 404 when it is already gone and 409 when it changed or gained a
  /// comparison or trip.
  Future<void> deleteDraft(ObservationMission mission);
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
  const FeatureException(this.message, {this.offline = false, this.statusCode});
  final String message;
  final bool offline;
  final int? statusCode;
  @override
  String toString() => message;
}
