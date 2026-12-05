import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../shared/providers.dart';
import 'api_models.dart';

final liveApiProvider = Provider<LiveApi>(
  (ref) => LiveApi(ref.watch(apiClientProvider)),
);

/// Typed access to the staging FastAPI contract. Every path is relative to
/// `/api/v1` (already included in `ASTROGAZE_API_BASE_URL`).
class LiveApi {
  const LiveApi(this._api);
  final ApiClient _api;

  Future<T> _get<T>(
    String path,
    T Function(Object? body) decode, {
    Map<String, dynamic>? query,
    String? observerId,
  }) => _api.request(path, decode, query: query, observerId: observerId);

  Future<T> _send<T>(
    String path,
    String method,
    T Function(Object? body) decode, {
    Object? body,
    String? observerId,
  }) => _api.request(
    path,
    decode,
    method: method,
    body: body,
    observerId: observerId,
  );

  // --- Public reads -------------------------------------------------------

  Future<List<TargetDto>> targets({
    String? query,
    int limit = 50,
    int offset = 0,
  }) => _get('/targets', (body) {
    final json = body is Json ? body : null;
    if (json != null) {
      return [for (final item in objects(json, 'items')) decodeTarget(item)];
    }
    return [for (final item in jsonList(body, 'targets')) decodeTarget(item)];
  }, query: {'q': ?query, 'limit': limit, 'offset': offset});

  Future<TargetDto> target(String id) => _get(
    '/targets/${Uri.encodeComponent(id)}',
    (body) => decodeTarget(jsonObject(body)),
  );

  Future<List<SiteDto>> sites({
    required String observerId,
    required double lat,
    required double lon,
    double radiusKm = 50,
  }) => _get(
    '/sites',
    (body) {
      final items = body is Json
          ? objects(body, 'items')
          : jsonList(body, 'sites');
      return [for (final item in items) decodeSite(item)];
    },
    query: {'lat': lat, 'lon': lon, 'radiusKm': radiusKm},
    observerId: observerId,
  );

  Future<SiteDto> site(String observerId, String id) => _get(
    '/sites/${Uri.encodeComponent(id)}',
    (body) => decodeSite(jsonObject(body)),
    observerId: observerId,
  );

  Future<BaselineDto> darkness({required double lat, required double lon}) =>
      _get(
        '/darkness',
        (body) => decodeBaseline(jsonObject(body)),
        query: {'lat': lat, 'lon': lon},
      );

  Future<QuizDto> darknessQuiz() =>
      _get('/darkness/quiz', (body) => decodeQuiz(jsonObject(body)));

  Future<List<PresetDto>> equipmentPresets() =>
      _get('/equipment/presets', (body) {
        final items = body is Json
            ? objects(body, 'items')
            : jsonList(body, 'presets');
        return [for (final item in items) decodePreset(item)];
      });

  Future<List<EquipmentProfileDto>> equipmentProfiles(String observerId) =>
      _get(
        '/me/equipment',
        (body) => [
          for (final item in jsonList(body, 'equipment profiles'))
            decodeEquipmentProfile(item),
        ],
        observerId: observerId,
      );

  Future<EquipmentProfileDto> createEquipmentProfile(
    String observerId,
    Json body,
  ) => _send(
    '/me/equipment',
    'POST',
    (response) => decodeEquipmentProfile(jsonObject(response)),
    body: body,
    observerId: observerId,
  );

  Future<EquipmentProfileDto> replaceEquipmentProfile(
    String observerId,
    String profileId,
    Json body,
  ) => _send(
    '/me/equipment/${Uri.encodeComponent(profileId)}',
    'PUT',
    (response) => decodeEquipmentProfile(jsonObject(response)),
    body: body,
    observerId: observerId,
  );

  // --- Observer reads -----------------------------------------------------

  Future<ObserverDashboardDto> dashboard(String observerId) => _get(
    '/me/dashboard',
    (body) => _decodeDashboard(jsonObject(body)),
    observerId: observerId,
  );

  Future<List<PlanSummaryDto>> plans(String observerId) =>
      _get('/me/plans', (body) {
        final items = body is Json
            ? objects(body, 'items')
            : jsonList(body, 'plans');
        return [for (final item in items) decodePlanSummary(item)];
      }, observerId: observerId);

  Future<SavedPlanDto> plan(String observerId, String planId) => _get(
    '/plans/${Uri.encodeComponent(planId)}',
    (body) => decodeSavedPlan(jsonObject(body)),
    observerId: observerId,
  );

  Future<MyProfileDto> myProfile(String observerId) => _get(
    '/me/profile',
    (body) => decodeMyProfile(jsonObject(body)),
    observerId: observerId,
  );

  Future<InboxDto> inbox(
    String observerId, {
    bool unreadOnly = false,
    int limit = 50,
    int offset = 0,
  }) => _get(
    '/me/notifications',
    (body) => decodeInbox(jsonObject(body)),
    query: {'limit': limit, 'offset': offset, 'unreadOnly': unreadOnly},
    observerId: observerId,
  );

  Future<List<TripDto>> trips(String observerId) => _get('/me/trips', (body) {
    final items = body is Json
        ? objects(body, 'items')
        : jsonList(body, 'trips');
    return [for (final item in items) decodeTrip(item)];
  }, observerId: observerId);

  Future<List<TripDto>> sessions(String observerId) =>
      _get('/me/sessions', (body) {
        final items = body is Json
            ? objects(body, 'items')
            : jsonList(body, 'sessions');
        return [for (final item in items) decodeTrip(item)];
      }, observerId: observerId);

  Future<LiveDto> live(String observerId, String tripId) => _get(
    '/trips/${Uri.encodeComponent(tripId)}/live',
    (body) => decodeLive(jsonObject(body)),
    observerId: observerId,
  );

  Future<SummaryDto> tripSummary(String observerId, String tripId) => _get(
    '/trips/${Uri.encodeComponent(tripId)}/summary',
    (body) => decodeSummary(jsonObject(body)),
    observerId: observerId,
  );

  Future<SummaryDto> sessionSummary(String observerId, String sessionId) =>
      _get(
        '/me/sessions/${Uri.encodeComponent(sessionId)}',
        (body) => decodeSummary(jsonObject(body)),
        observerId: observerId,
      );

  Future<ActivityPageDto> feed({
    String? cursor,
    int limit = 20,
    required String observerId,
  }) => _get(
    '/feed',
    (body) => decodeActivityPage(jsonObject(body)),
    query: {'limit': limit, 'cursor': ?cursor},
    observerId: observerId,
  );

  Future<ActivityDto> activity(String observerId, String activityId) => _get(
    '/activities/${Uri.encodeComponent(activityId)}',
    (body) => decodeActivity(jsonObject(body)),
    observerId: observerId,
  );

  Future<List<ObserverDto>> observers({
    String? query,
    required String observerId,
  }) => _get(
    '/observers',
    (body) {
      final items = body is Json
          ? objects(body, 'items')
          : jsonList(body, 'observers');
      return [for (final item in items) decodeObserver(item)];
    },
    query: {'q': ?query},
    observerId: observerId,
  );

  Future<({ObserverDto observer, bool following})> observer(
    String observerId,
    String handle,
  ) => _get('/observers/${Uri.encodeComponent(handle)}', (body) {
    final json = jsonObject(body);
    final observer = decodeObserver(json);
    return (observer: observer, following: boolean(json, 'following'));
  }, observerId: observerId);

  Future<List<ActivityDto>> observerActivities(
    String observerId,
    String handle,
  ) => _get(
    '/observers/${Uri.encodeComponent(handle)}/activities',
    (body) => decodeActivityPage(jsonObject(body)).items,
    observerId: observerId,
  );

  Future<SharePreviewDto> sharePreview(String observerId, String sessionId) =>
      _get(
        '/me/sessions/${Uri.encodeComponent(sessionId)}/share-preview',
        (body) => decodeSharePreview(jsonObject(body)),
        observerId: observerId,
      );

  Future<PublicationDto?> publication(String observerId, String sessionId) =>
      _get(
        '/me/sessions/${Uri.encodeComponent(sessionId)}/publication',
        (body) => decodePublication(body),
        observerId: observerId,
      );

  // --- Writes -------------------------------------------------------------

  Future<SavedPlanDto> createPlan(String observerId, {Object? body}) => _send(
    '/plans',
    'POST',
    (response) => decodeSavedPlan(jsonObject(response)),
    body: body ?? <String, dynamic>{},
    observerId: observerId,
  );

  Future<SavedPlanDto> patchPlan(String observerId, String planId, Json body) =>
      _send(
        '/plans/${Uri.encodeComponent(planId)}',
        'PATCH',
        (response) => decodeSavedPlan(jsonObject(response)),
        body: body,
        observerId: observerId,
      );

  Future<ComparisonDto> recommend(
    String observerId,
    String planId,
    Json body,
  ) => _send(
    '/plans/${Uri.encodeComponent(planId)}/recommendations',
    'POST',
    (response) => decodeComparison(jsonObject(response)),
    body: body,
    observerId: observerId,
  );

  Future<ComparisonDto> comparison(
    String observerId,
    String planId,
    String runId,
  ) => _get(
    '/plans/${Uri.encodeComponent(planId)}/recommendations/${Uri.encodeComponent(runId)}',
    (body) => decodeComparison(jsonObject(body)),
    observerId: observerId,
  );

  Future<TripDto> startTrip(String observerId, String planId, Json body) =>
      _send(
        '/plans/${Uri.encodeComponent(planId)}/trips',
        'POST',
        (response) => decodeTrip(jsonObject(response)),
        body: body,
        observerId: observerId,
      );

  Future<TripDto> postEvent(String observerId, String tripId, Json event) =>
      _send(
        '/trips/${Uri.encodeComponent(tripId)}/events',
        'POST',
        (response) => decodeTrip(jsonObject(response)),
        body: event,
        observerId: observerId,
      );

  Future<RevisionDto> proposeRevision(
    String observerId,
    String tripId,
    Json body,
  ) => _send(
    '/trips/${Uri.encodeComponent(tripId)}/revisions',
    'POST',
    (response) => decodeRevision(jsonObject(response)),
    body: body,
    observerId: observerId,
  );

  Future<RevisionDto> decideRevision(
    String observerId,
    String tripId,
    int version,
    Json body,
  ) => _send(
    '/trips/${Uri.encodeComponent(tripId)}/revisions/$version/decision',
    'POST',
    (response) => decodeRevision(jsonObject(response)),
    body: body,
    observerId: observerId,
  );

  Future<EvidenceDto> evidence(
    String observerId,
    String siteId, {
    required DateTime at,
    String? targetId,
    String weather = 'organizer',
  }) => _send(
    '/sites/${Uri.encodeComponent(siteId)}/evidence',
    'POST',
    (response) => decodeEvidence(jsonObject(response)),
    body: {
      'at': at.toUtc().toIso8601String(),
      'targetId': ?targetId,
      'weather': weather,
    },
    observerId: observerId,
  );

  Future<MyProfileDto> patchProfile(String observerId, Json body) => _send(
    '/me/profile',
    'PATCH',
    (response) => decodeMyProfile(jsonObject(response)),
    body: body,
    observerId: observerId,
  );

  Future<void> follow(String observerId, String handle, bool follow) => _send(
    '/me/following/${Uri.encodeComponent(handle)}',
    follow ? 'PUT' : 'DELETE',
    (response) => response,
    observerId: observerId,
  );

  Future<NoticeDto> markRead(String observerId, String noticeId) => _send(
    '/me/notifications/${Uri.encodeComponent(noticeId)}/read',
    'PUT',
    (response) => decodeNotice(jsonObject(response)),
    observerId: observerId,
  );

  Future<int> markAllRead(String observerId) => _send(
    '/me/notifications/read-all',
    'POST',
    (response) => integer(jsonObject(response), 'markedRead'),
    observerId: observerId,
  );

  Future<DarknessReportDto> submitDarknessReport(
    String observerId,
    Json body,
  ) => _send(
    '/darkness/reports',
    'POST',
    (response) => decodeDarknessReport(jsonObject(response)),
    body: body,
    observerId: observerId,
  );

  Future<List<DarknessReportDto>> myDarknessReports(String observerId) =>
      _get('/me/darkness-reports', (body) {
        final items = body is Json
            ? objects(body, 'items')
            : jsonList(body, 'reports');
        return [for (final item in items) decodeDarknessReport(item)];
      }, observerId: observerId);

  Future<SharePreviewDto> createSharePreview(
    String observerId,
    String sessionId,
    Json body,
  ) => _send(
    '/me/sessions/${Uri.encodeComponent(sessionId)}/share-preview',
    'POST',
    (response) => decodeSharePreview(jsonObject(response)),
    body: body,
    observerId: observerId,
  );

  Future<PublicationDto?> publish(
    String observerId,
    String sessionId,
    Json body,
  ) => _send(
    '/me/sessions/${Uri.encodeComponent(sessionId)}/publication',
    'PUT',
    (response) => decodePublication(response),
    body: body,
    observerId: observerId,
  );

  Future<void> revokePublication(String observerId, String sessionId) => _send(
    '/me/sessions/${Uri.encodeComponent(sessionId)}/publication',
    'DELETE',
    (response) => response,
    observerId: observerId,
  );

  // --- Decoding helpers ---------------------------------------------------

  ObserverDashboardDto _decodeDashboard(Json json) {
    final feed = objectOrNull(json, 'followedActivity');
    return (
      activePlan: _planSummary(objectOrNull(json, 'activePlan')),
      activeTrip: _tripOrNull(objectOrNull(json, 'activeTrip')),
      savedPlans: [
        for (final item in objects(json, 'savedPlans')) decodePlanSummary(item),
      ],
      latestTrip: _tripOrNull(objectOrNull(json, 'latestTrip')),
      latestSession: _tripOrNull(objectOrNull(json, 'latestSession')),
      followedActivity: feed == null
          ? (items: const <ActivityDto>[], nextCursor: null)
          : decodeActivityPage(feed),
    );
  }

  static PlanSummaryDto? _planSummary(Json? json) =>
      json == null ? null : decodePlanSummary(json);

  static TripDto? _tripOrNull(Json? json) =>
      json == null ? null : decodeTrip(json);
}

typedef ObserverDashboardDto = ({
  PlanSummaryDto? activePlan,
  TripDto? activeTrip,
  List<PlanSummaryDto> savedPlans,
  TripDto? latestTrip,
  TripDto? latestSession,
  ActivityPageDto followedActivity,
});

final liveProfileProvider = FutureProvider.autoDispose
    .family<MyProfileDto, String>((ref, observerId) {
      final token = CancelToken();
      ref.onDispose(token.cancel);
      return ref.watch(liveApiProvider).myProfile(observerId);
    }, retry: serviceRetry);
