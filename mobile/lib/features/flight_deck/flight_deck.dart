import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../core/widgets.dart';
import '../../integration/contracts.dart';
import '../../integration/hosted_workspace.dart';
import '../../shared/models.dart';
import '../../shared/providers.dart';
import '../ai_copilot/copilot.dart';
import '../missions/missions_page.dart';
import '../missions/plan_widgets.dart';
import 'flight_controller.dart';

final _hostedFlightProvider = FutureProvider.autoDispose.family<Json, String>((
  ref,
  id,
) {
  ref.watch(missionProvider(id));
  return ref.watch(hostedWorkspaceProvider)!.liveTrip(id);
});

class FlightDeck extends ConsumerStatefulWidget {
  const FlightDeck(this.id, {super.key, this.replan = false});
  final String id;
  final bool replan;
  @override
  ConsumerState<FlightDeck> createState() => _FlightDeckState();
}

class _FlightDeckState extends ConsumerState<FlightDeck> {
  bool? nightOverride;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    if (widget.replan) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final mission = ref.read(missionProvider(widget.id));
        if (mission?.status == MissionStatus.active) {
          _openReplan(context, mission!);
        }
      });
    }
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  Future<void> _run(Future<void> Function() task, {VoidCallback? after}) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await task();
      if (mounted) after?.call();
    } catch (error) {
      if (mounted) showMessage(context, error.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _openReplan(
    BuildContext context,
    ObservationMission mission,
  ) async {
    final proposal = await showModalBottomSheet<ScheduleVersion>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (_) => _ReplanSheet(mission),
    );
    if (proposal != null && mounted) {
      await _run(
        () => ref.read(flightControllerProvider).accept(mission.id, proposal),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final mission = ref.watch(missionProvider(widget.id));
    if (mission == null ||
        mission.status != MissionStatus.active ||
        mission.plan == null) {
      return const MissionUnavailable();
    }
    final useRed =
        nightOverride ??
        ref.watch(workspaceProvider).requireValue.settings.nightMode;
    final controller = ref.read(flightControllerProvider);
    final hosted = ref.watch(hostedWorkspaceProvider);
    final live = hosted == null
        ? null
        : ref.watch(_hostedFlightProvider(mission.id)).asData?.value;
    final pending = pendingTargets(mission);
    final pointing = object(live?['pointing']);
    final now = pending.firstOrNull;
    final following = pending.skip(1).firstOrNull;
    final plan = mission.plan!;
    final observed = mission.results
        .where((result) => result.outcome == TargetOutcome.observed)
        .length;
    final total = plan.current.targets.length;
    final paused = mission.runningSince == null;

    return Theme(
      data: astroTheme(red: useRed),
      child: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(
            leading: IconButton(
              tooltip: 'Back to mission log',
              icon: const Icon(Icons.arrow_back),
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go('/missions');
                }
              },
            ),
            title: const Text('Flight Deck'),
            actions: [
              IconButton(
                tooltip: useRed ? 'Turn red mode off' : 'Turn red mode on',
                icon: Icon(useRed ? Icons.dark_mode : Icons.dark_mode_outlined),
                onPressed: () => setState(() => nightOverride = !useRed),
              ),
              IconButton(
                tooltip: 'Ask Copilot',
                icon: const Icon(Icons.auto_awesome_outlined),
                onPressed: () => openCopilot(
                  context,
                  CopilotContext(
                    'Flight Deck',
                    missionId: mission.id,
                    missionName: missionName(mission),
                    targetId: now?.targetId,
                    coordinates: mission
                        .selectedLocation
                        ?.evaluation
                        .location
                        .coordinates,
                  ),
                  replan: () => _openReplan(context, mission),
                ),
              ),
            ],
          ),
          body: PageBody(
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 35),
            children: [
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [
                  StatusLabel(
                    paused ? 'Paused' : 'Mission in progress',
                    icon: paused ? Icons.pause : Icons.radio_button_checked,
                  ),
                  if (useRed)
                    const StatusLabel(
                      'Red night mode',
                      icon: Icons.dark_mode_outlined,
                    ),
                ],
              ),
              const SizedBox(height: 9),
              Text(
                missionName(mission),
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              Text(locationName(mission)),
              const SizedBox(height: 10),
              LinearProgressIndicator(
                value: total == 0
                    ? 1
                    : ((total - pending.length) / total).clamp(0, 1).toDouble(),
              ),
              const SizedBox(height: 6),
              Text(
                '$observed observed · ${mission.results.length - observed} skipped · ${pending.length} remaining',
              ),
              if (hosted != null) ...[
                if (pointing.isNotEmpty)
                  Text(
                    'Altitude ${pointing['altitudeDeg']}° · Azimuth ${pointing['azimuthDeg']}°',
                  ),
                if (live?['usableMinutes'] != null)
                  Text('${live!['usableMinutes']} usable minutes'),
                for (final action in strings(live?['equipmentActions']))
                  Text(action),
                for (final warning in strings(live?['warnings'])) Text(warning),
                FutureBuilder<bool>(
                  future: hosted.hasPendingTripEvent(mission.id),
                  builder: (context, snapshot) => snapshot.data != true
                      ? const SizedBox.shrink()
                      : OutlinedButton(
                          onPressed: busy
                              ? null
                              : () => _run(() => controller.retry(mission.id)),
                          child: const Text('Retry pending action'),
                        ),
                ),
              ],
              SectionHeading(
                hosted == null
                    ? 'Current observation'
                    : 'Next unlogged observation',
              ),
              if (now == null)
                const EmptyPanel(
                  title: 'Schedule complete',
                  description:
                      'Finish the mission to save your session summary.',
                  icon: Icons.check_circle_outline,
                )
              else
                _CurrentTarget(now, red: useRed),
              if (paused) ...[
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: busy
                      ? null
                      : () => _run(() => controller.resume(mission.id)),
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Resume observation'),
                ),
              ] else if (now != null) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 9,
                  runSpacing: 9,
                  children: [
                    FilledButton.icon(
                      onPressed: busy
                          ? null
                          : () => _run(
                              () => controller.record(
                                mission.id,
                                now.targetId,
                                TargetOutcome.observed,
                              ),
                            ),
                      icon: const Icon(Icons.check),
                      label: const Text('Mark observed'),
                    ),
                    OutlinedButton.icon(
                      onPressed: busy
                          ? null
                          : () => _run(
                              () => controller.record(
                                mission.id,
                                now.targetId,
                                TargetOutcome.skipped,
                              ),
                            ),
                      icon: const Icon(Icons.skip_next_outlined),
                      label: const Text('Skip target'),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 9),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: busy
                        ? null
                        : () async {
                            final notes = await editNotes(
                              context,
                              mission.notes,
                            );
                            if (notes != null && mounted) {
                              await _run(
                                () => controller.notes(mission.id, notes),
                              );
                            }
                          },
                    icon: const Icon(Icons.edit_note),
                    label: const Text('Observation notes'),
                  ),
                  if (following != null)
                    OutlinedButton(
                      onPressed: () => showModalBottomSheet<void>(
                        context: context,
                        builder: (_) => SafeArea(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                            child: _CurrentTarget(following, red: useRed),
                          ),
                        ),
                      ),
                      child: const Text('View next target'),
                    ),
                ],
              ),
              SectionHeading(
                'Observation conditions',
                action: 'Refresh',
                onAction: () =>
                    ref.invalidate(flightConditionsProvider(mission.id)),
              ),
              _Conditions(mission.id),
              const SectionHeading('Schedule'),
              PlanVersions(plan),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: busy || pending.isEmpty
                    ? null
                    : () => _openReplan(context, mission),
                icon: const Icon(Icons.update),
                label: const Text('Request replanning'),
              ),
              const SizedBox(height: 8),
              if (!paused)
                OutlinedButton.icon(
                  onPressed: busy
                      ? null
                      : () => _run(() => controller.pause(mission.id)),
                  icon: const Icon(Icons.pause),
                  label: const Text('Pause mission'),
                ),
              const SizedBox(height: 8),
              FilledButton.tonal(
                onPressed: busy
                    ? null
                    : () async {
                        final finish = await confirmAction(
                          context,
                          title: 'Finish this mission?',
                          description: pending.isEmpty
                              ? 'Your session will be saved to observation history.'
                              : 'Remaining targets on the original schedule will be recorded as skipped.',
                          action: 'Finish mission',
                        );
                        if (!context.mounted || !finish) return;
                        await _run(
                          () => controller.finish(mission.id),
                          after: () {
                            if (context.mounted) {
                              context.replace('/session/${mission.id}');
                            }
                          },
                        );
                      },
                child: const Text('Finish mission'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<String?> editNotes(BuildContext context, String original) async {
  var notes = original;
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Observation notes'),
      content: TextFormField(
        initialValue: original,
        autofocus: true,
        minLines: 3,
        maxLines: 6,
        decoration: const InputDecoration(labelText: 'Session log'),
        onChanged: (value) => notes = value,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, notes.trim()),
          child: const Text('Save notes'),
        ),
      ],
    ),
  );
}

class _CurrentTarget extends ConsumerWidget {
  const _CurrentTarget(this.slot, {required this.red});
  final ScheduledTarget slot;
  final bool red;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final target = ref.watch(targetProvider(slot.targetId));
    final image = AstroImage(target?.image ?? '');
    return Panel(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 140,
            child: red
                ? ColorFiltered(
                    colorFilter: const ColorFilter.matrix([
                      .28,
                      .36,
                      .10,
                      0,
                      0,
                      .02,
                      .03,
                      .01,
                      0,
                      0,
                      .02,
                      .03,
                      .01,
                      0,
                      0,
                      0,
                      0,
                      0,
                      1,
                      0,
                    ]),
                    child: image,
                  )
                : image,
          ),
          Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  target?.name ?? slot.targetId,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                Text(
                  '${windowLabel(context, slot.start, slot.end)} · ${namedEnum(slot.priority)} priority',
                ),
                if (target != null) ...[
                  const SizedBox(height: 7),
                  Text(target.description),
                ],
                const SizedBox(height: 7),
                Text(slot.advice),
                const SizedBox(height: 7),
                Text(
                  'Equipment · ${slot.equipment.isEmpty ? 'None specified' : slot.equipment.join(', ')}',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Conditions extends ConsumerWidget {
  const _Conditions(this.id);
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(flightConditionsProvider(id));
    final imperial = ref
        .watch(workspaceProvider)
        .requireValue
        .settings
        .imperial;
    return value.when(
      loading: () =>
          const LoadingPanel(label: 'Loading observation conditions…'),
      error: (error, _) => ErrorPanel(
        error,
        retry: () => ref.invalidate(flightConditionsProvider(id)),
      ),
      data: (data) => Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StatusLabel(sourceLabel(data.source)),
            const SizedBox(height: 8),
            Text(
              data.updatedAt == null
                  ? 'Measurement time unavailable'
                  : 'Updated ${dateLabel(context, data.updatedAt!)} at ${timeLabel(context, data.updatedAt!)}',
            ),
            const Divider(height: 20),
            Wrap(
              spacing: 18,
              runSpacing: 13,
              children: [
                Metric(
                  'Cloud cover',
                  data.cloudPercent == null ? '—' : '${data.cloudPercent}%',
                ),
                Metric(
                  'Humidity',
                  data.humidityPercent == null
                      ? '—'
                      : '${data.humidityPercent}%',
                ),
                Metric(
                  'Wind',
                  data.windKmh == null
                      ? '—'
                      : '${(imperial ? data.windKmh! / 1.609344 : data.windKmh!).round()} ${imperial ? 'mph' : 'km/h'}',
                ),
                Metric(
                  'Temperature',
                  data.temperatureC == null
                      ? '—'
                      : '${(imperial ? data.temperatureC! * 9 / 5 + 32 : data.temperatureC!).round()}°${imperial ? 'F' : 'C'}',
                ),
                Metric('Seeing', data.seeing ?? '—'),
                Metric('Transparency', data.transparency ?? '—'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ReplanSheet extends ConsumerStatefulWidget {
  const _ReplanSheet(this.mission);
  final ObservationMission mission;
  @override
  ConsumerState<_ReplanSheet> createState() => _ReplanSheetState();
}

class _ReplanSheetState extends ConsumerState<_ReplanSheet> {
  AsyncValue<ScheduleVersion> result = const AsyncLoading();

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() => result = const AsyncLoading());
    final proposal = await AsyncValue.guard(
      () => ref.read(flightRepositoryProvider).propose(widget.mission),
    );
    if (mounted) setState(() => result = proposal);
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: MediaQuery.sizeOf(context).height * .75,
    child: PageBody(
      padding: const EdgeInsets.fromLTRB(22, 4, 22, 26),
      children: [
        Text(
          'Review schedule change',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        result.when(
          loading: () =>
              const LoadingPanel(label: 'Preparing schedule proposal…'),
          error: (error, _) => ErrorPanel(error, retry: load),
          data: (proposal) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              StatusLabel('Proposed version ${proposal.number}'),
              const SizedBox(height: 12),
              Text(proposal.reason),
              Text(
                'Affected · ${proposal.affectedTargetIds.map((id) => ref.watch(targetProvider(id))?.name ?? id).join(', ')}',
              ),
              const SectionHeading('Proposed schedule'),
              ScheduleList(proposal.targets),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => Navigator.pop(context, proposal),
                child: const Text('Accept new schedule'),
              ),
              OutlinedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Keep current schedule'),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
