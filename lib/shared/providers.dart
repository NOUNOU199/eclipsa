import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'demo_catalog.dart';
import 'equipment_catalog.dart';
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
final workspaceSourceProvider = Provider<WorkspaceSource>(
  (ref) => ref.watch(localRepositoryProvider),
);
final workspaceProvider =
    AsyncNotifierProvider<WorkspaceController, ObserverWorkspace>(
      WorkspaceController.new,
    );
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => ref.watch(localRepositoryProvider),
);
final missionsRepositoryProvider = Provider<MissionRepository>(
  (ref) => ref.watch(localRepositoryProvider),
);
final equipmentRepositoryProvider = Provider<EquipmentRepository>(
  (ref) => ref.watch(localRepositoryProvider),
);
final communityRepositoryProvider = Provider<CommunityRepository>(
  (ref) => ref.watch(localRepositoryProvider),
);
final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => ref.watch(localRepositoryProvider),
);

class WorkspaceController extends AsyncNotifier<ObserverWorkspace> {
  @override
  Future<ObserverWorkspace> build() =>
      ref.watch(workspaceSourceProvider).read();

  Future<void> apply(Future<void> operation) async {
    await operation;
    state = AsyncData(await ref.read(workspaceSourceProvider).read());
  }

  Future<void> saveMission(ObservationMission mission) =>
      apply(ref.read(missionsRepositoryProvider).save(mission));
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
  (ref) => ref.watch(_demoServiceProvider),
);
final locationRepositoryProvider = Provider<LocationRepository>(
  (ref) => ref.watch(_demoServiceProvider),
);
final recommendationRepositoryProvider = Provider<RecommendationRepository>(
  (ref) => ref.watch(_demoServiceProvider),
);
final planRepositoryProvider = Provider<ObservationPlanRepository>(
  (ref) => ref.watch(_demoServiceProvider),
);
final flightRepositoryProvider = Provider<FlightDeckRepository>(
  (ref) => ref.watch(_demoServiceProvider),
);
final copilotRepositoryProvider = Provider<AICopilotRepository>(
  (ref) => ref.watch(_demoServiceProvider),
);
final catalogProvider = Provider(
  (ref) => ref.watch(astronomyRepositoryProvider).catalog,
);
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
final siteMarkersProvider = Provider((ref) => demoLocations);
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
    id: 'mission-${date.microsecondsSinceEpoch}',
    requirements: ObservationRequirements(
      start: start,
      end: start.add(const Duration(hours: 3)),
      origin: origin,
    ),
    targets: [if (targetId != null) TargetRequest(targetId: targetId)],
  );
}

final forecastRepositoryProvider = Provider<ObservationForecastRepository>(
  (ref) => ref.watch(_demoServiceProvider),
);
final equipmentCatalogRepositoryProvider = Provider<EquipmentCatalogRepository>(
  (ref) => const BundledEquipmentCatalog(),
);

typedef ForecastQuery = ({Coordinates point, DateTime night});
final observationForecastProvider = FutureProvider.autoDispose
    .family<ObservationForecast, ForecastQuery>(
      (ref, query) => ref
          .watch(forecastRepositoryProvider)
          .forecast(query.point, query.night),
      retry: serviceRetry,
    );
final targetOutlookProvider = FutureProvider.autoDispose
    .family<List<TargetOutlook>, ForecastQuery>(
      (ref, query) => ref
          .watch(forecastRepositoryProvider)
          .outlook(query.point, query.night),
      retry: serviceRetry,
    );
final nearbyLocationsProvider = FutureProvider.autoDispose
    .family<List<ObservationLocation>, Coordinates>(
      (ref, point) => ref.watch(forecastRepositoryProvider).nearby(point),
      retry: serviceRetry,
    );

ForecastQuery forecastQuery(Coordinates point, [DateTime? date]) {
  final now = date ?? DateTime.now();
  final night = date == null && now.hour < 7
      ? now.subtract(const Duration(days: 1))
      : now;
  return (point: point, night: DateTime(night.year, night.month, night.day));
}

Duration? serviceRetry(int attempt, Object error) => error is FeatureException
    ? null
    : ProviderContainer.defaultRetry(attempt, error);
