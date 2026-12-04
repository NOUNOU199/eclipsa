import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets.dart';
import '../../shared/models.dart';
import '../../shared/providers.dart';
import '../explore/map_services.dart';
import '../explore/observation_map.dart';
import '../missions/missions_page.dart';

class TonightOverview extends ConsumerWidget {
  const TonightOverview(this.point, {super.key});
  final Coordinates point;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = forecastQuery(point);
    final forecast = ref.watch(observationForecastProvider(query));
    final location = ref
        .watch(locationEvaluationProvider(point))
        .asData
        ?.value
        .location;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeading('Tonight’s sky'),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.location_on_outlined),
          title: Text(location?.name ?? 'Selected coordinates'),
          subtitle: Text(point.label),
          trailing: const Icon(Icons.chevron_right),
          onTap: () async {
            final selected = await context.push<Coordinates>('/pick-location');
            if (selected != null && context.mounted) {
              ref.read(selectedPointProvider.notifier).select(selected);
            }
          },
        ),
        forecast.when(
          loading: () => const LoadingPanel(label: 'Loading tonight’s sky…'),
          error: (error, _) => ErrorPanel(
            error,
            retry: () => ref.invalidate(observationForecastProvider(query)),
          ),
          data: (sample) => Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.nights_stay_outlined, size: 21),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        sample.summary ?? 'Forecast unavailable',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    StatusLabel(sourceLabel(sample.source)),
                  ],
                ),
                const Divider(height: 23),
                Wrap(
                  spacing: 16,
                  runSpacing: 9,
                  children: [
                    Metric(
                      'Sky suitability',
                      sample.overall == null ? '—' : '${sample.overall}/100',
                    ),
                    Metric(
                      'Best hours',
                      _tonightHours(context, sample.recommended),
                    ),
                    Metric('Moon phase', sample.moonPhase ?? '—'),
                    Metric(
                      'Astronomical darkness',
                      _tonightHours(context, sample.darkness),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 9),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            OutlinedButton.icon(
              onPressed: () => context.push(coordinateRoute('/weather', point)),
              icon: const Icon(Icons.cloud_outlined, size: 17),
              label: const Text('Weather'),
            ),
            OutlinedButton.icon(
              onPressed: () =>
                  context.push(coordinateRoute('/darkness', point)),
              icon: const Icon(Icons.dark_mode_outlined, size: 17),
              label: const Text('Darkness'),
            ),
            OutlinedButton.icon(
              onPressed: () =>
                  context.push(coordinateRoute('/location', point)),
              icon: const Icon(Icons.map_outlined, size: 17),
              label: const Text('Site details'),
            ),
          ],
        ),
      ],
    );
  }
}

String _tonightHours(BuildContext context, ObservationWindow? window) =>
    window == null
    ? 'Unavailable'
    : '${timeLabel(context, window.start)}–${timeLabel(context, window.end)}';

class NearbySites extends ConsumerWidget {
  const NearbySites(this.point, {super.key});
  final Coordinates point;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locations = ref.watch(nearbyLocationsProvider(point));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(
          'Nearby observing sites',
          action: 'Map',
          onAction: () => context.go('/explore'),
        ),
        locations.when(
          loading: () => const LoadingPanel(label: 'Finding demo sites…'),
          error: (error, _) => ErrorPanel(
            error,
            retry: () => ref.invalidate(nearbyLocationsProvider(point)),
          ),
          data: (sites) => sites.isEmpty
              ? const EmptyPanel(
                  title: 'No site recommendations here',
                  description:
                      'Explore the map to select any location for your next mission.',
                  icon: Icons.map_outlined,
                )
              : Panel(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (final site in sites)
                        ListTile(
                          leading: const Icon(Icons.terrain_outlined),
                          title: Text(site.name ?? site.coordinates.label),
                          subtitle: Text(
                            '${site.terrain ?? 'Terrain unavailable'} · Demo site',
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => context.push(
                            coordinateRoute('/location', site.coordinates),
                          ),
                        ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }
}

class HomeActivity extends ConsumerWidget {
  const HomeActivity(this.completed, {super.key});
  final List<ObservationMission> completed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workspace = ref.watch(workspaceProvider).requireValue;
    final feed = ref.watch(feedProvider);
    final upcoming =
        workspace.missions
            .where((mission) => mission.status == MissionStatus.upcoming)
            .toList()
          ..sort(
            (a, b) => a.requirements.start.compareTo(b.requirements.start),
          );
    final latestTrip = completed
        .where((mission) => mission.trip != null)
        .firstOrNull;
    final latestSession = completed.firstOrNull;
    final totalMinutes =
        completed.fold<int>(
          0,
          (seconds, item) => seconds + (item.session?.elapsedSeconds ?? 0),
        ) ~/
        60;
    final targetCount = completed
        .expand((item) => item.results)
        .where((result) => result.outcome == TargetOutcome.observed)
        .length;
    final warnings = [
      for (final mission in workspace.missions.where(
        (item) =>
            item.status == MissionStatus.active ||
            item.status == MissionStatus.upcoming,
      ))
        if (mission.checklist.missingIds.isNotEmpty)
          (mission, '${mission.checklist.missingIds.length} marked missing')
        else if ((mission.equipment?.items.isNotEmpty ?? false) &&
            !mission.checklist.confirmed)
          (mission, 'Checklist still open'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(
          'Upcoming missions',
          action: 'Mission log',
          onAction: () => context.go('/missions'),
        ),
        if (upcoming.isEmpty)
          const Text('No missions scheduled.')
        else
          for (final mission in upcoming.take(2))
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.calendar_today_outlined),
              title: Text(missionName(mission)),
              subtitle: Text(
                '${dateLabel(context, mission.requirements.start)} · ${locationName(mission)}',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(missionRoute(mission)),
            ),
        if (warnings.isNotEmpty) ...[
          const SectionHeading('Equipment to check'),
          Panel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final (mission, reason) in warnings.take(3))
                  ListTile(
                    leading: const Icon(Icons.warning_amber_outlined),
                    title: Text(missionName(mission)),
                    subtitle: Text(reason),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/mission/${mission.id}'),
                  ),
              ],
            ),
          ),
        ],
        SectionHeading(
          'Your observations',
          action: 'History',
          onAction: () => context.push('/history'),
        ),
        Panel(
          child: Wrap(
            spacing: 19,
            runSpacing: 11,
            children: [
              Metric('Sessions', '${completed.length}'),
              Metric('Targets logged', '$targetCount'),
              Metric('Minutes observing', '$totalMinutes'),
            ],
          ),
        ),
        if (latestSession != null)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.history),
            title: Text(missionName(latestSession)),
            subtitle: Text(
              'Latest session · ${dateLabel(context, latestSession.session!.endedAt)}',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/session/${latestSession.id}'),
          ),
        if (latestTrip != null)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.route_outlined),
            title: Text(locationName(latestTrip)),
            subtitle: const Text('Latest observing trip'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/trips'),
          ),
        SectionHeading(
          'From the community',
          action: 'Open feed',
          onAction: () => context.go('/community'),
        ),
        for (final post in feed.take(2))
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox.square(
                dimension: 43,
                child: AstroImage(post.photos.firstOrNull ?? ''),
              ),
            ),
            title: Text(post.observer.name),
            subtitle: Text('${post.region} · ${dateLabel(context, post.date)}'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/post/${post.id}'),
          ),
      ],
    );
  }
}
