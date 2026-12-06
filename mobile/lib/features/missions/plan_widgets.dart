import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets.dart';
import '../../shared/models.dart';
import '../../shared/providers.dart';

class CandidateCard extends ConsumerWidget {
  const CandidateCard(
    this.candidate, {
    super.key,
    required this.selected,
    required this.onSelect,
  });
  final CandidateLocation candidate;
  final bool selected;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final evaluation = candidate.evaluation;
    final site = evaluation.location;
    final schedule = candidate.schedule;
    final imperial = ref
        .watch(workspaceProvider)
        .requireValue
        .settings
        .imperial;
    final distance = candidate.distanceKm;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      site.name ?? 'Selected coordinates',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(site.coordinates.label),
                  ],
                ),
              ),
              if (candidate.score != null)
                StatusLabel('${candidate.score}/100 · demo'),
            ],
          ),
          const Divider(height: 22),
          Wrap(
            spacing: 19,
            runSpacing: 10,
            children: [
              Metric(
                'Distance from origin',
                distance == null
                    ? 'Unavailable'
                    : '${(imperial ? distance / 1.609344 : distance).toStringAsFixed(1)} ${imperial ? 'mi' : 'km'}',
              ),
              Metric(
                'Atmosphere',
                evaluation.atmosphere.summary ?? 'Unavailable',
              ),
              Metric(
                'Darkness',
                evaluation.darkness.bortle == null
                    ? 'Unavailable'
                    : 'Bortle ${evaluation.darkness.bortle} · ${sourceLabel(evaluation.darkness.source)}',
              ),
              Metric(
                'Target fulfillment',
                '${schedule.targets.length} / ${schedule.requestedCount}',
              ),
            ],
          ),
          const SizedBox(height: 8),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: const Text('Location and preliminary schedule'),
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  [
                    site.terrain ?? 'Terrain unavailable',
                    if (site.elevationMeters != null)
                      '${site.elevationMeters} m elevation',
                    if (evaluation.darkness.lightPollution != null)
                      evaluation.darkness.lightPollution!,
                    ...candidate.advantages.map((advantage) => '+ $advantage'),
                    ...candidate.drawbacks.map((drawback) => '• $drawback'),
                  ].join('\n'),
                ),
              ),
              const SizedBox(height: 8),
              ScheduleList(schedule.targets),
            ],
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: schedule.targets.isEmpty ? null : onSelect,
            icon: Icon(
              selected
                  ? Icons.check_circle_outline
                  : Icons.add_location_alt_outlined,
            ),
            label: Text(selected ? 'Selected' : 'Select location'),
          ),
        ],
      ),
    );
  }
}

class ScheduleList extends ConsumerWidget {
  const ScheduleList(this.targets, {super.key});
  final List<ScheduledTarget> targets;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (targets.isEmpty) {
      return const Align(
        alignment: Alignment.centerLeft,
        child: Text('This schedule has no available slots.'),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, slot) in targets.indexed)
          ExpansionTile(
            key: ValueKey('${slot.targetId}-${slot.start}'),
            tilePadding: EdgeInsets.zero,
            leading: CircleAvatar(
              radius: 13,
              backgroundColor: Theme.of(context).colorScheme.outline,
              child: Text(
                '${index + 1}',
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ),
            title: Text(
              ref.watch(targetProvider(slot.targetId))?.name ?? slot.targetId,
            ),
            subtitle: Text(
              '${windowLabel(context, slot.start, slot.end)} · ${namedEnum(slot.priority)} priority',
            ),
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.only(left: 10, bottom: 14),
                  child: Text(
                    [
                      'Duration · ${slot.end.difference(slot.start).inMinutes} min',
                      'Visibility · ${slot.visibility.label}${slot.visibility.start != null && slot.visibility.end != null ? ' · ${windowLabel(context, slot.visibility.start!, slot.visibility.end!)}' : ''}',
                      'Equipment · ${slot.equipment.isEmpty ? 'No equipment specified' : slot.equipment.join(', ')}',
                      slot.advice,
                    ].join('\n'),
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class PlanVersions extends StatelessWidget {
  const PlanVersions(this.plan, {super.key});
  final ObservationPlan plan;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          StatusLabel('Version ${plan.current.number}'),
          StatusLabel(sourceLabel(plan.source)),
        ],
      ),
      ScheduleList(plan.current.targets),
      if (plan.versions.length > 1)
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: const Text('Previous schedule versions'),
          children: [
            for (final version in plan.versions.reversed.skip(1))
              ExpansionTile(
                title: Text(
                  version.number == 1
                      ? 'Original schedule'
                      : 'Version ${version.number}',
                ),
                subtitle: Text(version.reason),
                children: [ScheduleList(version.targets)],
              ),
          ],
        ),
    ],
  );
}
