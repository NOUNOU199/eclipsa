import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../core/api_client.dart';
import '../shared/models.dart';
import '../shared/repositories.dart';
import 'accounts.dart';
import 'connection.dart';
import 'contracts.dart';

part 'hosted_planning.dart';
part 'hosted_trips.dart';

class HostedWorkspace
    implements
        WorkspaceSource,
        AuthRepository,
        MissionRepository,
        EquipmentRepository,
        ProfileRepository,
        CommunityRepository,
        AstronomyRepository,
        LocationRepository {
  HostedWorkspace(this.api, this.auth, this.preferences);

  final ApiClient api;
  final sb.GoTrueClient auth;
  final SharedPreferencesAsync preferences;
  final _catalogue = <String, CelestialTarget>{};
  final _plans = <String, Json>{};
  final _editingVersions = <String, int>{};
  final _deletableDrafts = <String>{};
  final _trips = <String, Json>{};
  final _tripTargets = <String, List<Json>>{};
  final _managedGear = <String, Json>{};
  final _runs = <String, _SelectedRun>{};
  final _observerRows = <String, ObserverProfile>{};
  final _publicationSessions = <String, String>{};
  List<CommunityPost> _feed = [];
  SkyDarkness _darkness = const SkyDarkness(
    source: DataSource.unavailable,
    explanation: 'Open Explore to check darkness for a location.',
  );
  String? _owner;
  bool discoverable = false;

  String get _ownerId =>
      auth.currentUser?.id ??
      (throw const FeatureException('Sign in to continue.'));

  void _clear() {
    _catalogue.clear();
    discoverable = false;
    _plans.clear();
    _editingVersions.clear();
    _deletableDrafts.clear();
    _trips.clear();
    _tripTargets.clear();
    _managedGear.clear();
    _runs.clear();
    _observerRows.clear();
    _publicationSessions.clear();
    _feed = [];
    _darkness = const SkyDarkness(
      source: DataSource.unavailable,
      explanation: 'Open Explore to check darkness for a location.',
    );
  }

  Future<Json> get(String path, {Map<String, dynamic>? query}) =>
      api.request(path, object, query: query);
  Future<Json> write(String method, String path, [Object? body]) =>
      api.request(path, object, method: method, body: body);
  Future<List<Json>> listRows(String path, {Map<String, dynamic>? query}) =>
      api.request(path, rows, query: query);

  Future<List<Json>> _pages(String path) async {
    const size = 50;
    final all = <Json>[];
    for (var offset = 0; ; offset += size) {
      final page = await listRows(
        path,
        query: {'limit': size, 'offset': offset},
      );
      all.addAll(page);
      if (page.length < size) return all;
    }
  }

  Future<List<T>> _batch<T>(
    Iterable<String> ids,
    Future<T> Function(String) read,
  ) async {
    final result = <T>[];
    final pending = ids.toList();
    for (var i = 0; i < pending.length; i += 6) {
      result.addAll(await Future.wait(pending.skip(i).take(6).map(read)));
    }
    return result;
  }

  String _key(String slot, [String? owner]) =>
      'astrogaze.hosted.${owner ?? _ownerId}.$slot';

  Future<Json> _local(String slot, [String? owner]) async {
    try {
      return object(
        jsonDecode(await preferences.getString(_key(slot, owner)) ?? '{}'),
      );
    } on FormatException {
      return {};
    }
  }

  Future<void> _store(String slot, Json value) =>
      preferences.setString(_key(slot), jsonEncode(value));

  @override
  Future<void> signIn({String? email, String? password}) async {
    if (email == null || password == null) {
      throw const FeatureException('Enter your email and password.');
    }
    try {
      await auth.signInWithPassword(email: email.trim(), password: password);
    } on sb.AuthException catch (error) {
      throw authFailure(error);
    }
  }

  /// Creates an account. Returns false when the email must be confirmed first.
  Future<bool> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final response = await auth.signUp(
        email: email.trim(),
        password: password,
        data: {'display_name': name.trim()},
        emailRedirectTo: '$webApp/auth/callback',
      );
      return response.session != null;
    } on sb.AuthException catch (error) {
      throw authFailure(error);
    }
  }

  @override
  Future<void> signOut() async {
    await auth.signOut(scope: sb.SignOutScope.local);
    _owner = null;
    _clear();
    // Device preferences are account scoped. Pending actions can only replay
    // after the same observer signs in again.
  }

  @override
  Future<ObserverWorkspace> read() async {
    final user = auth.currentUser;
    if (_owner != user?.id) {
      _clear();
      _owner = user?.id;
    }
    if (user == null) {
      return const ObserverWorkspace(
        profile: ObserverProfile(
          user: User(id: '', username: ''),
          name: '',
        ),
        signedIn: false,
      );
    }
    final data = await Future.wait([
      get('/me/profile'),
      _pages('/me/plans'),
      _pages('/me/trips'),
      listRows('/me/equipment'),
      get('/feed'),
      listRows('/observers', query: {'limit': 50}),
      if (_catalogue.isEmpty)
        listRows('/targets', query: {'limit': 100})
      else
        Future.value(<Json>[]),
      _local('settings', user.id),
      _local('avatar', user.id),
      // Without it, drafts stay editable but show no delete action.
      get('/me/observing-record').catchError((Object _) => <String, dynamic>{}),
    ]);
    final profileData = object(data[0]);
    discoverable = profileData['discoverable'] == true;
    final profile = ObserverProfile(
      user: User(id: user.id, username: profileData['handle'] as String? ?? ''),
      name:
          profileData['displayName'] as String? ??
          user.userMetadata?['display_name'] as String? ??
          user.email?.split('@').first ??
          'Observer',
      bio: profileData['bio'] as String? ?? '',
      image:
          object(data[8])['path'] as String? ??
          profileData['avatarUrl'] as String?,
    );
    final planIds = rows(data[1]).map((row) => row['id'] as String).toSet();
    final tripRows = rows(data[2]);
    final tripIds = tripRows.map((row) => row['id'] as String);
    final details = await Future.wait([
      _batch(planIds, (id) => get('/plans/$id')),
      _batch(tripIds, (id) => get('/trips/$id/summary')),
    ]);
    if (auth.currentUser?.id != user.id) {
      throw const FeatureException(
        'Your account changed. Open the workspace again.',
      );
    }
    for (final row in rows(data[6])) {
      final target = catalogueTarget(row);
      _catalogue[target.id] = target;
    }
    final profiles = rows(data[3]);
    _managedGear
      ..clear()
      ..addEntries(profiles.map((row) => MapEntry(row['id'] as String, row)));
    final kit = profiles.map(_equipmentProfile).toList();
    _deletableDrafts
      ..clear()
      ..addAll(
        rows(object(data[9])['plans'])
            .where((row) => row['canDeleteDraft'] == true)
            .map((row) => row['id'] as String),
      );
    final planRows = details[0];
    for (final row in planRows) {
      _plans[row['id'] as String] = row;
    }
    final usedTargets = planRows
        .expand((row) => rows(row['targets']))
        .map((row) => row['targetId'] as String)
        .toSet()
        .difference(_catalogue.keys.toSet());
    final extras = await _batch(usedTargets, (id) => get('/targets/$id'));
    if (auth.currentUser?.id != user.id) {
      throw const FeatureException(
        'Your account changed. Open the workspace again.',
      );
    }
    for (final row in extras) {
      final target = catalogueTarget(row);
      _catalogue[target.id] = target;
    }
    final settings = ObserverSettings.fromJson(object(data[7]));
    final summaryRows = details[1];
    final latestByPlan = <String, Json>{};
    final others = <Json>[];
    for (final summary in summaryRows) {
      final trip = object(summary['trip']);
      final id = trip['planId'] as String;
      final previous = latestByPlan[id];
      if (previous == null) {
        latestByPlan[id] = summary;
      } else if (trip['finishedAt'] == null &&
          object(previous['trip'])['finishedAt'] != null) {
        others.add(previous);
        latestByPlan[id] = summary;
      } else {
        others.add(summary);
      }
    }
    final missions = await Future.wait([
      for (final row in planRows) _missionFrom(row, latestByPlan[row['id']]),
      for (final summary in others)
        _missionFrom(
          _plans[object(summary['trip'])['planId']]!,
          summary,
          viewId: object(summary['trip'])['id'] as String,
        ),
    ]);
    final following = <FollowRelationship>[];
    final publicationRows = <CommunityPost>[];
    final closed = missions.where((mission) => mission.session != null);
    final published = await _batch(closed.map((m) => m.id), (id) async {
      final session = object(_trips[id]?['session']);
      final publication = await get(
        '/me/sessions/${session['id']}/publication',
      );
      if (publication.isEmpty) return null;
      _publicationSessions[id] = session['id'] as String;
      return postFrom(publication, missionId: id, owner: profile);
    });
    publicationRows.addAll(published.whereType<CommunityPost>());
    final observers = rows(data[5]);
    final feed = rows(object(data[4])['items']).map(postFrom).toList();
    final handles = {
      ...observers.map((row) => row['handle'] as String),
      ...feed.map((post) => post.observer.user.id),
    };
    final followed = await _batch(handles, (handle) async {
      try {
        return await get('/observers/${Uri.encodeComponent(handle)}');
      } on FeatureException catch (error) {
        if (error.statusCode == 404) return <String, dynamic>{};
        rethrow;
      }
    });
    if (auth.currentUser?.id != user.id) {
      throw const FeatureException(
        'Your account changed. Open the workspace again.',
      );
    }
    _observerRows.clear();
    for (final row in followed.where((r) => r.isNotEmpty)) {
      final observer = publicObserver(row);
      _observerRows[observer.user.id] = observer;
      if (row['following'] == true) {
        following.add(
          FollowRelationship(
            observerId: observer.user.id,
            followedAt: DateTime.now(),
          ),
        );
      }
    }
    _feed = feed
        .where((post) => post.observer.user.username != profile.user.username)
        .toList();
    return ObserverWorkspace(
      profile: profile.copyWith(following: following.length),
      settings: settings,
      equipment: [for (final p in kit) ...p.items],
      profiles: kit,
      missions: missions,
      posts: publicationRows,
      follows: following,
    );
  }

  @override
  List<CelestialTarget> get catalog => _catalogue.values.toList();
  @override
  AtmosphericConditions get tonight => const AtmosphericConditions(
    source: DataSource.unavailable,
    summary: 'Open a trip to check the current site forecast.',
  );
  @override
  SkyDarkness get tonightDarkness => _darkness;

  Future<List<CelestialTarget>> searchTargets(String query) async {
    final owner = _ownerId;
    final result = (await listRows(
      '/targets',
      query: {'q': query, 'limit': 30},
    )).map(catalogueTarget).toList();
    if (auth.currentUser?.id == owner) {
      _catalogue.addEntries(
        result.map((target) => MapEntry(target.id, target)),
      );
    }
    return result;
  }

  @override
  Future<List<ObservationLocation>> search(String query) async {
    final matches = RegExp(
      r'^\s*(-?[\d.]+)\s*[, ]\s*(-?[\d.]+)\s*$',
    ).firstMatch(query);
    final lat = double.tryParse(matches?.group(1) ?? '');
    final lon = double.tryParse(matches?.group(2) ?? '');
    final origin =
        lat != null && lon != null && lat.abs() <= 90 && lon.abs() <= 180
        ? Coordinates(lat, lon)
        : const Coordinates(36.7538, 3.0588);
    final sites = await listRows(
      '/sites',
      query: {...coordinates(origin), 'radiusKm': 120, 'limit': 40},
    );
    final items = <ObservationLocation>[
      if (matches != null &&
          lat != null &&
          lon != null &&
          lat.abs() <= 90 &&
          lon.abs() <= 180)
        ObservationLocation(coordinates: origin, name: 'Entered coordinates'),
      for (final site in sites)
        if (point(site) case final position?)
          if (matches != null ||
              (site['name'] as String).toLowerCase().contains(
                query.toLowerCase().trim(),
              ))
            ObservationLocation(
              coordinates: position,
              name: site['name'] as String,
            ),
    ];
    return items;
  }

  @override
  Future<LocationEvaluation> evaluate(Coordinates position) async {
    final value = await get('/darkness', query: coordinates(position));
    return LocationEvaluation(
      location: ObservationLocation(coordinates: position),
      atmosphere: const AtmosphericConditions(source: DataSource.unavailable),
      darkness: darknessFrom(value),
    );
  }

  @override
  Future<List<ObservationMission>> list() async => (await read()).missions;

  /// Capture the plan version when the editor opens so a refresh cannot
  /// silently turn an old draft into a current-version edit.
  void beginEdit(String id) {
    final plan = _plans[id];
    if (plan != null) _editingVersions[id] = plan['inputVersion'] as int;
  }

  @override
  Future<void> save(ObservationMission mission) => _saveMission(mission);

  @override
  bool canDeleteDraft(ObservationMission mission) =>
      mission.status == MissionStatus.draft &&
      _deletableDrafts.contains(mission.id) &&
      _plans[mission.id]?['inputVersion'] is int;

  @override
  Future<void> deleteDraft(ObservationMission mission) async {
    final version = _plans[mission.id]?['inputVersion'];
    if (version is! int) {
      throw const FeatureException(
        'This draft is no longer available.',
        statusCode: 404,
      );
    }
    await api.request<void>(
      '/plans/${Uri.encodeComponent(mission.id)}',
      (_) {},
      method: 'DELETE',
      query: {'expectedVersion': version},
    );
    _plans.remove(mission.id);
    _editingVersions.remove(mission.id);
    _deletableDrafts.remove(mission.id);
  }

  EquipmentProfile _equipmentProfile(Json row) {
    final id = row['id'] as String;
    final label = row['name'] as String? ?? 'Field kit';
    final gear = object(row['configuration']);
    final kind = switch (gear['instrumentType']) {
      'telescope' => EquipmentKind.telescope,
      'camera' => EquipmentKind.camera,
      _ => EquipmentKind.accessory,
    };
    return EquipmentProfile(
      id: id,
      name: label,
      items: [Equipment(id: id, name: label, kind: kind)],
    );
  }

  @override
  Future<void> saveEquipment(Equipment equipment) => saveProfile(
    EquipmentProfile(
      id: equipment.id,
      name: equipment.name,
      items: [equipment],
    ),
  );

  @override
  Future<void> saveProfile(EquipmentProfile profile) async {
    final old = _managedGear[profile.id];
    final body = {
      'name': profile.name,
      'configuration': old == null
          ? _gear(profile)
          : object(old['configuration']),
      if (old != null) 'expectedVersion': old['version'],
    };
    await write(
      old == null ? 'POST' : 'PUT',
      old == null ? '/me/equipment' : '/me/equipment/${profile.id}',
      body,
    );
  }

  @override
  Future<void> deleteEquipment(String id) => deleteProfile(id);

  @override
  Future<void> deleteProfile(String id) async {
    throw const FeatureException(
      'The shared API does not support deleting equipment profiles.',
    );
  }

  @override
  Future<void> saveProfileDetails(ObserverProfile profile) =>
      updateProfile(profile);

  Future<void> updateProfile(
    ObserverProfile profile, {
    bool? discoverable,
  }) async {
    final username = profile.user.username.trim().toLowerCase();
    await write('PATCH', '/me/profile', {
      'displayName': profile.name.trim().isEmpty ? null : profile.name.trim(),
      'handle': username.isEmpty ? null : username,
      'bio': profile.bio,
      'discoverable': ?discoverable,
      if (profile.image?.startsWith('https://') ?? false)
        'avatarUrl': profile.image,
    });
    if (profile.image != null && !(profile.image!.startsWith('https://'))) {
      await _store('avatar', {'path': profile.image});
    }
  }

  @override
  Future<void> saveSettings(ObserverSettings settings) =>
      _store('settings', settings.toJson());

  @override
  List<CommunityPost> get demoFeed => _feed;
  @override
  List<ObserverProfile> get observers => _observerRows.values.toList();

  @override
  Future<void> setFollowing(String id, bool follow) async {
    await write(
      follow ? 'PUT' : 'DELETE',
      '/me/following/${Uri.encodeComponent(id)}',
    );
  }

  String _sessionPath(String missionId) {
    final session = object(_trips[missionId]?['session'])['id'];
    if (session is! String) {
      throw const FeatureException('This session is unavailable.');
    }
    return '/me/sessions/$session';
  }

  Future<Json> sharePreview(String id, Json options) =>
      write('POST', '${_sessionPath(id)}/share-preview', options);

  Future<void> confirmPublication(String id, String previewId) async {
    await write('PUT', '${_sessionPath(id)}/publication', {
      'previewId': previewId,
      'confirmed': true,
    });
  }

  @override
  Future<void> publish(CommunityPost post) async {
    throw const FeatureException(
      'Review the server preview before publishing.',
    );
  }

  @override
  Future<void> unpublish(String id) async {
    final session = _publicationSessions[id];
    if (session == null) {
      throw const FeatureException('This published session is unavailable.');
    }
    await write('DELETE', '/me/sessions/$session/publication');
  }
}
