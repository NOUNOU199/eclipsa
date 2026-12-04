import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets.dart';
import '../../core/image_credits.dart';
import '../../shared/models.dart';
import '../../shared/providers.dart';
import '../ai_copilot/copilot.dart';
import 'explore_page.dart';
import 'map_services.dart';
import 'observation_map.dart';
import '../weather/forecast_page.dart';

String targetKindLabel(TargetKind kind) =>
    kind == TargetKind.cluster ? 'Star cluster' : namedEnum(kind);

class CatalogList extends ConsumerStatefulWidget {
  const CatalogList({super.key});
  @override
  ConsumerState<CatalogList> createState() => _CatalogListState();
}

class _CatalogListState extends ConsumerState<CatalogList> {
  TargetKind? category;
  String query = '';

  @override
  Widget build(BuildContext context) {
    final targets = ref
        .watch(catalogProvider)
        .where(
          (target) =>
              (category == null || target.kind == category) &&
              '${target.name} ${target.id} ${target.constellation}'
                  .toLowerCase()
                  .contains(query),
        )
        .toList();
    return PageBody(
      children: [
        TextField(
          onChanged: (value) =>
              setState(() => query = value.trim().toLowerCase()),
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            labelText: 'Search the catalog',
          ),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final filter in <TargetKind?>[null, ...TargetKind.values])
                Padding(
                  padding: const EdgeInsets.only(right: 7),
                  child: ChoiceChip(
                    label: Text(
                      filter == null ? 'All targets' : targetKindLabel(filter),
                    ),
                    selected: category == filter,
                    onSelected: (_) => setState(() => category = filter),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (targets.isEmpty)
          const EmptyPanel(
            title: 'No targets found',
            description: 'Try a different name, catalog ID or category.',
            icon: Icons.search_off,
          ),
        for (final target in targets)
          Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: Panel(
              padding: const EdgeInsets.all(9),
              onTap: () => context.push('/target/${target.id}'),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: SizedBox.square(
                      dimension: 58,
                      child: AstroImage(target.image),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          target.name,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text('${target.id} · ${targetKindLabel(target.kind)}'),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class TargetDetails extends ConsumerWidget {
  const TargetDetails(this.id, {super.key});
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final target = ref.watch(targetProvider(id));
    if (target == null) {
      return const ExploreNotFound(title: 'Target unavailable');
    }
    final point =
        ref.watch(selectedPointProvider) ??
        ref.watch<Coordinates>(initialCoordinatesProvider);
    final query = forecastQuery(point);
    final outlook = ref.watch(targetOutlookProvider(query));
    final sample = outlook.asData?.value
        .where((item) => item.targetId == id)
        .firstOrNull;
    final forecastSource = ref
        .watch(observationForecastProvider(query))
        .asData
        ?.value
        .source;
    return Scaffold(
      appBar: AppBar(
        title: Text(target.id),
        actions: [
          IconButton(
            tooltip: 'Ask Copilot about ${target.name}',
            icon: const Icon(Icons.auto_awesome_outlined),
            onPressed: () => openCopilot(
              context,
              CopilotContext(
                'Explore',
                targetId: target.id,
                coordinates: ref.read(selectedPointProvider),
              ),
            ),
          ),
        ],
      ),
      body: PageBody(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(17),
            child: AspectRatio(
              aspectRatio: 1.55,
              child: AstroImage(target.image),
            ),
          ),
          const SizedBox(height: 20),
          Text(target.name, style: Theme.of(context).textTheme.headlineLarge),
          Text('${targetKindLabel(target.kind)} · ${target.constellation}'),
          const SizedBox(height: 14),
          Text(target.description),
          ImageCredit(target.image),
          const SectionHeading('Object data'),
          Panel(
            child: Wrap(
              spacing: 27,
              runSpacing: 12,
              children: [
                Metric(
                  'Apparent magnitude',
                  target.magnitude?.toString() ?? 'Unavailable',
                ),
                Metric('Angular size', target.angularSize ?? 'Unavailable'),
              ],
            ),
          ),
          const SectionHeading('Visibility'),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(point.label),
                const SizedBox(height: 6),
                outlook.when(
                  loading: () => const LoadingPanel(
                    label: 'Checking this target’s outlook…',
                  ),
                  error: (error, _) => ErrorPanel(
                    error,
                    retry: () => ref.invalidate(targetOutlookProvider(query)),
                  ),
                  data: (_) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      StatusLabel(
                        sourceLabel(
                          sample == null
                              ? DataSource.unavailable
                              : forecastSource ?? DataSource.demo,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Metric(
                        'Observability',
                        sample?.observability == null
                            ? 'Unavailable'
                            : '${sample!.observability}/100',
                      ),
                      const SizedBox(height: 6),
                      Metric(
                        'Visibility window',
                        observingWindowLabel(context, sample?.window),
                      ),
                      if (sample != null && target.visibility != null) ...[
                        const SizedBox(height: 6),
                        Text(target.visibility!.label),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SectionHeading('Suggested equipment'),
          Text(
            target.suitableEquipment.isEmpty
                ? 'Unavailable'
                : target.suitableEquipment.join(' · '),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: () => addTargetToMission(context, id),
            icon: const Icon(Icons.add),
            label: const Text('Add to mission'),
          ),
        ],
      ),
    );
  }
}

Future<void> addTargetToMission(BuildContext context, String id) async {
  final ref = ProviderScope.containerOf(context, listen: false);
  final drafts =
      ref
          .read(workspaceProvider)
          .asData
          ?.value
          .missions
          .where((mission) => mission.status == MissionStatus.draft)
          .toList() ??
      [];
  final route = await showModalBottomSheet<String>(
    context: context,
    builder: (context) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          ListTile(
            leading: const Icon(Icons.add),
            title: const Text('Create a mission'),
            onTap: () => Navigator.pop(context, '/planner?target=$id&step=1'),
          ),
          for (final draft in drafts)
            ListTile(
              leading: const Icon(Icons.edit_note),
              title: Text(
                draft.requirements.name.isEmpty
                    ? 'Untitled mission'
                    : draft.requirements.name,
              ),
              onTap: () => Navigator.pop(
                context,
                '/planner/${draft.id}?target=$id&step=1',
              ),
            ),
        ],
      ),
    ),
  );
  if (context.mounted && route != null) context.push(route);
}

class DarknessPage extends ConsumerWidget {
  const DarknessPage(this.point, {super.key});
  final Coordinates point;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final evaluation = ref.watch(locationEvaluationProvider(point));
    return Scaffold(
      appBar: AppBar(title: const Text('Sky darkness')),
      body: PageBody(
        children: [
          Text(
            'Darkness estimator',
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          Text(point.label),
          const SizedBox(height: 20),
          evaluation.when(
            loading: () =>
                const LoadingPanel(label: 'Looking up sky conditions…'),
            error: (error, _) => ErrorPanel(
              error,
              retry: () => ref.invalidate(locationEvaluationProvider(point)),
            ),
            data: (value) {
              final darkness = value.darkness;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        StatusLabel(sourceLabel(darkness.source)),
                        const SizedBox(height: 10),
                        Text(
                          darkness.bortle == null
                              ? 'Bortle class unavailable'
                              : 'Bortle class ${darkness.bortle}',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        if (darkness.bortle != null) ...[
                          const SizedBox(height: 12),
                          Semantics(
                            label: 'Bortle class ${darkness.bortle} of 9',
                            child: SizedBox(
                              height: 64,
                              child: BarChart(
                                BarChartData(
                                  minY: 0,
                                  maxY: 1,
                                  gridData: const FlGridData(show: false),
                                  borderData: FlBorderData(show: false),
                                  barTouchData: BarTouchData(enabled: false),
                                  titlesData: const FlTitlesData(show: false),
                                  barGroups: [
                                    for (var i = 1; i <= 9; i++)
                                      BarChartGroupData(
                                        x: i,
                                        barRods: [
                                          BarChartRodData(
                                            toY: i == darkness.bortle ? 1 : .45,
                                            color: i == darkness.bortle
                                                ? Theme.of(
                                                    context,
                                                  ).colorScheme.secondary
                                                : Theme.of(
                                                    context,
                                                  ).colorScheme.outline,
                                            width: 15,
                                          ),
                                        ],
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('1 · Darkest'),
                              Text('9 · Brightest'),
                            ],
                          ),
                        ],
                        const SizedBox(height: 12),
                        Text(darkness.explanation),
                      ],
                    ),
                  ),
                  const SectionHeading('Location data'),
                  Panel(
                    child: Wrap(
                      spacing: 20,
                      runSpacing: 10,
                      children: [
                        Metric(
                          'Light pollution',
                          darkness.lightPollution ?? 'Unavailable',
                        ),
                        Metric(
                          'Sky brightness',
                          darkness.brightness == null
                              ? 'Unavailable'
                              : '${darkness.brightness} mag/arcsec²',
                        ),
                        Metric(
                          'Atmosphere',
                          value.atmosphere.summary ?? 'Unavailable',
                        ),
                        Metric('Light pollution overlay', 'Unavailable'),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => context.push(coordinateRoute('/planner', point)),
            icon: const Icon(Icons.add),
            label: const Text('Create mission here'),
          ),
        ],
      ),
    );
  }
}
