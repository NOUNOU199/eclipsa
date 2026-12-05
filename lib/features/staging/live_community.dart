import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets.dart';
import '../../shared/providers.dart';
import '../../shared/repositories.dart';
import 'api_models.dart';
import 'live_api.dart';
import 'live_widgets.dart';

final activityProvider = FutureProvider.autoDispose
    .family<ActivityDto, ({String observerId, String activityId})>((ref, key) {
      final token = CancelToken();
      ref.onDispose(token.cancel);
      return ref
          .watch(liveApiProvider)
          .activity(key.observerId, key.activityId);
    }, retry: serviceRetry);

final observerSearchProvider = FutureProvider.autoDispose
    .family<List<ObserverDto>, ({String observerId, String query})>((ref, key) {
      final token = CancelToken();
      ref.onDispose(token.cancel);
      return ref
          .watch(liveApiProvider)
          .observers(
            query: key.query.isEmpty ? null : key.query,
            observerId: key.observerId,
          );
    }, retry: serviceRetry);

final observerDetailProvider = FutureProvider.autoDispose
    .family<
      ({ObserverDto observer, bool following}),
      ({String observerId, String handle})
    >((ref, key) {
      final token = CancelToken();
      ref.onDispose(token.cancel);
      return ref.watch(liveApiProvider).observer(key.observerId, key.handle);
    }, retry: serviceRetry);

final observerActivitiesProvider = FutureProvider.autoDispose
    .family<List<ActivityDto>, ({String observerId, String handle})>((
      ref,
      key,
    ) {
      final token = CancelToken();
      ref.onDispose(token.cancel);
      return ref
          .watch(liveApiProvider)
          .observerActivities(key.observerId, key.handle);
    }, retry: serviceRetry);

class LiveCommunityPage extends ConsumerStatefulWidget {
  const LiveCommunityPage({super.key, required this.observerId});
  final String observerId;

  @override
  ConsumerState<LiveCommunityPage> createState() => _LiveCommunityPageState();
}

class _LiveCommunityPageState extends ConsumerState<LiveCommunityPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _tabs.dispose();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      TabBar(
        controller: _tabs,
        tabs: const [
          Tab(text: 'Feed'),
          Tab(text: 'Discover'),
        ],
      ),
      Expanded(
        child: TabBarView(
          controller: _tabs,
          children: [
            _FeedTab(observerId: widget.observerId),
            _DiscoverTab(
              observerId: widget.observerId,
              search: _search,
              query: _query,
              onQuery: (value) => setState(() => _query = value),
            ),
          ],
        ),
      ),
    ],
  );
}

class _FeedTab extends ConsumerStatefulWidget {
  const _FeedTab({required this.observerId});
  final String observerId;

  @override
  ConsumerState<_FeedTab> createState() => _FeedTabState();
}

class _FeedTabState extends ConsumerState<_FeedTab> {
  final List<ActivityDto> _items = [];
  String? _cursor;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool more = false}) async {
    setState(() {
      if (more) {
        _loadingMore = true;
      } else {
        _loading = true;
        _error = null;
      }
    });
    try {
      final page = await ref
          .read(liveApiProvider)
          .feed(observerId: widget.observerId, cursor: more ? _cursor : null);
      if (!mounted) return;
      setState(() {
        if (!more) _items.clear();
        _items.addAll(page.items);
        _cursor = page.nextCursor;
      });
    } on FeatureException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadingMore = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const LivePage(
        children: [LoadingPanel(label: 'Loading followed activity…')],
      );
    }
    return LivePage(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Feed',
                style: Theme.of(context).textTheme.headlineLarge,
              ),
            ),
            IconButton(
              tooltip: 'Refresh feed',
              onPressed: () => _load(),
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        if (_error case final error?) ...[
          Text(
            error,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
          TextButton(onPressed: () => _load(), child: const Text('Retry')),
        ],
        if (_items.isEmpty)
          const EmptyPanel(
            title: 'Your feed is quiet',
            description:
                'Follow observers from Discover to see their published sessions.',
          )
        else
          for (final activity in _items)
            _ActivityPanel(activity: activity, observerId: widget.observerId),
        if (_cursor != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: OutlinedButton(
              onPressed: _loadingMore ? null : () => _load(more: true),
              child: Text(_loadingMore ? 'Loading…' : 'Load more'),
            ),
          ),
      ],
    );
  }
}

class _DiscoverTab extends ConsumerWidget {
  const _DiscoverTab({
    required this.observerId,
    required this.search,
    required this.query,
    required this.onQuery,
  });

  final String observerId;
  final TextEditingController search;
  final String query;
  final ValueChanged<String> onQuery;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final observers = ref.watch(
      observerSearchProvider((observerId: observerId, query: query)),
    );
    return LivePage(
      children: [
        TextField(
          controller: search,
          textInputAction: TextInputAction.search,
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            labelText: 'Search discoverable observers',
          ),
          onSubmitted: (value) => onQuery(value.trim()),
        ),
        const SizedBox(height: 12),
        LiveAsync(
          value: observers,
          retry: () => ref.invalidate(
            observerSearchProvider((observerId: observerId, query: query)),
          ),
          loadingLabel: 'Searching observers…',
          builder: (items) => items.isEmpty
              ? const EmptyPanel(
                  title: 'No observers found',
                  description:
                      'Profiles are private by default until they enable discovery.',
                )
              : Column(
                  children: [
                    for (final observer in items)
                      Panel(
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: CircleAvatar(
                            child: Text(
                              observer.displayName.isEmpty
                                  ? '?'
                                  : observer.displayName[0].toUpperCase(),
                            ),
                          ),
                          title: Text(observer.displayName),
                          subtitle: Text('@${observer.handle}'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => LiveObserverPage(
                                observerId: observerId,
                                handle: observer.handle,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _ActivityPanel extends StatelessWidget {
  const _ActivityPanel({required this.activity, required this.observerId});
  final ActivityDto activity;
  final String observerId;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Panel(
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => LiveActivityPage(
              observerId: observerId,
              activityId: activity.id,
            ),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              activity.card.title,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text('${activity.author.displayName} · @${activity.author.handle}'),
            Text(
              '${liveDate(activity.card.observingDate, time: false)} · '
              '${(activity.card.activeSeconds / 60).floor()} min',
            ),
            if (activity.card.caption != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(activity.card.caption!),
              ),
            if (activity.card.observedTargets.isNotEmpty)
              Text(
                activity.card.observedTargets
                    .map((item) => item.name)
                    .join(' · '),
              ),
          ],
        ),
      ),
    ),
  );
}

class LiveActivityPage extends ConsumerWidget {
  const LiveActivityPage({
    super.key,
    required this.observerId,
    required this.activityId,
  });

  final String observerId;
  final String activityId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = (observerId: observerId, activityId: activityId);
    final activity = ref.watch(activityProvider(key));
    return Scaffold(
      appBar: AppBar(title: const Text('Activity')),
      body: SafeArea(
        child: LiveAsync(
          value: activity,
          retry: () => ref.invalidate(activityProvider(key)),
          loadingLabel: 'Opening the shared session…',
          builder: (activity) => LivePage(
            children: [
              Text(
                activity.card.title,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              Text(
                '${activity.author.displayName} · @${activity.author.handle}',
              ),
              Text('Published ${liveDate(activity.publishedAt)}'),
              const SizedBox(height: 12),
              LiveMetricGrid(
                metrics: [
                  (
                    'Observed',
                    liveDate(activity.card.observingDate, time: false),
                  ),
                  (
                    'Active minutes',
                    (activity.card.activeSeconds / 60).floor().toString(),
                  ),
                  ('Region', activity.card.broadRegion ?? '—'),
                  ('Gear', activity.card.gear ?? '—'),
                ],
              ),
              if (activity.card.caption != null) ...[
                const SizedBox(height: 12),
                Panel(child: Text(activity.card.caption!)),
              ],
              const SectionHeading('Observed targets'),
              for (final target in activity.card.observedTargets)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(target.name),
                  subtitle: Text(target.sourceId),
                ),
              const SizedBox(height: 8),
              Text(
                'Private notes, exact locations, routes, and skipped targets are never part of a shared card.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class LiveObserverPage extends ConsumerWidget {
  const LiveObserverPage({
    super.key,
    required this.observerId,
    required this.handle,
  });

  final String observerId;
  final String handle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = (observerId: observerId, handle: handle);
    final detail = ref.watch(observerDetailProvider(key));
    final activities = ref.watch(observerActivitiesProvider(key));
    return Scaffold(
      appBar: AppBar(title: Text('@$handle')),
      body: SafeArea(
        child: LiveAsync(
          value: detail,
          retry: () => ref.invalidate(observerDetailProvider(key)),
          loadingLabel: 'Opening the observer profile…',
          builder: (detail) => LivePage(
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    child: Text(
                      detail.observer.displayName.isEmpty
                          ? '?'
                          : detail.observer.displayName[0].toUpperCase(),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          detail.observer.displayName,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        Text('@${detail.observer.handle}'),
                      ],
                    ),
                  ),
                  FilledButton(
                    onPressed: () async {
                      try {
                        await ref
                            .read(liveApiProvider)
                            .follow(observerId, handle, !detail.following);
                        ref.invalidate(observerDetailProvider(key));
                      } on FeatureException catch (error) {
                        if (context.mounted) {
                          showMessage(context, error.message);
                        }
                      }
                    },
                    child: Text(detail.following ? 'Following' : 'Follow'),
                  ),
                ],
              ),
              if (detail.observer.bio != null) ...[
                const SizedBox(height: 12),
                Text(detail.observer.bio!),
              ],
              const SectionHeading('Published sessions'),
              LiveAsync(
                value: activities,
                retry: () => ref.invalidate(observerActivitiesProvider(key)),
                loadingLabel: 'Loading activity…',
                builder: (items) => items.isEmpty
                    ? const Text('No published activity.')
                    : Column(
                        children: [
                          for (final activity in items)
                            _ActivityPanel(
                              activity: activity,
                              observerId: observerId,
                            ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
