import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/photo_library.dart';
import '../../app/theme.dart';
import '../../core/widgets.dart';
import '../../shared/models.dart';
import '../../shared/providers.dart';
import '../community/community_page.dart';
import '../../core/night_vision.dart';
import '../missions/missions_page.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workspace = ref.watch(workspaceProvider).requireValue;
    final profile = workspace.profile;
    final completed = workspace.missions.where(
      (mission) => mission.status == MissionStatus.completed,
    );
    final observed = completed
        .expand((mission) => mission.results)
        .where((result) => result.outcome == TargetOutcome.observed)
        .length;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          const NightVisionToggle(),
          IconButton(
            tooltip: 'Settings',
            onPressed: () => context.push('/settings'),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: PageBody(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: ObserverAvatar(profile, size: 71),
          ),
          const SizedBox(height: 12),
          Text(profile.name, style: Theme.of(context).textTheme.headlineLarge),
          Text('@${profile.user.username}'),
          if (profile.bio.isNotEmpty) ...[
            const SizedBox(height: 9),
            Text(profile.bio),
          ],
          const SizedBox(height: 16),
          Panel(
            child: Wrap(
              spacing: 20,
              runSpacing: 12,
              children: [
                Metric('Followers', '${profile.followers}'),
                Metric('Following', '${workspace.follows.length}'),
                Metric('Sessions', '${completed.length}'),
                Metric('Targets logged', '$observed'),
              ],
            ),
          ),
          const SectionHeading('Observer space'),
          Panel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                const _ProfileLink(
                  'My equipment',
                  Icons.inventory_2_outlined,
                  '/equipment',
                ),
                const _ProfileLink(
                  'Observation history',
                  Icons.history,
                  '/history',
                ),
                const _ProfileLink(
                  'Trip history',
                  Icons.route_outlined,
                  '/trips',
                ),
                const _ProfileLink(
                  'Published sessions',
                  Icons.public,
                  '/published',
                ),
                _ProfileLink('Following', Icons.people_outline, '/following'),
                const _ProfileLink(
                  'Settings',
                  Icons.settings_outlined,
                  '/settings',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileLink extends StatelessWidget {
  const _ProfileLink(this.label, this.icon, this.path);
  final String label;
  final IconData icon;
  final String path;
  @override
  Widget build(BuildContext context) => ListTile(
    leading: Icon(icon),
    title: Text(label),
    trailing: const Icon(Icons.chevron_right),
    onTap: () => context.push(path),
  );
}

enum ProfileCollection { history, trips, published, following }

class ProfileCollectionPage extends ConsumerWidget {
  const ProfileCollectionPage(this.collection, {super.key});
  final ProfileCollection collection;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workspace = ref.watch(workspaceProvider).requireValue;
    final missions =
        workspace.missions
            .where(
              (mission) =>
                  mission.status == MissionStatus.completed &&
                  mission.session != null,
            )
            .toList()
          ..sort((a, b) => b.session!.endedAt.compareTo(a.session!.endedAt));
    final trips = missions.where((mission) => mission.trip != null);
    final following = ref
        .watch(communityRepositoryProvider)
        .observers
        .where(
          (observer) => workspace.follows.any(
            (follow) => follow.observerId == observer.user.id,
          ),
        );
    final title = switch (collection) {
      ProfileCollection.history => 'Observation history',
      ProfileCollection.trips => 'Trip history',
      ProfileCollection.published => 'Published sessions',
      ProfileCollection.following => 'Following',
    };
    final entries = switch (collection) {
      ProfileCollection.history => [
        for (final mission in missions)
          ListTile(
            title: Text(missionName(mission)),
            subtitle: Text(
              '${locationName(mission)} · ${dateLabel(context, mission.session!.endedAt)}',
            ),
            leading: const Icon(Icons.history),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/session/${mission.id}'),
          ),
      ],
      ProfileCollection.trips => [
        for (final mission in trips) ...[
          SectionHeading(missionName(mission)),
          Text(dateLabel(context, mission.session!.endedAt)),
          TripPanel(mission.trip!),
        ],
      ],
      ProfileCollection.published => [
        for (final post in workspace.posts)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: PostCard(post),
          ),
      ],
      ProfileCollection.following => [
        for (final profile in following)
          ListTile(
            leading: ObserverAvatar(profile),
            title: Text(profile.name),
            subtitle: Text('@${profile.user.username}'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/observer/${profile.user.id}'),
          ),
      ],
    };
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: PageBody(
        children: [
          if (entries.isEmpty)
            EmptyPanel(
              title: 'Nothing here yet',
              description: switch (collection) {
                ProfileCollection.history =>
                  'Completed missions will appear in your history.',
                ProfileCollection.trips =>
                  'Completed trips with an alternative destination will appear here.',
                ProfileCollection.published =>
                  'Publish a completed mission to share your first session.',
                ProfileCollection.following =>
                  'Find observers to follow in the Community tab.',
              },
            )
          else
            ...entries,
        ],
      ),
    );
  }
}

class ProfileEditor extends ConsumerStatefulWidget {
  const ProfileEditor({super.key});
  @override
  ConsumerState<ProfileEditor> createState() => _ProfileEditorState();
}

class _ProfileEditorState extends ConsumerState<ProfileEditor> {
  final form = GlobalKey<FormState>();
  late ObserverProfile profile;
  bool discoverable = false;
  bool busy = false;
  @override
  void initState() {
    super.initState();
    profile = ref.read(workspaceProvider).requireValue.profile;
    discoverable = ref.read(hostedWorkspaceProvider)?.discoverable ?? false;
  }

  Future<void> _setPhoto() async {
    setState(() => busy = true);
    try {
      final image = await ref.read(photoLibraryProvider).pick();
      if (image != null && mounted) {
        setState(() => profile = profile.copyWith(image: image));
      }
    } catch (_) {
      if (mounted) showMessage(context, 'Could not open the photo library.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _save() async {
    if (!form.currentState!.validate()) return;
    setState(() => busy = true);
    try {
      await ref
          .read(workspaceProvider.notifier)
          .apply(
            ref
                    .read(hostedWorkspaceProvider)
                    ?.updateProfile(profile, discoverable: discoverable) ??
                ref.read(profileRepositoryProvider).saveProfileDetails(profile),
          );
      if (mounted) {
        if (context.canPop()) {
          context.pop();
        } else {
          context.go('/profile');
        }
      }
    } catch (error) {
      if (mounted) {
        showMessage(context, error.toString());
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Personal information')),
    body: Form(
      key: form,
      child: PageBody(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: ObserverAvatar(profile, size: 70),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: busy ? null : _setPhoto,
              child: const Text('Change profile photo'),
            ),
          ),
          TextFormField(
            initialValue: profile.name,
            decoration: const InputDecoration(labelText: 'Display name'),
            validator: (value) =>
                (value ?? '').trim().isEmpty ? 'Enter a display name.' : null,
            onChanged: (value) =>
                profile = profile.copyWith(name: value.trim()),
          ),
          const SizedBox(height: 12),
          TextFormField(
            initialValue: profile.user.username,
            decoration: const InputDecoration(labelText: 'Username'),
            validator: (value) =>
                RegExp(r'^[a-zA-Z0-9_]{3,28}$').hasMatch((value ?? '').trim())
                ? null
                : 'Use 3–28 letters, numbers or underscores.',
            onChanged: (value) => profile = profile.copyWith(
              user: profile.user.copyWith(username: value.trim()),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            initialValue: profile.bio,
            decoration: multilineDecoration(context, labelText: 'Biography'),
            minLines: 2,
            maxLines: 4,
            onChanged: (value) => profile = profile.copyWith(bio: value.trim()),
          ),
          const SizedBox(height: 14),
          if (ref.watch(hostedWorkspaceProvider) != null)
            SwitchListTile(
              title: const Text('Allow other observers to find me'),
              subtitle: const Text(
                'Required to publish session cards. Turning it off removes shared cards.',
              ),
              value: discoverable,
              onChanged: busy
                  ? null
                  : (value) => setState(() => discoverable = value),
            ),
          FilledButton(
            onPressed: busy ? null : _save,
            child: const Text('Save profile'),
          ),
        ],
      ),
    ),
  );
}
