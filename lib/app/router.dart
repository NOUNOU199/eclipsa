import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/widgets.dart';
import '../features/ai_copilot/copilot.dart';
import '../features/community/community_page.dart';
import '../features/equipment/equipment_page.dart';
import '../features/equipment/equipment_catalog_page.dart';
import '../features/explore/catalog_page.dart';
import '../features/explore/explore_page.dart';
import '../features/explore/map_services.dart';
import '../features/explore/location_details.dart';
import '../features/weather/forecast_page.dart';
import '../features/flight_deck/flight_deck.dart';
import '../features/home/home_page.dart';
import '../features/missions/mission_planner.dart';
import '../features/missions/missions_page.dart';
import '../features/missions/session_page.dart';
import '../features/profile/profile_page.dart';
import '../features/profile/settings_page.dart';
import '../shared/models.dart';
import '../shared/providers.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => _MainShell(shell),
        branches: [
          StatefulShellBranch(
            routes: [GoRoute(path: '/', builder: (_, _) => const HomePage())],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/explore', builder: (_, _) => const ExplorePage()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/missions',
                builder: (_, _) => const MissionsPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/community',
                builder: (_, _) => const CommunityPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/profile', builder: (_, _) => const ProfilePage()),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/gear-catalog',
        builder: (_, _) => const EquipmentCatalogPage(),
      ),
      GoRoute(path: '/catalog', builder: (_, _) => const CatalogPage()),
      GoRoute(
        path: '/target/:id',
        builder: (_, state) => TargetDetails(state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/pick-location',
        builder: (_, _) => const LocationPickerPage(),
      ),
      GoRoute(
        path: '/location',
        builder: (_, state) {
          final point = coordinatesFromUri(state.uri);
          return point == null
              ? const ExploreNotFound(title: 'Coordinates unavailable')
              : LocationDetailsPage(point);
        },
      ),
      GoRoute(
        path: '/weather',
        builder: (_, state) {
          final point = coordinatesFromUri(state.uri);
          final date = DateTime.tryParse(
            state.uri.queryParameters['night'] ?? '',
          );
          return point == null
              ? const ExploreNotFound(title: 'Forecast location unavailable')
              : ForecastPage(forecastQuery(point, date));
        },
      ),
      GoRoute(
        path: '/darkness',
        builder: (_, state) {
          final point = coordinatesFromUri(state.uri);
          return point == null
              ? const ExploreNotFound(title: 'Coordinates unavailable')
              : DarknessPage(point);
        },
      ),
      GoRoute(path: '/planner', builder: (_, state) => _PlannerRoute(state)),
      GoRoute(
        path: '/planner/:id',
        builder: (_, state) => _PlannerRoute(state),
      ),
      GoRoute(
        path: '/mission/:id',
        builder: (_, state) =>
            MissionPreparationPage(state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/flight/:id',
        builder: (_, state) => FlightDeck(
          state.pathParameters['id']!,
          replan: state.uri.queryParameters['replan'] == '1',
        ),
      ),
      GoRoute(
        path: '/session/:id',
        builder: (_, state) => SessionPage(state.pathParameters['id']!),
      ),
      GoRoute(path: '/settings', builder: (_, _) => const SettingsPage()),
      GoRoute(path: '/edit-profile', builder: (_, _) => const ProfileEditor()),
      GoRoute(path: '/equipment', builder: (_, _) => const EquipmentPage()),
      GoRoute(
        path: '/history',
        builder: (_, _) =>
            const ProfileCollectionPage(ProfileCollection.history),
      ),
      GoRoute(
        path: '/trips',
        builder: (_, _) => const ProfileCollectionPage(ProfileCollection.trips),
      ),
      GoRoute(
        path: '/published',
        builder: (_, _) =>
            const ProfileCollectionPage(ProfileCollection.published),
      ),
      GoRoute(
        path: '/following',
        builder: (_, _) =>
            const ProfileCollectionPage(ProfileCollection.following),
      ),
      GoRoute(
        path: '/post/:id',
        builder: (_, state) => PostDetails(state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/observer/:id',
        builder: (_, state) => ObserverDetails(state.pathParameters['id']!),
      ),
    ],
    errorBuilder: (context, _) => Scaffold(
      appBar: AppBar(title: const Text('AstroGaze')),
      body: PageBody(
        children: [
          EmptyPanel(
            title: 'Page unavailable',
            description: 'Choose a destination from Home.',
            action: 'Go home',
            onAction: () => context.go('/'),
          ),
        ],
      ),
    ),
  );
  ref.onDispose(router.dispose);
  return router;
});

class _MainShell extends ConsumerWidget {
  const _MainShell(this.shell);
  final StatefulNavigationShell shell;
  static const destinations = [
    NavigationDestination(
      icon: Icon(Icons.home_outlined),
      selectedIcon: Icon(Icons.home),
      label: 'Home',
    ),
    NavigationDestination(
      icon: Icon(Icons.explore_outlined),
      selectedIcon: Icon(Icons.explore),
      label: 'Explore',
    ),
    NavigationDestination(
      icon: Icon(Icons.layers_outlined),
      selectedIcon: Icon(Icons.layers),
      label: 'Missions',
    ),
    NavigationDestination(
      icon: Icon(Icons.people_outline),
      selectedIcon: Icon(Icons.people),
      label: 'Community',
    ),
    NavigationDestination(
      icon: Icon(Icons.person_outline),
      selectedIcon: Icon(Icons.person),
      label: 'Profile',
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: shell,
      floatingActionButton: FloatingActionButton.small(
        heroTag: 'observation-copilot',
        tooltip: 'Open Observation Copilot',
        backgroundColor: Theme.of(context).colorScheme.surface,
        foregroundColor: Theme.of(context).colorScheme.onSurface,
        shape: CircleBorder(
          side: BorderSide(color: Theme.of(context).colorScheme.outline),
        ),
        onPressed: () {
          final section = destinations[shell.currentIndex].label;
          openCopilot(
            context,
            CopilotContext(
              section,
              coordinates: section == 'Explore' || section == 'Home'
                  ? ref.read(selectedPointProvider) ??
                        ref.read(initialCoordinatesProvider)
                  : null,
            ),
          );
        },
        child: const Icon(Icons.auto_awesome_outlined),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: Theme.of(context).colorScheme.outline),
          ),
        ),
        child: NavigationBar(
          selectedIndex: shell.currentIndex,
          destinations: destinations,
          onDestinationSelected: (index) => shell.goBranch(
            index,
            initialLocation: index == shell.currentIndex,
          ),
        ),
      ),
    );
  }
}

class _PlannerRoute extends ConsumerStatefulWidget {
  const _PlannerRoute(this.route);
  final GoRouterState route;
  @override
  ConsumerState<_PlannerRoute> createState() => _PlannerRouteState();
}

class _PlannerRouteState extends ConsumerState<_PlannerRoute> {
  ObservationMission? initial;
  int step = 0;

  @override
  void initState() {
    super.initState();
    final route = widget.route;
    final id = route.pathParameters['id'];
    final target = route.uri.queryParameters['target'];
    final validTarget =
        target != null && ref.read(targetProvider(target)) != null
        ? target
        : null;
    final origin = coordinatesFromUri(route.uri);
    final existing = id == null ? null : ref.read(missionProvider(id));
    if (id != null && existing == null) return;

    var mission = existing ?? newMission(origin, validTarget);
    if (mission.status != MissionStatus.draft) {
      if (route.uri.queryParameters['step'] != '4') return;
      final fork = newMission(mission.requirements.origin, null);
      mission = fork.copyWith(
        requirements: mission.requirements,
        targets: mission.targets,
        equipment: mission.equipment,
      );
    }
    final priority = Priority.values
        .where((item) => item.name == route.uri.queryParameters['priority'])
        .firstOrNull;
    if (validTarget != null) {
      final current = mission.targets
          .where((item) => item.targetId == validTarget)
          .firstOrNull;
      if (current == null || priority != null) {
        final entry = (current ?? TargetRequest(targetId: validTarget))
            .copyWith(priority: priority ?? Priority.medium);
        mission = mission.copyWith(
          targets: [
            for (final item in mission.targets)
              if (item.targetId == validTarget) entry else item,
            if (current == null) entry,
          ],
          selectedLocation: null,
          plan: null,
          trip: null,
        );
      }
    }
    final requestedStep = int.tryParse(route.uri.queryParameters['step'] ?? '');
    if (requestedStep == 4 &&
        mission.requirements.origin != null &&
        mission.requirements.name.trim().isNotEmpty &&
        mission.targets.isNotEmpty) {
      step = 4;
    } else if (requestedStep == 1) {
      step = 1;
    } else if (mission.plan != null) {
      step = 5;
    }
    initial = mission;
  }

  @override
  Widget build(BuildContext context) => initial == null
      ? const MissionUnavailable()
      : MissionPlanner(initial: initial!, initialStep: step);
}
