import 'package:astrogaze/app/app.dart';
import 'package:astrogaze/core/night_vision.dart';
import 'package:astrogaze/features/explore/map_services.dart';
import 'package:astrogaze/shared/demo_catalog.dart';
import 'package:astrogaze/shared/models.dart';
import 'package:astrogaze/shared/providers.dart';
import 'package:astrogaze/shared/repositories.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class MemoryStorage implements WorkspaceStorage {
  MemoryStorage([this.value]);
  ObserverWorkspace? value;
  @override
  Future<ObserverWorkspace?> load() async => value;
  @override
  Future<void> save(ObserverWorkspace workspace) async => value = workspace;
}

Future<ProviderContainer> launch(
  WidgetTester tester,
  MemoryStorage storage, {
  Size viewport = const Size(390, 844),
}) async {
  tester.view.physicalSize = viewport;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final container = ProviderContainer(
    overrides: [workspaceStorageProvider.overrideWithValue(storage)],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const AstroGazeApp(),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

Future<void> tapLabel(WidgetTester tester, String label) async {
  // Lazy lists only build what is on screen; scroll until the label exists.
  if (find.text(label).evaluate().isEmpty) {
    final scrollables = find.byType(Scrollable);
    if (scrollables.evaluate().isNotEmpty) {
      await tester.scrollUntilVisible(
        find.text(label),
        200,
        scrollable: scrollables.last,
      );
      await tester.pumpAndSettle();
    }
  }
  final item = find.text(label).last;
  if (item.evaluate().isNotEmpty && item.hitTestable().evaluate().isEmpty) {
    await tester.ensureVisible(item);
    await tester.pumpAndSettle();
  }
  await tester.tap(item);
  await tester.pumpAndSettle();
}

Future<void> reveal(
  WidgetTester tester,
  Finder target, {
  Finder? scroller,
}) async {
  final scrollView = scroller ?? find.byType(Scrollable).last;
  await tester.scrollUntilVisible(target, 210, scrollable: scrollView);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('five destinations and Copilot fit a compact phone', (
    tester,
  ) async {
    await launch(
      tester,
      MemoryStorage(
        const ObserverWorkspace(
          profile: demoObserver,
          settings: ObserverSettings(scenario: DemoScenario.offline),
        ),
      ),
      viewport: const Size(320, 640),
    );
    for (final section in [
      'Explore',
      'Missions',
      'Community',
      'Profile',
      'Home',
    ]) {
      final destination = find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(section),
      );
      await tester.tap(destination);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Open Observation Copilot'));
      await tester.pumpAndSettle();
      expect(find.text('Observation Copilot'), findsOneWidget);
      expect(find.textContaining('Demo assistant · $section'), findsOneWidget);
      await tester.tap(find.byTooltip('Close Copilot'));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('arbitrary map tap is carried to the planner without rounding', (
    tester,
  ) async {
    final container = await launch(
      tester,
      MemoryStorage(
        const ObserverWorkspace(
          profile: demoObserver,
          settings: ObserverSettings(scenario: DemoScenario.offline),
        ),
      ),
    );
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Explore'),
      ),
    );
    await tester.pumpAndSettle();
    final map = tester.getRect(find.byType(FlutterMap));
    await tester.tapAt(
      Offset(map.left + map.width * .28, map.top + map.height * .62),
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    final selected = container.read(selectedPointProvider);
    expect(selected, isNotNull);
    expect(selected, isNot(homeOrigin));
    expect(find.text(selected!.label).hitTestable(), findsOneWidget);
    expect(find.text('Offline'), findsOneWidget);
    await tapLabel(tester, 'Create mission here');
    expect(find.text('Mission planner'), findsOneWidget);
    await tapLabel(tester, 'Save draft');
    expect(
      container
          .read(workspaceProvider)
          .requireValue
          .missions
          .single
          .requirements
          .origin,
      selected,
    );
  });

  testWidgets(
    'create, execute and publish a mission without private coordinates',
    (tester) async {
      final storage = MemoryStorage();
      await launch(tester, storage);
      await tapLabel(tester, 'New Mission');
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Mission name'),
        'Orion run',
      );
      // Rebuild so the step's callbacks capture the new name.
      await tester.pumpAndSettle();
      await tapLabel(tester, 'Enter coordinates');
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Latitude'),
        '36.123456789',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Longitude'),
        '3.876543219',
      );
      await tapLabel(tester, 'Use coordinates');
      await tapLabel(tester, 'Continue');
      await tapLabel(tester, 'Andromeda Galaxy');
      await tapLabel(tester, 'Orion Nebula');
      await tapLabel(tester, 'Continue');
      await tapLabel(tester, 'Continue');
      await tapLabel(tester, 'Evaluate locations');
      await reveal(tester, find.text('Select location'));
      await tapLabel(tester, 'Select location');
      await tapLabel(tester, 'Continue');
      await tapLabel(tester, 'Confirm mission');
      var mission = storage.value!.missions.single;
      expect(mission.status, MissionStatus.upcoming);
      expect(mission.targets, hasLength(2));
      expect(
        mission.requirements.origin,
        const Coordinates(36.123456789, 3.876543219),
      );
      expect(mission.plan!.current.targets, hasLength(2));

      await reveal(tester, find.text('Start mission'));
      await tapLabel(tester, 'Start mission');
      expect(find.text('Flight Deck'), findsOneWidget);
      await tester.tap(find.byTooltip('Turn night vision on'));
      await tester.pumpAndSettle();
      expect(find.text('Night vision'), findsOneWidget);
      await reveal(tester, find.text('Mark observed'));
      await tapLabel(tester, 'Mark observed');
      expect(
        storage.value!.missions.single.results.single.outcome,
        TargetOutcome.observed,
      );

      await reveal(tester, find.text('Request replanning'));
      await tapLabel(tester, 'Request replanning');
      await reveal(tester, find.text('Keep current schedule'));
      await tapLabel(tester, 'Keep current schedule');
      expect(storage.value!.missions.single.plan!.versions, hasLength(1));
      await tapLabel(tester, 'Request replanning');
      await reveal(tester, find.text('Accept new schedule'));
      await tapLabel(tester, 'Accept new schedule');
      expect(storage.value!.missions.single.plan!.versions, hasLength(2));
      expect(
        storage.value!.missions.single.plan!.versions.first.targets,
        hasLength(2),
      );

      await reveal(tester, find.text('Finish mission'));
      await tapLabel(tester, 'Finish mission');
      await tapLabel(tester, 'Finish mission');
      expect(find.text('Session summary'), findsOneWidget);
      mission = storage.value!.missions.single;
      expect(mission.status, MissionStatus.completed);
      expect(mission.session!.results.map((result) => result.outcome), [
        TargetOutcome.observed,
        TargetOutcome.skipped,
      ]);
      await reveal(tester, find.text('Publish to community'));
      await tapLabel(tester, 'Publish to community');
      expect(find.text('Publish exact coordinates'), findsNothing);
      await tester.enterText(
        find.widgetWithText(TextField, 'General region'),
        'Northern Algeria',
      );
      await tapLabel(tester, 'Publish');
      expect(storage.value!.posts.single.publicCoordinates, isNull);
      expect(storage.value!.posts.single.region, 'Northern Algeria');
      await tapLabel(tester, 'View published session');
      expect(find.text('Shared session'), findsOneWidget);
    },
  );
  testWidgets('Copilot confirms actions and following persists across tabs', (
    tester,
  ) async {
    final storage = MemoryStorage();
    await launch(tester, storage);
    await tester.tap(find.byTooltip('Open Observation Copilot'));
    await tester.pumpAndSettle();
    await tapLabel(tester, 'Help me plan an observation');
    await tapLabel(tester, 'Open mission planner');
    expect(find.text('Confirm action'), findsOneWidget);
    expect(find.text('Observation requirements'), findsNothing);
    await tapLabel(tester, 'Confirm action');
    expect(find.text('Observation requirements'), findsOneWidget);
    await tester.tap(find.byTooltip('Close planner'));
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Community'),
      ),
    );
    await tester.pumpAndSettle();
    await tapLabel(tester, 'Observers');
    await tapLabel(tester, 'Leila Benali');
    await tapLabel(tester, 'Follow');
    expect(storage.value!.follows.single.observerId, 'leila');
    await tapLabel(tester, 'Unfollow');
    expect(storage.value!.follows, isEmpty);
  });

  testWidgets('night vision follows the observer across every tab', (
    tester,
  ) async {
    final container = await launch(tester, MemoryStorage());
    expect(container.read(nightVisionProvider), isFalse);
    await tester.tap(find.byTooltip('Turn night vision on'));
    await tester.pumpAndSettle();
    expect(container.read(nightVisionProvider), isTrue);
    for (final section in ['Explore', 'Missions', 'Community', 'Profile']) {
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text(section),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byTooltip('Turn night vision off'), findsOneWidget);
    }
    await tester.tap(find.byTooltip('Turn night vision off'));
    await tester.pumpAndSettle();
    expect(container.read(nightVisionProvider), isFalse);
  });

  testWidgets('a draft is deleted after confirmation, like on the web', (
    tester,
  ) async {
    final storage = MemoryStorage();
    await launch(tester, storage);
    await tapLabel(tester, 'New Mission');
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Mission name'),
      'Lyra sketch',
    );
    await tester.pumpAndSettle();
    await tapLabel(tester, 'Save draft');
    expect(storage.value!.missions.single.status, MissionStatus.draft);
    // Saving a draft closes the planner and lands on the mission log.
    if (find.text('Continue draft').evaluate().isEmpty) {
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Missions'),
        ),
      );
      await tester.pumpAndSettle();
    }
    expect(find.text('Continue draft'), findsOneWidget);

    await tapLabel(tester, 'Delete draft');
    expect(find.text('Delete draft?'), findsOneWidget);
    await tapLabel(tester, 'Keep draft');
    expect(storage.value!.missions, hasLength(1));

    await tapLabel(tester, 'Delete draft');
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Delete draft'),
      ),
    );
    await tester.pumpAndSettle();
    expect(storage.value!.missions, isEmpty);
    expect(find.text('Deleted Lyra sketch.'), findsOneWidget);
  });
}
