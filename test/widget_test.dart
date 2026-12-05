import 'package:astrogaze/app/app.dart';
import 'package:astrogaze/features/explore/map_services.dart';
import 'package:astrogaze/features/landing/landing_page.dart';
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
  testWidgets('first run creates a named local observer at large text size', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    tester.platformDispatcher.textScaleFactorTestValue = 1.8;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final storage = MemoryStorage();
    await launch(tester, storage, viewport: const Size(320, 640));
    expect(find.byType(LandingPage), findsOneWidget);
    expect(find.byTooltip('Pause scene'), findsNothing);
    expect(find.text('The night is yours to discover.'), findsOneWidget);
    expect(
      find.image(const AssetImage('assets/landing/observatory-still.webp')),
      findsOneWidget,
    );
    expect(
      find.image(const AssetImage('assets/landing/observatory.webp')),
      findsNothing,
    );
    await tapLabel(tester, 'Begin your journey');
    expect(find.text('Getting started'), findsOneWidget);
    await reveal(tester, find.text('Continue'));
    await tapLabel(tester, 'Continue');
    await reveal(tester, find.text('Create local profile'));
    await tapLabel(tester, 'Create local profile');
    expect(find.text('Enter a display name.'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), '  Amira  ');
    // Home is covered by its own compact layout tests.
    tester.platformDispatcher.textScaleFactorTestValue = 1;
    await tapLabel(tester, 'Create local profile');
    expect(storage.value?.profile.name, 'Amira');
    expect(storage.value?.signedIn, isTrue);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'scene pauses during navigation and backgrounding, existing login restores the profile',
    (tester) async {
      final saved = demoObserver.copyWith(name: 'A returning observer');
      final storage = MemoryStorage(
        ObserverWorkspace(profile: saved, signedIn: false),
      );
      await launch(tester, storage, viewport: const Size(844, 390));
      final movingImage = find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName.endsWith(
              '/observatory.webp',
            ),
        skipOffstage: false,
      );
      bool playing() =>
          TickerMode.valuesOf(tester.element(movingImage)).enabled;
      expect(playing(), isTrue);
      await tester.tap(find.byTooltip('Pause scene'));
      await tester.pump();
      expect(playing(), isFalse);
      await tester.tap(find.byTooltip('Play scene'));
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(playing(), isFalse);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(playing(), isTrue);
      await tapLabel(tester, 'Begin your journey');
      expect(playing(), isFalse);
      await tapLabel(tester, 'Continue');
      expect(find.text('Welcome back.'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(playing(), isTrue);
      await tapLabel(tester, 'Already an observer? Sign in');
      expect(find.byType(TextFormField), findsNWidgets(2));
      await reveal(tester, find.text('Continue in demo mode'));
      await tapLabel(tester, 'Continue in demo mode');
      expect(storage.value?.profile, saved);
      expect(storage.value?.signedIn, isTrue);
      expect(find.byType(NavigationBar), findsOneWidget);
    },
  );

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
      final storage = MemoryStorage(
        const ObserverWorkspace(profile: demoObserver, equipment: demoGear),
      );
      await launch(tester, storage);
      await tapLabel(tester, 'New Mission');
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Mission name'),
        'Orion run',
      );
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
      expect(find.text('Celestial targets'), findsOneWidget);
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
      await tester.tap(find.byTooltip('Turn red mode on'));
      await tester.pumpAndSettle();
      expect(find.text('Red night mode'), findsOneWidget);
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
    final storage = MemoryStorage(
      const ObserverWorkspace(profile: demoObserver, equipment: demoGear),
    );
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
  testWidgets(
    'V2 dashboard opens detailed weather and catalog specs are editable',
    (tester) async {
      final storage = MemoryStorage(
        const ObserverWorkspace(profile: demoObserver, equipment: demoGear),
      );
      await launch(tester, storage);
      await reveal(
        tester,
        find.text('Weather'),
        scroller: find.byType(Scrollable).first,
      );
      await tapLabel(tester, 'Weather');
      expect(find.text('Astronomical weather'), findsOneWidget);
      await tapLabel(tester, 'Hourly values');
      expect(find.textContaining('Clouds 26%'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Profile'),
        ),
      );
      await tester.pumpAndSettle();
      await tapLabel(tester, 'My equipment');
      await reveal(tester, find.text('Browse equipment catalog'));
      await tapLabel(tester, 'Browse equipment catalog');
      await tester.enterText(
        find.widgetWithText(TextField, 'Search manufacturer or model'),
        'Sony 20',
      );
      await tester.pumpAndSettle();
      await tapLabel(tester, 'FE 20 mm F1.8 G');
      await tapLabel(tester, 'Use this equipment');
      await tapLabel(tester, 'Specifications');
      final specs = find.widgetWithText(
        TextFormField,
        'One specification per line',
      );
      final field = tester.widget<TextFormField>(specs);
      expect(field.initialValue, contains('Focal length: 20 mm'));
      await tester.enterText(specs, 'Focal length: 20 mm\nNotes: My setup');
      await tapLabel(tester, 'Save gear');
      expect(
        storage.value!.equipment.first.specifications['Notes'],
        'My setup',
      );
      expect(storage.value!.equipment.first.catalogId, 'sony-sel20f18g');
    },
  );
}
