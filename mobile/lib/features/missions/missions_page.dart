import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets.dart';
import '../../integration/hosted_workspace.dart';
import '../../shared/models.dart';
import '../../shared/providers.dart';
import '../ai_copilot/copilot.dart';
import '../flight_deck/flight_controller.dart';
import 'plan_widgets.dart';

String missionName(ObservationMission mission) =>
    mission.requirements.name.isEmpty
    ? 'Untitled mission'
    : mission.requirements.name;

String locationName(ObservationMission mission) =>
    mission.selectedLocation?.evaluation.location.name ??
    mission.selectedLocation?.evaluation.location.coordinates.label ??
    mission.requirements.origin?.label ??
    'Location to be selected';

String missionRoute(ObservationMission mission) => switch (mission.status) {
  MissionStatus.draft => '/planner/${mission.id}',
  MissionStatus.upcoming => '/mission/${mission.id}',
  MissionStatus.active => '/flight/${mission.id}',
  MissionStatus.completed =>
    mission.session == null
        ? '/mission/${mission.id}'
        : '/session/${mission.id}',
};

class MissionsPage extends ConsumerStatefulWidget {
  const MissionsPage({super.key});
  @override
  ConsumerState<MissionsPage> createState() => _MissionsPageState();
}

class _MissionsPageState extends ConsumerState<MissionsPage> {
  MissionStatus? filter;

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(workspaceProvider).requireValue.missions;
    final groups = filter == null
        ? const [
            MissionStatus.active,
            MissionStatus.upcoming,
            MissionStatus.draft,
            MissionStatus.completed,
          ]
        : [filter!];
    return Scaffold(
      appBar: AppBar(title: const Text('Missions')),
      body: PageBody(
        children: [
          Text('Mission log', style: Theme.of(context).textTheme.headlineLarge),
          const SizedBox(height: 7),
          const Text('Plan, prepare and log your observations.'),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
              onPressed: () => context.push('/planner'),
              icon: const Icon(Icons.add),
              label: const Text('New Mission'),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final status in <MissionStatus?>[null, ...groupsForFilters])
                ChoiceChip(
                  label: Text(status == null ? 'All' : _label(status)),
                  selected: filter == status,
                  onSelected: (_) => setState(() => filter = status),
                ),
            ],
          ),
          if (all.isEmpty) ...[
            const SizedBox(height: 16),
            const EmptyPanel(
              title: 'Your first mission awaits',
              description:
                  'Set an observing window, choose targets and compare locations.',
              icon: Icons.explore_outlined,
            ),
          ] else
            for (final status in groups) ..._group(context, all, status),
        ],
      ),
    );
  }

  static const groupsForFilters = [
    MissionStatus.draft,
    MissionStatus.upcoming,
    MissionStatus.active,
    MissionStatus.completed,
  ];

  String _label(MissionStatus status) =>
      status == MissionStatus.draft ? 'Drafts' : namedEnum(status);

  List<Widget> _group(
    BuildContext context,
    List<ObservationMission> all,
    MissionStatus status,
  ) {
    final missions = all.where((mission) => mission.status == status).toList();
    if (missions.isEmpty && filter == null) return [];
    if (status == MissionStatus.upcoming) {
      missions.sort(
        (a, b) => a.requirements.start.compareTo(b.requirements.start),
      );
    }
    if (status == MissionStatus.completed) {
      missions.sort(
        (a, b) => (b.session?.endedAt ?? b.requirements.end).compareTo(
          a.session?.endedAt ?? a.requirements.end,
        ),
      );
    }
    return [
      SectionHeading(_label(status)),
      if (missions.isEmpty)
        Text('No ${_label(status).toLowerCase()} missions yet.'),
      for (final mission in missions)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Panel(
            onTap: () => context.push(missionRoute(mission)),
            child: Row(
              children: [
                const Icon(Icons.nights_stay_outlined),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        missionName(mission),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        '${locationName(mission)} · ${mission.targets.length} targets',
                      ),
                      if (status != MissionStatus.draft)
                        Text(dateLabel(context, mission.requirements.start)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right),
              ],
            ),
          ),
        ),
    ];
  }
}

class MissionPreparationPage extends ConsumerStatefulWidget {
  const MissionPreparationPage(this.id, {super.key});
  final String id;
  @override
  ConsumerState<MissionPreparationPage> createState() =>
      _MissionPreparationPageState();
}

class _MissionPreparationPageState
    extends ConsumerState<MissionPreparationPage> {
  bool busy = false;

  Future<void> _save(
    ObservationMission mission,
    EquipmentChecklist checklist,
  ) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await ref
          .read(workspaceProvider.notifier)
          .saveMission(mission.copyWith(checklist: checklist));
    } catch (_) {
      if (mounted) {
        showMessage(context, 'Could not save the checklist. Try again.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _start(ObservationMission mission) async {
    if (busy) return;
    if (!mission.checklist.confirmed &&
        (mission.equipment?.items.isNotEmpty ?? false)) {
      final go = await confirmAction(
        context,
        title: 'Start observation?',
        description: 'The equipment checklist is still open.',
        action: 'Start mission',
      );
      if (!mounted || !go) return;
    }
    setState(() => busy = true);
    try {
      await ref.read(flightControllerProvider).start(mission.id);
      if (mounted) context.replace('/flight/${mission.id}');
    } catch (error) {
      if (mounted) {
        showMessage(context, error.toString());
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _travel(String action) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await ref.read(flightControllerProvider).travel(widget.id, action);
    } catch (error) {
      if (mounted) showMessage(context, error.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hosted = ref.watch(hostedWorkspaceProvider);
    final phase = hosted?.tripPhase(widget.id);
    final mission = ref.watch(missionProvider(widget.id));
    if (mission == null || mission.plan == null) {
      return const MissionUnavailable();
    }
    final equipment = mission.equipment?.items ?? [];
    final trip = mission.trip;
    final checklist = mission.checklist;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mission briefing'),
        actions: [
          IconButton(
            tooltip: 'Ask Copilot',
            icon: const Icon(Icons.auto_awesome_outlined),
            onPressed: () => openCopilot(
              context,
              CopilotContext(
                'Missions',
                missionId: mission.id,
                missionName: missionName(mission),
              ),
            ),
          ),
        ],
      ),
      body: PageBody(
        children: [
          StatusLabel(phase ?? namedEnum(mission.status)),
          const SizedBox(height: 9),
          Text(
            missionName(mission),
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          Text(locationName(mission)),
          Text(
            '${dateLabel(context, mission.requirements.start)} · ${windowLabel(context, mission.requirements.start, mission.requirements.end)}',
          ),
          const SectionHeading('Trip preparation'),
          if (trip == null)
            const Panel(
              child: Text('Your destination matches the selected origin.'),
            )
          else
            TripPanel(trip),
          const SectionHeading('Equipment checklist'),
          if (equipment.isEmpty)
            const Panel(child: Text('No equipment is listed for this mission.'))
          else
            Panel(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final item in equipment)
                    ListTile(
                      title: Text(item.name),
                      subtitle: Text(
                        item.optional
                            ? 'Optional · ${namedEnum(item.kind)}'
                            : namedEnum(item.kind),
                      ),
                      leading: Checkbox(
                        semanticLabel: 'Mark ${item.name} prepared',
                        value: checklist.preparedIds.contains(item.id),
                        onChanged: busy
                            ? null
                            : (value) => _save(
                                mission,
                                checklist.copyWith(
                                  preparedIds: [
                                    ...checklist.preparedIds.where(
                                      (id) => id != item.id,
                                    ),
                                    if (value == true) item.id,
                                  ],
                                  missingIds: checklist.missingIds
                                      .where((id) => id != item.id)
                                      .toList(),
                                  confirmed: false,
                                ),
                              ),
                      ),
                      trailing: IconButton(
                        tooltip: checklist.missingIds.contains(item.id)
                            ? 'Clear missing status'
                            : 'Mark missing',
                        icon: Icon(
                          checklist.missingIds.contains(item.id)
                              ? Icons.error
                              : Icons.error_outline,
                        ),
                        onPressed: busy
                            ? null
                            : () => _save(
                                mission,
                                checklist.copyWith(
                                  preparedIds: checklist.preparedIds
                                      .where((id) => id != item.id)
                                      .toList(),
                                  missingIds: [
                                    ...checklist.missingIds.where(
                                      (id) => id != item.id,
                                    ),
                                    if (!checklist.missingIds.contains(item.id))
                                      item.id,
                                  ],
                                  confirmed: false,
                                ),
                              ),
                      ),
                    ),
                ],
              ),
            ),
          if (checklist.missingIds.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                'Missing · ${equipment.where((item) => checklist.missingIds.contains(item.id)).map((item) => item.name).join(', ')}',
              ),
            ),
          const SizedBox(height: 12),
          if (equipment.isNotEmpty)
            OutlinedButton.icon(
              onPressed:
                  busy ||
                      checklist.confirmed ||
                      equipment.any(
                        (item) =>
                            !item.optional &&
                            !checklist.preparedIds.contains(item.id) &&
                            !checklist.missingIds.contains(item.id),
                      )
                  ? null
                  : () => _save(mission, checklist.copyWith(confirmed: true)),
              icon: Icon(
                checklist.confirmed ? Icons.check_circle_outline : Icons.check,
              ),
              label: Text(
                checklist.confirmed
                    ? 'Preparation confirmed'
                    : 'Confirm preparation',
              ),
            ),
          const SectionHeading('Observation plan'),
          PlanVersions(mission.plan!),
          const SizedBox(height: 14),
          if (phase == 'saved')
            OutlinedButton(
              onPressed: busy ? null : () => _travel('depart'),
              child: const Text('Depart'),
            ),
          if (phase == 'traveling')
            OutlinedButton(
              onPressed: busy ? null : () => _travel('reachParking'),
              child: const Text('Reached parking'),
            ),
          if (['saved', 'traveling', 'walking'].contains(phase))
            FilledButton(
              onPressed: busy ? null : () => _travel('arrive'),
              child: const Text("I've arrived"),
            ),
          if (hosted != null)
            FutureBuilder<bool>(
              future: hosted.hasPendingTripEvent(widget.id),
              builder: (context, snapshot) => snapshot.data != true
                  ? const SizedBox.shrink()
                  : OutlinedButton(
                      onPressed: busy
                          ? null
                          : () async {
                              setState(() => busy = true);
                              try {
                                await ref
                                    .read(flightControllerProvider)
                                    .retry(widget.id);
                              } catch (error) {
                                if (context.mounted) {
                                  showMessage(context, error.toString());
                                }
                              } finally {
                                if (mounted) setState(() => busy = false);
                              }
                            },
                      child: const Text('Retry pending action'),
                    ),
            ),
          if (mission.status == MissionStatus.upcoming &&
              (hosted == null || phase == 'arrived'))
            FilledButton.icon(
              onPressed: busy ? null : () => _start(mission),
              icon: const Icon(Icons.play_arrow),
              label: Text(
                hosted == null ? 'Start mission' : 'Ready to observe',
              ),
            ),
          if (mission.status == MissionStatus.active ||
              (mission.status == MissionStatus.completed &&
                  mission.session != null))
            FilledButton(
              onPressed: () => context.replace(missionRoute(mission)),
              child: Text(
                mission.status == MissionStatus.active
                    ? 'Resume mission'
                    : 'Open session',
              ),
            ),
        ],
      ),
    );
  }
}

class TripPanel extends ConsumerWidget {
  const TripPanel(this.trip, {super.key});
  final Trip trip;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final imperial = ref
        .watch(workspaceProvider)
        .requireValue
        .settings
        .imperial;
    final distance = trip.distanceKm;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Origin · ${trip.origin.label}'),
          Text('Destination · ${trip.destination.label}'),
          const Divider(height: 22),
          Text('Route · ${trip.route ?? 'Unavailable'}'),
          Text(
            'Road distance · ${distance == null ? 'Unavailable' : '${(imperial ? distance / 1.609344 : distance).toStringAsFixed(1)} ${imperial ? 'mi' : 'km'}'}',
          ),
          Text(
            'Estimated travel time · ${trip.durationMinutes == null ? 'Unavailable' : '${trip.durationMinutes} min'}',
          ),
          Text(
            'Arrival · ${trip.arrival == null ? 'Unavailable' : '${dateLabel(context, trip.arrival!)} at ${timeLabel(context, trip.arrival!)}'}',
          ),
        ],
      ),
    );
  }
}

class MissionUnavailable extends StatelessWidget {
  const MissionUnavailable({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Mission')),
    body: PageBody(
      children: [
        EmptyPanel(
          title: 'Mission unavailable',
          description: 'Open a saved mission from your mission log.',
          action: 'Open missions',
          onAction: () => context.go('/missions'),
        ),
      ],
    ),
  );
}
