import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets.dart';
import '../../shared/models.dart';
import '../../core/night_vision.dart';
import '../../shared/providers.dart';

class CommunityPage extends ConsumerStatefulWidget {
  const CommunityPage({super.key});
  @override
  ConsumerState<CommunityPage> createState() => _CommunityPageState();
}

class _CommunityPageState extends ConsumerState<CommunityPage> {
  bool discovery = false;
  String query = '';

  @override
  Widget build(BuildContext context) {
    final observers = ref
        .watch(communityRepositoryProvider)
        .observers
        .where(
          (profile) => '${profile.name} ${profile.user.username}'
              .toLowerCase()
              .contains(query),
        )
        .toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Community'),
        actions: const [NightVisionToggle()],
      ),
      body: PageBody(
        children: [
          Text('Field notes', style: Theme.of(context).textTheme.headlineLarge),
          const SizedBox(height: 6),
          const Text('Observing sessions shared by the community.'),
          const SizedBox(height: 13),
          StatusLabel(
            ref.watch(hostedWorkspaceProvider) == null
                ? 'Demo feed'
                : 'Shared feed',
            icon: Icons.public,
          ),
          const SizedBox(height: 15),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(
                value: false,
                label: Text('Sessions'),
                icon: Icon(Icons.photo_library_outlined),
              ),
              ButtonSegment(
                value: true,
                label: Text('Observers'),
                icon: Icon(Icons.people_outline),
              ),
            ],
            selected: {discovery},
            onSelectionChanged: (values) =>
                setState(() => discovery = values.first),
          ),
          const SizedBox(height: 16),
          if (discovery) ...[
            TextFormField(
              initialValue: query,
              decoration: const InputDecoration(
                labelText: 'Search observers',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (text) =>
                  setState(() => query = text.toLowerCase().trim()),
            ),
            const SizedBox(height: 10),
            if (observers.isEmpty)
              const EmptyPanel(
                title: 'No matching observers',
                description: 'Try a display name or username.',
              ),
            for (final profile in observers)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: ObserverAvatar(profile),
                title: Text(profile.name),
                subtitle: Text('@${profile.user.username}'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/observer/${profile.user.id}'),
              ),
          ] else
            for (final item in ref.watch(feedProvider))
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: PostCard(item),
              ),
        ],
      ),
    );
  }
}

class ObserverAvatar extends StatelessWidget {
  const ObserverAvatar(this.profile, {super.key, this.size = 39});
  final ObserverProfile profile;
  final double size;
  @override
  Widget build(BuildContext context) => ClipOval(
    child: SizedBox.square(
      dimension: size,
      child: profile.image == null
          ? ColoredBox(
              color: Theme.of(context).colorScheme.outline,
              child: const Icon(Icons.person_outline),
            )
          : AstroImage(profile.image!),
    ),
  );
}

class PostCard extends StatelessWidget {
  const PostCard(this.post, {super.key});
  final CommunityPost post;
  @override
  Widget build(BuildContext context) => Panel(
    padding: EdgeInsets.zero,
    onTap: () => context.push('/post/${post.id}'),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (post.photos.isNotEmpty)
          AspectRatio(aspectRatio: 2, child: AstroImage(post.photos.first)),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ObserverAvatar(post.observer),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          post.observer.name,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          '${post.region} · ${dateLabel(context, post.date)}',
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.arrow_outward, size: 17),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                post.targets.isEmpty
                    ? 'Observation session'
                    : post.targets.join(' · '),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text(
                post.description,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class ObserverDetails extends ConsumerWidget {
  const ObserverDetails(this.id, {super.key});
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workspace = ref.watch(workspaceProvider).requireValue;
    final repository = ref.watch(communityRepositoryProvider);
    final profile = repository.observers
        .where((observer) => observer.user.id == id)
        .firstOrNull;
    if (profile == null) return const _CommunityUnavailable();
    final follows = workspace.follows.any((item) => item.observerId == id);
    final posts = ref
        .watch(feedProvider)
        .where((post) => post.observer.user.id == id);
    return Scaffold(
      appBar: AppBar(title: const Text('Observer profile')),
      body: PageBody(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: ObserverAvatar(profile, size: 74),
          ),
          const SizedBox(height: 12),
          Text(profile.name, style: Theme.of(context).textTheme.headlineLarge),
          Text('@${profile.user.username}'),
          const SizedBox(height: 10),
          Text(profile.bio),
          const SizedBox(height: 14),
          Panel(
            child: Wrap(
              spacing: 28,
              children: [
                Metric('Followers', '${profile.followers + (follows ? 1 : 0)}'),
                Metric('Following', '${profile.following}'),
              ],
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () async {
              try {
                await ref
                    .read(workspaceProvider.notifier)
                    .apply(repository.setFollowing(id, !follows));
              } catch (_) {
                if (context.mounted) {
                  showMessage(
                    context,
                    'Could not update following. Try again.',
                  );
                }
              }
            },
            icon: Icon(
              follows ? Icons.person_remove_outlined : Icons.person_add_alt,
            ),
            label: Text(follows ? 'Unfollow' : 'Follow'),
          ),
          const SectionHeading('Shared sessions'),
          if (posts.isEmpty) const Text('No sessions shared.'),
          for (final post in posts)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: PostCard(post),
            ),
        ],
      ),
    );
  }
}

class PostDetails extends ConsumerWidget {
  const PostDetails(this.id, {super.key});
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = ref
        .watch(feedProvider)
        .where((post) => post.id == id)
        .firstOrNull;
    if (item == null) return const _CommunityUnavailable();
    final isOwn =
        ref.watch(workspaceProvider).requireValue.profile.user.id ==
        item.observer.user.id;
    return Scaffold(
      appBar: AppBar(title: const Text('Shared session')),
      body: PageBody(
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: ObserverAvatar(item.observer),
            title: Text(item.observer.name),
            subtitle: Text('@${item.observer.user.username}'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => isOwn
                ? context.go('/profile')
                : context.push('/observer/${item.observer.user.id}'),
          ),
          const SizedBox(height: 10),
          Text(item.region, style: Theme.of(context).textTheme.headlineLarge),
          Text('${dateLabel(context, item.date)} · ${item.minutes} min'),
          if (item.publicCoordinates != null)
            Text('Published coordinates · ${item.publicCoordinates!.label}'),
          const SizedBox(height: 13),
          Text(item.description),
          const SectionHeading('Observed targets'),
          Text(
            item.targets.isEmpty
                ? 'No targets shared'
                : item.targets.join(' · '),
          ),
          const SectionHeading('Equipment'),
          Text(
            item.equipment.isEmpty
                ? 'No equipment shared'
                : item.equipment.join(' · '),
          ),
          if (item.photos.isNotEmpty) const SectionHeading('Photographs'),
          for (final photo in item.photos)
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(13),
                child: AspectRatio(aspectRatio: 1.6, child: AstroImage(photo)),
              ),
            ),
          if (isOwn) ...[
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: () async {
                final okay = await confirmAction(
                  context,
                  title: 'Remove this post?',
                  description:
                      'The shared post will be removed from the community feed.',
                  action: 'Remove post',
                );
                if (!okay || !context.mounted) return;
                try {
                  await ref
                      .read(workspaceProvider.notifier)
                      .apply(
                        ref
                            .read(communityRepositoryProvider)
                            .unpublish(item.id),
                      );
                  if (context.mounted) {
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go('/community');
                    }
                  }
                } catch (_) {
                  if (context.mounted) {
                    showMessage(
                      context,
                      'Could not remove the post. Try again.',
                    );
                  }
                }
              },
              icon: const Icon(Icons.visibility_off_outlined),
              label: const Text('Unpublish session'),
            ),
          ],
        ],
      ),
    );
  }
}

class _CommunityUnavailable extends StatelessWidget {
  const _CommunityUnavailable();
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Community')),
    body: PageBody(
      children: [
        EmptyPanel(
          title: 'This item is unavailable',
          description:
              'Return to the community feed to browse shared sessions.',
          action: 'Community',
          onAction: () => context.go('/community'),
        ),
      ],
    ),
  );
}
