import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets.dart';
import '../../shared/models.dart';
import '../../shared/availability.dart';
import '../../shared/providers.dart';
import '../ai_copilot/copilot.dart';
import 'mission_steps.dart';
import 'plan_widgets.dart';

class MissionPlanner extends ConsumerStatefulWidget {
  const MissionPlanner({
    super.key,
    required this.initial,
    required this.initialStep,
  });
  final ObservationMission initial;
  final int initialStep;
  @override
  ConsumerState<MissionPlanner> createState() => _MissionPlannerState();
}

class _MissionPlannerState extends ConsumerState<MissionPlanner> {
  final form = GlobalKey<FormState>();
  final scroll = ScrollController();
  late ObservationMission mission = widget.initial;
  late int step = widget.initialStep;
  AsyncValue<LocationRecommendation> recommendations = const AsyncLoading();
  bool busy = false;
  int evaluationGeneration = 0;
  bool saved = false;

  static const titles = [
    'Observation requirements',
    'Celestial targets',
    'Equipment setup',
    'Preferences and constraints',
    'Compare locations',
    'Review your mission',
  ];

  @override
  void initState() {
    super.initState();
    if (step == 4) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _evaluate();
      });
    }
  }

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  void edit(ObservationMission value) {
    if (busy) return;
    setState(() {
      evaluationGeneration++;
      recommendations = const AsyncLoading();
      mission = value.copyWith(
        selectedLocation: null,
        plan: null,
        trip: null,
        checklist: const EquipmentChecklist(),
      );
      saved = false;
    });
  }

  void move(int next) {
    setState(() => step = next);
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  Future<void> _evaluate() async {
    final generation = ++evaluationGeneration;
    setState(() {
      recommendations = const AsyncLoading();
      mission = mission.copyWith(
        selectedLocation: null,
        plan: null,
        trip: null,
      );
    });
    final response = await AsyncValue.guard(
      () => ref.read(recommendationRepositoryProvider).recommend(mission),
    );
    if (mounted && generation == evaluationGeneration) {
      setState(() => recommendations = response);
    }
  }

  bool _validRequirements() {
    final value = mission.requirements;
    return value.name.trim().isNotEmpty &&
        value.origin != null &&
        value.minutes > 0 &&
        value.minutes <= value.availableMinutes;
  }

  Future<void> _next() async {
    if (busy) return;
    FocusScope.of(context).unfocus();
    if (!(form.currentState?.validate() ?? false)) return;
    if (!_validRequirements()) {
      if (step != 0) move(0);
      showMessage(
        context,
        'Enter a mission name, a valid time window and observation coordinates.',
      );
      return;
    }
    if (step >= 1 && mission.targets.isEmpty) {
      if (step != 1) move(1);
      showMessage(context, 'Select at least one target.');
      return;
    }
    if (step == 3) {
      move(4);
      await _evaluate();
      return;
    }
    if (step == 4) {
      final selected = mission.selectedLocation;
      if (selected == null ||
          selected.schedule.targets.isEmpty ||
          selected.assessment?.canUseSchedule == false) {
        showMessage(context, 'Select a location with an available schedule.');
        return;
      }
      setState(() => busy = true);
      try {
        final plan = await ref.read(planRepositoryProvider).create(selected);
        if (!mounted) return;
        final origin = mission.requirements.origin!;
        final destination = selected.evaluation.location.coordinates;
        setState(
          () => mission = mission.copyWith(
            plan: plan,
            trip: origin == destination
                ? null
                : Trip(origin: origin, destination: destination),
          ),
        );
        move(5);
      } catch (error) {
        if (mounted) showMessage(context, error.toString());
      } finally {
        if (mounted) setState(() => busy = false);
      }
      return;
    }
    if (step == 5) {
      await _save(confirm: true);
      return;
    }
    move(step + 1);
  }

  Future<bool> _save({required bool confirm, bool exit = true}) async {
    if (busy ||
        (confirm &&
            (mission.plan == null || mission.selectedLocation == null))) {
      return false;
    }
    setState(() => busy = true);
    final cleaned = mission.copyWith(
      requirements: mission.requirements.copyWith(
        name: mission.requirements.name.trim(),
      ),
      status: confirm ? MissionStatus.upcoming : MissionStatus.draft,
    );
    try {
      await ref.read(workspaceProvider.notifier).saveMission(cleaned);
      if (!mounted) return true;
      setState(() => saved = true);
      if (exit) {
        if (confirm) {
          context.replace('/mission/${cleaned.id}');
        } else {
          showMessage(context, 'Draft saved');
          if (context.canPop()) {
            context.pop();
          } else {
            context.go('/missions');
          }
        }
      }
      return true;
    } catch (error) {
      if (mounted) {
        showMessage(context, 'Could not save the mission. Try again.');
      }
      return false;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _close() async {
    if (!saved && mission != widget.initial) {
      final choice = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Leave mission planner?'),
          content: const Text(
            'Save your current setup as a draft to resume later.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Keep editing'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, 'discard'),
              child: const Text('Discard edits'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, 'save'),
              child: const Text('Save draft'),
            ),
          ],
        ),
      );
      if (!mounted || choice == null) return;
      if (choice == 'save' && !await _save(confirm: false, exit: false)) return;
    }
    if (!mounted) return;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/missions');
    }
  }

  @override
  Widget build(BuildContext context) {
    final value = mission.requirements;
    final stage = switch (step) {
      0 => RequirementFields(
        value: value,
        update: (requirements) => edit(
          mission.copyWith(requirements: requirements(mission.requirements)),
        ),
      ),
      1 => TargetFields(
        targets: mission.targets,
        update: (targets) => edit(mission.copyWith(targets: targets)),
      ),
      2 => EquipmentFields(
        value: mission.equipment,
        update: (equipment) => edit(mission.copyWith(equipment: equipment)),
      ),
      3 => ConstraintFields(
        value: value,
        update: (requirements) =>
            edit(mission.copyWith(requirements: requirements)),
      ),
      4 => EvaluationFields(
        value: recommendations,
        selected: mission.selectedLocation,
        retry: _evaluate,
        editStep: (index) => busy ? null : () => move(index),
        select: (location) {
          if (!busy) {
            setState(() {
              mission = mission.copyWith(
                selectedLocation: location,
                plan: null,
                trip: null,
              );
              saved = false;
            });
          }
        },
      ),
      _ => _Review(mission),
    };
    return PopScope(
      canPop: saved || mission == widget.initial,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !busy) {
          _close();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Close planner',
            icon: const Icon(Icons.close),
            onPressed: busy ? null : _close,
          ),
          title: const Text('Mission planner'),
          actions: [
            IconButton(
              tooltip: 'Ask Copilot',
              icon: const Icon(Icons.auto_awesome_outlined),
              onPressed: busy
                  ? null
                  : () => openCopilot(
                      context,
                      CopilotContext(
                        'Missions',
                        missionId: mission.id,
                        missionName: value.name.isEmpty ? null : value.name,
                        targetId: mission.targets.firstOrNull?.targetId,
                        coordinates: value.origin,
                      ),
                      onPlannerAction: (action) {
                        if (!mounted) return;
                        if (action.action == AssistantAction.compareLocations) {
                          if (!_validRequirements() ||
                              mission.targets.isEmpty) {
                            showMessage(
                              context,
                              'Complete your requirements and select targets first.',
                            );
                            return;
                          }
                          move(4);
                          _evaluate();
                        } else if (action.priority != null) {
                          edit(
                            mission.copyWith(
                              targets: [
                                for (final target in mission.targets)
                                  target.targetId == action.targetId
                                      ? target.copyWith(
                                          priority: action.priority!,
                                        )
                                      : target,
                              ],
                            ),
                          );
                          move(1);
                        }
                      },
                    ),
            ),
            TextButton(
              onPressed: busy ? null : () => _save(confirm: false),
              child: const Text('Save draft'),
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(2),
            child: LinearProgressIndicator(value: (step + 1) / titles.length),
          ),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Form(
              key: form,
              child: ListView(
                controller: scroll,
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
                children: [
                  Text('Step ${step + 1} of ${titles.length}'),
                  const SizedBox(height: 5),
                  Text(
                    titles[step],
                    style: Theme.of(context).textTheme.headlineLarge,
                  ),
                  const SizedBox(height: 18),
                  KeyedSubtree(key: ValueKey(step), child: stage),
                ],
              ),
            ),
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 12),
            child: Row(
              children: [
                if (step > 0) ...[
                  OutlinedButton(
                    onPressed: busy ? null : () => move(step - 1),
                    child: const Text('Back'),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: FilledButton.icon(
                    onPressed:
                        busy ||
                            (step == 4 &&
                                (recommendations.isLoading ||
                                    mission.selectedLocation == null))
                        ? null
                        : _next,
                    icon: Icon(step == 5 ? Icons.check : Icons.arrow_forward),
                    label: Text(
                      step == 5
                          ? 'Confirm mission'
                          : (step == 3 ? 'Evaluate locations' : 'Continue'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Review extends ConsumerWidget {
  const _Review(this.mission);
  final ObservationMission mission;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = mission.selectedLocation?.evaluation.location;
    final requirements = mission.requirements;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                requirements.name,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Text(
                '${dateLabel(context, requirements.start)} · ${windowLabel(context, requirements.start, requirements.end)}',
              ),
              Text(
                '${requirements.minutes} min · ${namedEnum(requirements.mode)}',
              ),
              if (requirements.setupMinutes > 0)
                Text('Setup · ${requirements.setupMinutes} min'),
              if (requirements.returnDeadline case final DateTime deadline)
                Text(
                  'Return by · ${dateLabel(context, deadline)} at ${timeLabel(context, deadline)}',
                ),
              const Divider(height: 24),
              Text(location?.name ?? 'Selected coordinates'),
              Text(location?.coordinates.label ?? 'Unavailable'),
              Text(
                'Equipment · ${mission.equipment?.name ?? 'No equipment profile'}',
              ),
              Text(
                'Targets · ${mission.targets.map((target) => ref.watch(targetProvider(target.targetId))?.name ?? target.targetId).join(', ')}',
              ),
            ],
          ),
        ),
        const SectionHeading('Observation plan'),
        if (mission.plan != null) ...[
          PlanVersions(mission.plan!),
          if (mission.plan!.current.targets.length < mission.targets.length)
            Text(
              '${mission.targets.length - mission.plan!.current.targets.length} requested target(s) fall outside this demo schedule.',
            ),
        ] else
          const Text('Choose a candidate to generate a plan.'),
      ],
    );
  }
}
