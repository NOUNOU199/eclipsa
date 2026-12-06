import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'demo_catalog.dart';
import 'models.dart';
import 'repositories.dart';

class PreferencesWorkspaceStorage implements WorkspaceStorage {
  PreferencesWorkspaceStorage(this.preferences);
  final SharedPreferencesAsync preferences;
  static const _key = 'astrogaze.workspace.v1';

  @override
  Future<ObserverWorkspace?> load() async {
    final value = await preferences.getString(_key);
    return value == null
        ? null
        : ObserverWorkspace.fromJson(jsonDecode(value) as Map<String, dynamic>);
  }

  @override
  Future<void> save(ObserverWorkspace workspace) =>
      preferences.setString(_key, jsonEncode(workspace.toJson()));
}

class LocalWorkspaceRepository
    implements
        WorkspaceSource,
        AuthRepository,
        MissionRepository,
        EquipmentRepository,
        CommunityRepository,
        ProfileRepository {
  LocalWorkspaceRepository(this.storage);
  final WorkspaceStorage storage;
  ObserverWorkspace? _workspace;
  Future<void> _pending = Future<void>.value();

  @override
  Future<ObserverWorkspace> read() async => _workspace ??=
      await storage.load() ??
      ObserverWorkspace(
        profile: demoObserver,
        equipment: demoGear,
        profiles: const [
          EquipmentProfile(
            id: 'demo-kit',
            name: 'Grab-and-go refractor',
            items: demoGear,
          ),
        ],
      );

  Future<void> _update(ObserverWorkspace Function(ObserverWorkspace) update) {
    final operation = _pending.then((_) async {
      final next = update(await read());
      await storage.save(next);
      _workspace = next;
    });
    _pending = operation.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return operation;
  }

  @override
  Future<void> signIn({String? email, String? password}) =>
      _update((store) => store.copyWith(signedIn: true));

  @override
  Future<void> signOut() => _update((store) => store.copyWith(signedIn: false));

  @override
  Future<List<ObservationMission>> list() async => (await read()).missions;

  @override
  Future<void> save(ObservationMission mission) => _update(
    (store) => store.copyWith(
      missions: [
        mission,
        ...store.missions.where((item) => item.id != mission.id),
      ],
    ),
  );

  @override
  bool canDeleteDraft(ObservationMission mission) =>
      mission.status == MissionStatus.draft &&
      mission.selectedLocation == null &&
      mission.plan == null &&
      mission.trip == null;

  @override
  Future<void> deleteDraft(ObservationMission mission) => _update((store) {
    final current = store.missions.where((item) => item.id == mission.id);
    if (current.isEmpty) {
      throw const FeatureException(
        'This draft is no longer available.',
        statusCode: 404,
      );
    }
    if (!canDeleteDraft(current.first)) {
      throw const FeatureException(
        'Only drafts without comparisons or trips can be deleted.',
        statusCode: 409,
      );
    }
    return store.copyWith(
      missions: store.missions.where((item) => item.id != mission.id).toList(),
    );
  });

  @override
  Future<void> saveEquipment(Equipment equipment) => _update(
    (store) => store.copyWith(
      equipment: [
        equipment,
        ...store.equipment.where((item) => item.id != equipment.id),
      ],
      profiles: [
        for (final profile in store.profiles)
          profile.copyWith(
            items: [
              for (final item in profile.items)
                item.id == equipment.id ? equipment : item,
            ],
          ),
      ],
    ),
  );

  @override
  Future<void> deleteEquipment(String id) => _update(
    (store) => store.copyWith(
      equipment: store.equipment.where((item) => item.id != id).toList(),
      profiles: [
        for (final profile in store.profiles)
          profile.copyWith(
            items: profile.items.where((item) => item.id != id).toList(),
          ),
      ],
    ),
  );

  @override
  Future<void> saveProfile(EquipmentProfile profile) => _update(
    (store) => store.copyWith(
      profiles: [
        profile,
        ...store.profiles.where((item) => item.id != profile.id),
      ],
    ),
  );

  @override
  Future<void> deleteProfile(String id) => _update(
    (store) => store.copyWith(
      profiles: store.profiles.where((item) => item.id != id).toList(),
    ),
  );

  @override
  List<CommunityPost> get demoFeed => [
    CommunityPost(
      id: 'demo-1',
      observer: demoObservers.first,
      date: DateTime(2025, 10, 25),
      region: 'Atlas foothills',
      targets: const ['Andromeda Galaxy', 'Pleiades'],
      equipment: const ['80 mm refractor', 'Tracking mount'],
      minutes: 105,
      description:
          'A quiet evening in the foothills. Andromeda was already high enough for a wide-field image when we set up.',
      photos: const ['andromeda.jpg'],
    ),
    CommunityPost(
      id: 'demo-2',
      observer: demoObservers.last,
      date: DateTime(2025, 10, 18),
      region: 'Northern Algeria',
      targets: const ['Moon', 'Jupiter'],
      equipment: const ['Dobsonian reflector'],
      minutes: 55,
      description:
          'I spent most of the session sketching the lunar terminator, then moved on to Jupiter’s cloud belts.',
      photos: const ['jupiter.jpg'],
    ),
  ];

  @override
  List<ObserverProfile> get observers => demoObservers;

  @override
  Future<void> publish(CommunityPost post) => _update(
    (store) => store.copyWith(
      posts: [post, ...store.posts.where((item) => item.id != post.id)],
    ),
  );

  @override
  Future<void> unpublish(String id) => _update(
    (store) => store.copyWith(
      posts: store.posts.where((item) => item.id != id).toList(),
    ),
  );

  @override
  Future<void> setFollowing(String id, bool follow) => _update(
    (store) => store.copyWith(
      follows: [
        ...store.follows.where((item) => item.observerId != id),
        if (follow)
          FollowRelationship(observerId: id, followedAt: DateTime.now()),
      ],
    ),
  );

  @override
  Future<void> saveProfileDetails(ObserverProfile profile) =>
      _update((store) => store.copyWith(profile: profile));

  @override
  Future<void> saveSettings(ObserverSettings settings) =>
      _update((store) => store.copyWith(settings: settings));
}
