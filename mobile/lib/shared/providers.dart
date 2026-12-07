import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthFlowType, GoTrueClient;

import '../core/api_client.dart';
import '../integration/contracts.dart';
import '../integration/connection.dart';
import '../integration/hosted_workspace.dart';

import 'demo_catalog.dart';
import 'demo_services.dart';
import 'models.dart';
import 'repositories.dart';
import 'workspace_repository.dart';

final workspaceStorageProvider = Provider<WorkspaceStorage>(
  (ref) => PreferencesWorkspaceStorage(SharedPreferencesAsync()),
);
final localRepositoryProvider = Provider(
  (ref) => LocalWorkspaceRepository(ref.watch(workspaceStorageProvider)),
);
final hostedAuthProvider = Provider<GoTrueClient?>((ref) => null);

/// A separate Auth client per password reset, so the short-lived recovery
/// session never signs the app in or gets stored on the device.
final recoveryAuthProvider = Provider<GoTrueClient Function()>(
  (ref) =>
      () => GoTrueClient(
        url: '$hostedSupabase/auth/v1',
        headers: {'apikey': publishableKey},
        autoRefreshToken: false,
        flowType: AuthFlowType.implicit,
      ),
);
final hostedWorkspaceProvider = Provider<HostedWorkspace?>((ref) {
  final auth = ref.watch(hostedAuthProvider);
  return auth == null
      ? null
      : HostedWorkspace(
          ref.watch(apiClientProvider),
          auth,
          SharedPreferencesAsync(),
        );
});
final workspaceSourceProvider = Provider<WorkspaceSource>(
  (ref) =>
      (ref.watch(hostedWorkspaceProvider) as WorkspaceSource?) ??
      ref.watch(localRepositoryProvider),
);
final workspaceProvider =
    AsyncNotifierProvider<WorkspaceController, ObserverWorkspace>(
      WorkspaceController.new,
    );
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) =>
      (ref.watch(hostedWorkspaceProvider) as AuthRepository?) ??
      ref.watch(localRepositoryProvider),
);
final missionsRepositoryProvider = Provider<MissionRepository>(
  (ref) =>
      (ref.watch(hostedWorkspaceProvider) as MissionRepository?) ??
      ref.watch(localRepositoryProvider),
);
final equipmentRepositoryProvider = Provider<EquipmentRepository>(
  (ref) =>
      (ref.watch(hostedWorkspaceProvider) as EquipmentRepository?) ??
      ref.watch(localRepositoryProvider),
);
final communityRepositoryProvider = Provider<CommunityRepository>(
  (ref) =>
      (ref.watch(hostedWorkspaceProvider) as CommunityRepository?) ??
      ref.watch(localRepositoryProvider),
);
final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) =>
      (ref.watch(hostedWorkspaceProvider) as ProfileRepository?) ??
      ref.watch(localRepositoryProvider),
);

class WorkspaceController extends AsyncNotifier<ObserverWorkspace> {
  @override
  Future<ObserverWorkspace> build() {
    final source = ref.watch(workspaceSourceProvider);
    final auth = ref.watch(hostedAuthProvider);
    final subscription = auth?.onAuthStateChange.listen((change) {
      if (change.event.name == 'signedOut' && ref.mounted) ref.invalidateSelf();
    });
    if (subscription != null) ref.onDispose(subscription.cancel);
    return source.read();
  }

  Future<void> reload() async {
    final latest = await ref.read(workspaceSourceProvider).read();
    if (ref.mounted) state = AsyncData(latest);
  }

  Future<void> apply(Future<void> operation) async {
    await operation;
    if (ref.mounted) await reload();
  }

  Future<void> saveMission(ObservationMission mission) =>
      apply(ref.read(missionsRepositoryProvider).save(mission));

  /// Deletes a draft, then refreshes. A 404 or 409 also refreshes, because the
  /// draft changed elsewhere, like the web's saved-plans page.
  Future<void> deleteDraft(ObservationMission mission) async {
    try {
      await ref.read(missionsRepositoryProvider).deleteDraft(mission);
    } on FeatureException catch (error) {
      if (error.statusCode == 404 || error.statusCode == 409) {
        if (ref.mounted) await reload().catchError((Object _) {});
      }
      rethrow;
    }
    if (ref.mounted) await reload();
  }
}

final demoScenarioProvider = Provider(
  (ref) =>
      ref.watch(workspaceProvider).asData?.value.settings.scenario ??
      DemoScenario.successful,
);
final _demoServiceProvider = Provider(
  (ref) => DemoServices(ref.watch(demoScenarioProvider)),
);
final astronomyRepositoryProvider = Provider<AstronomyRepository>(
  (ref) =>
      (ref.watch(hostedWorkspaceProvider) as AstronomyRepository?) ??
      ref.watch(_demoServiceProvider),
);
final locationRepositoryProvider = Provider<LocationRepository>(
  (ref) =>
      (ref.watch(hostedWorkspaceProvider) as LocationRepository?) ??
      ref.watch(_demoServiceProvider),
);
final recommendationRepositoryProvider = Provider<RecommendationRepository>((
  ref,
) {
  final hosted = ref.watch(hostedWorkspaceProvider);
  return hosted == null
      ? ref.watch(_demoServiceProvider)
      : HostedRecommendation(hosted);
});
final planRepositoryProvider = Provider<ObservationPlanRepository>((ref) {
  final hosted = ref.watch(hostedWorkspaceProvider);
  return hosted == null ? ref.watch(_demoServiceProvider) : HostedPlanPreview();
});
final flightRepositoryProvider = Provider<FlightDeckRepository>((ref) {
  final hosted = ref.watch(hostedWorkspaceProvider);
  return hosted == null
      ? ref.watch(_demoServiceProvider)
      : HostedFlightDeck(hosted);
});
final copilotRepositoryProvider = Provider<AICopilotRepository>(
  (ref) => ref.watch(_demoServiceProvider),
);
final catalogProvider = Provider((ref) {
  ref.watch(workspaceProvider);
  return ref.watch(astronomyRepositoryProvider).catalog;
});

final targetSearchProvider = FutureProvider.autoDispose
    .family<List<CelestialTarget>, String>((ref, query) async {
      final hosted = ref.watch(hostedWorkspaceProvider);
      if (hosted == null || query.trim().isEmpty) {
        return ref.watch(catalogProvider);
      }
      await Future<void>.delayed(const Duration(milliseconds: 300));
      if (!ref.mounted) return [];
      final result = await hosted.searchTargets(query.trim());
      if (ref.mounted) ref.invalidate(catalogProvider);
      return result;
    });
final targetProvider = Provider.family<CelestialTarget?, String>(
  (ref, id) =>
      ref.watch(catalogProvider).where((target) => target.id == id).firstOrNull,
);
final missionProvider = Provider.family<ObservationMission?, String>(
  (ref, id) => ref
      .watch(workspaceProvider)
      .asData
      ?.value
      .missions
      .where((mission) => mission.id == id)
      .firstOrNull,
);
final initialCoordinatesProvider = Provider((ref) => homeOrigin);
final featuredImageProvider = Provider((ref) => 'carina.jpg');
final siteMarkersProvider = Provider<List<ObservationLocation>>(
  (ref) =>
      ref.watch(hostedWorkspaceProvider) == null ? demoLocations : const [],
);
final feedProvider = Provider(
  (ref) => [
    ...?ref.watch(workspaceProvider).asData?.value.posts,
    ...ref.watch(communityRepositoryProvider).demoFeed,
  ],
);

ObservationMission newMission(
  Coordinates? origin,
  String? targetId, {
  DateTime? now,
}) {
  final date = now ?? DateTime.now();
  var start = DateTime(date.year, date.month, date.day, 20);
  if (start.isBefore(date)) {
    start = DateTime(date.year, date.month, date.day + 1, 20);
  }
  return ObservationMission(
    id: newUuid(),
    requirements: ObservationRequirements(
      start: start,
      end: start.add(const Duration(hours: 3)),
      origin: origin,
    ),
    targets: [if (targetId != null) TargetRequest(targetId: targetId)],
  );
}
