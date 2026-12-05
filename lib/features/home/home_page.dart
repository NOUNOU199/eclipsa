import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets.dart';
import '../../core/image_credits.dart';
import '../../shared/models.dart';
import '../../shared/providers.dart';
import '../explore/catalog_page.dart';
import '../explore/map_services.dart';
import 'home_insights.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workspace = ref.watch(workspaceProvider).requireValue;
    final point =
        ref.watch(selectedPointProvider) ??
        ref.watch<Coordinates>(initialCoordinatesProvider);
    final outlook = ref.watch(targetOutlookProvider(forecastQuery(point)));
    final previewTargets = outlook.asData?.value ?? [];
    final active = workspace.missions
        .where((mission) => mission.status == MissionStatus.active)
        .firstOrNull;
    final recent =
        workspace.missions
            .where((mission) => mission.status == MissionStatus.completed)
            .toList()
          ..sort((a, b) => b.session!.endedAt.compareTo(a.session!.endedAt));
    final catalog = ref.watch(catalogProvider);
    final targets = [
      for (final item in previewTargets)
        if (catalog.where((target) => target.id == item.targetId).firstOrNull
            case final CelestialTarget target)
          target,
    ];
    final heroImage = ref.watch(featuredImageProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image(
              image: AssetImage('assets/brand/astrogaze-mark.png'),
              width: 27,
              height: 27,
              excludeFromSemantics: true,
            ),
            SizedBox(width: 8),
            Flexible(
              child: Text(
                'AstroGaze',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -.7,
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            icon: const Icon(Icons.notifications_none),
            onPressed: () {
              showModalBottomSheet<void>(
                context: context,
                builder: (_) => const SafeArea(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(22, 0, 22, 22),
                    child: EmptyPanel(
                      title: 'Notifications',
                      description:
                          'You’re all caught up. Live mission alerts become available when a notification service is connected.',
                      icon: Icons.notifications_none,
                    ),
                  ),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Open profile',
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: () => context.go('/profile'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: PageBody(
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Welcome, ${workspace.profile.name}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
                const StatusLabel('Demo mode', icon: Icons.science_outlined),
              ],
            ),
          ),
          _HomeHero(image: heroImage, point: point),
          ImageCredit(heroImage),
          TonightOverview(point),
          SectionHeading(
            'Active mission',
            action: 'All missions',
            onAction: () => context.go('/missions'),
          ),
          if (active == null)
            const EmptyPanel(
              title: 'No mission in progress',
              description: 'Plan a session and start it from your mission log.',
              icon: Icons.explore_outlined,
            )
          else
            _ActiveMission(active),
          SectionHeading(
            'Discover tonight',
            action: 'View catalog',
            onAction: () => context.push('/catalog'),
          ),
          if (targets.isEmpty)
            const EmptyPanel(
              title: 'Visibility outlook unavailable',
              description:
                  'The offline catalog still has object data and equipment suggestions.',
            )
          else
            SizedBox(
              height: 224,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: targets.take(3).length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final target = targets[index];
                  return SizedBox(
                    width: 170,
                    child: Panel(
                      padding: EdgeInsets.zero,
                      onTap: () => context.push('/target/${target.id}'),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(height: 94, child: AstroImage(target.image)),
                          Padding(
                            padding: const EdgeInsets.all(10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  targetKindLabel(target.kind),
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                                Text(
                                  target.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                                Text(
                                  target.description,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  'Observability · ${previewTargets.where((item) => item.targetId == target.id).firstOrNull?.observability ?? '—'}/100',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          NearbySites(point),
          HomeActivity(recent),
        ],
      ),
    );
  }
}

class _HomeHero extends StatelessWidget {
  const _HomeHero({required this.image, required this.point});
  final String image;
  final Coordinates point;
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(20),
    child: Stack(
      children: [
        Positioned.fill(
          child: AstroImage(image, alignment: const Alignment(.45, 0)),
        ),
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomLeft,
                end: Alignment.topRight,
                colors: [
                  Color(0xff0b0a09),
                  Color(0xeb0b0a09),
                  Color(0x3b080808),
                  Color(0x1a080808),
                ],
                stops: [0, .27, .76, 1],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 67, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Look up.\nGo further.',
                style: Theme.of(context).textTheme.displaySmall,
              ),
              const SizedBox(height: 10),
              const Text(
                'Plan your next night under the stars.',
                style: TextStyle(color: Color(0xffdddddd), fontSize: 14),
              ),
              const SizedBox(height: 17),
              FilledButton.icon(
                onPressed: () =>
                    context.push(coordinateRoute('/planner', point)),
                icon: const Icon(Icons.add, size: 19),
                label: const Text('New Mission'),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _ActiveMission extends StatelessWidget {
  const _ActiveMission(this.mission);
  final ObservationMission mission;
  @override
  Widget build(BuildContext context) {
    final total = mission.plan?.current.targets.length ?? 0;
    final done = mission.results.length;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            mission.requirements.name,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Text(
            mission.selectedLocation?.evaluation.location.name ??
                mission
                    .selectedLocation
                    ?.evaluation
                    .location
                    .coordinates
                    .label ??
                'Location unavailable',
          ),
          Text(
            '${dateLabel(context, mission.requirements.start)} · ${windowLabel(context, mission.requirements.start, mission.requirements.end)}',
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: total == 0 ? 1 : (done / total).clamp(0, 1).toDouble(),
          ),
          Text('$done of $total schedule targets logged'),
          TextButton.icon(
            onPressed: () => context.push('/flight/${mission.id}'),
            icon: const Icon(Icons.play_arrow),
            label: const Text('Resume mission'),
          ),
        ],
      ),
    );
  }
}
