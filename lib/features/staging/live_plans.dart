import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets.dart';
import '../../shared/providers.dart';
import '../../shared/repositories.dart';
import 'api_models.dart';
import 'live_api.dart';
import 'live_equipment.dart';
import 'live_map_picker.dart';
import 'live_explore.dart'
    show nearbySitesProvider, targetSearchProvider, SiteSearchKey;
import 'live_trips.dart';
import 'live_widgets.dart';
import 'time_zones.dart';

typedef PlanKey = ({String observerId, String planId});

final planListProvider = FutureProvider.autoDispose
    .family<List<PlanSummaryDto>, String>((ref, observerId) {
      final token = CancelToken();
      ref.onDispose(token.cancel);
      return ref.watch(liveApiProvider).plans(observerId);
    }, retry: serviceRetry);

final savedPlanProvider = FutureProvider.autoDispose
    .family<SavedPlanDto, PlanKey>((ref, key) {
      final token = CancelToken();
      ref.onDispose(token.cancel);
      return ref.watch(liveApiProvider).plan(key.observerId, key.planId);
    }, retry: serviceRetry);

final gearPresetsProvider = FutureProvider.autoDispose<List<PresetDto>>(
  (ref) => ref.watch(liveApiProvider).equipmentPresets(),
  retry: serviceRetry,
);

class LivePlansPage extends ConsumerWidget {
  const LivePlansPage({super.key, required this.observerId});
  final String observerId;

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    try {
      final plan = await ref.read(liveApiProvider).createPlan(observerId);
      ref.invalidate(planListProvider(observerId));
      if (!context.mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => LivePlanPage(observerId: observerId, planId: plan.id),
        ),
      );
      ref.invalidate(planListProvider(observerId));
    } on FeatureException catch (error) {
      if (context.mounted) showMessage(context, error.message);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plans = ref.watch(planListProvider(observerId));
    final trips = ref.watch(tripListProvider(observerId));
    return LivePage(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Plans',
                style: Theme.of(context).textTheme.headlineLarge,
              ),
            ),
            IconButton(
              onPressed: () => ref.invalidate(planListProvider(observerId)),
              tooltip: 'Refresh plans',
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: () => _create(context, ref),
          icon: const Icon(Icons.add),
          label: const Text('New observation plan'),
        ),
        const SizedBox(height: 20),
        LiveAsync(
          value: plans,
          retry: () => ref.invalidate(planListProvider(observerId)),
          loadingLabel: 'Loading your plans…',
          builder: (items) => items.isEmpty
              ? const EmptyPanel(
                  title: 'No saved plans',
                  description:
                      'Create a draft, add targets, then request a comparison.',
                )
              : Column(
                  children: [
                    for (final plan in items)
                      Panel(
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text('Plan ${shortId(plan.id)}'),
                          subtitle: Text(
                            'Created ${liveDate(plan.createdAt, time: false)} · '
                            'version ${plan.inputVersion}',
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () async {
                            await Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => LivePlanPage(
                                  observerId: observerId,
                                  planId: plan.id,
                                ),
                              ),
                            );
                            ref.invalidate(planListProvider(observerId));
                          },
                        ),
                      ),
                  ],
                ),
        ),
        const SizedBox(height: 24),
        const SectionHeading('Trips'),
        LiveAsync(
          value: trips,
          retry: () => ref.invalidate(tripListProvider(observerId)),
          loadingLabel: 'Loading trips…',
          builder: (items) => items.isEmpty
              ? const Text('No trips yet. Select a feasible option in a plan.')
              : Column(
                  children: [
                    for (final trip in items)
                      if (trip.id case final tripId?)
                        Panel(
                          child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(titleCase(trip.phase ?? 'saved')),
                            subtitle: Text(
                              '${liveDate(trip.createdAt)} · '
                              'schedule v${trip.scheduleVersion ?? 1}',
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () async {
                              await Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => LiveTripPage(
                                    observerId: observerId,
                                    tripId: tripId,
                                  ),
                                ),
                              );
                              ref.invalidate(tripListProvider(observerId));
                            },
                          ),
                        ),
                  ],
                ),
        ),
      ],
    );
  }
}

class LivePlanPage extends ConsumerWidget {
  const LivePlanPage({
    super.key,
    required this.observerId,
    required this.planId,
  });

  final String observerId;
  final String planId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = (observerId: observerId, planId: planId);
    final plan = ref.watch(savedPlanProvider(key));
    return Scaffold(
      appBar: AppBar(
        title: const Text('Observation plan'),
        actions: [
          IconButton(
            tooltip: 'Refresh plan',
            onPressed: () => ref.invalidate(savedPlanProvider(key)),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: LiveAsync(
          value: plan,
          retry: () => ref.invalidate(savedPlanProvider(key)),
          loadingLabel: 'Opening the plan…',
          builder: (plan) => _PlanView(
            key: ValueKey(plan.inputVersion),
            observerId: observerId,
            plan: plan,
          ),
        ),
      ),
    );
  }
}

class _PlanView extends ConsumerStatefulWidget {
  const _PlanView({super.key, required this.observerId, required this.plan});

  final String observerId;
  final SavedPlanDto plan;

  @override
  ConsumerState<_PlanView> createState() => _PlanViewState();
}

class _PlanViewState extends ConsumerState<_PlanView> {
  late final TextEditingController _originLat;
  late final TextEditingController _originLon;
  late final TextEditingController _timeZone;
  late final TextEditingController _maxTravel;
  late final TextEditingController _accessNeeds;
  DateTime? _departure;
  DateTime? _finish;
  DateTime? _return;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final plan = widget.plan;
    _originLat = TextEditingController(
      text: plan.origin?.lat.toStringAsFixed(5) ?? '36.75380',
    );
    _originLon = TextEditingController(
      text: plan.origin?.lon.toStringAsFixed(5) ?? '3.05880',
    );
    _timeZone = TextEditingController(text: plan.timeZone ?? 'Africa/Algiers');
    _maxTravel = TextEditingController(
      text: plan.maxTravelMinutes?.toString() ?? '',
    );
    _accessNeeds = TextEditingController(text: plan.accessNeeds ?? '');
    final planZone = plan.timeZone ?? 'Africa/Algiers';
    _departure = plan.earliestDepartureAt == null
        ? null
        : instantInZone(plan.earliestDepartureAt!, planZone);
    _finish = plan.latestFinishAt == null
        ? null
        : instantInZone(plan.latestFinishAt!, planZone);
    _return = plan.latestReturnAt == null
        ? null
        : instantInZone(plan.latestReturnAt!, planZone);
  }

  @override
  void dispose() {
    _originLat.dispose();
    _originLon.dispose();
    _timeZone.dispose();
    _maxTravel.dispose();
    super.dispose();
  }

  Future<void> _patch(Json body, {String success = 'Plan saved.'}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await ref.read(liveApiProvider).patchPlan(
        widget.observerId,
        widget.plan.id,
        {'expectedVersion': widget.plan.inputVersion, ...body},
      );
      if (mounted) {
        showMessage(context, success);
        ref.invalidate(
          savedPlanProvider((
            observerId: widget.observerId,
            planId: widget.plan.id,
          )),
        );
        ref.invalidate(planListProvider(widget.observerId));
      }
    } on FeatureException catch (error) {
      if (mounted) {
        showMessage(
          context,
          error.statusCode == 409
              ? 'The plan changed on another device. Reloaded the latest version.'
              : error.message,
        );
        if (error.statusCode == 409) {
          ref.invalidate(
            savedPlanProvider((
              observerId: widget.observerId,
              planId: widget.plan.id,
            )),
          );
        }
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveInputs() async {
    final lat = double.tryParse(_originLat.text.trim());
    final lon = double.tryParse(_originLon.text.trim());
    if (lat == null || lon == null) {
      showMessage(context, 'Enter a valid origin latitude and longitude.');
      return;
    }
    final maxTravel = int.tryParse(_maxTravel.text.trim());
    final timeZone = _timeZone.text.trim().isEmpty
        ? 'Africa/Algiers'
        : _timeZone.text.trim();
    DateTime? toUtc(DateTime? value) =>
        value == null ? null : wallClockToUtc(value, timeZone);
    await _patch({
      'origin': {'lat': lat, 'lon': lon},
      'timeZone': timeZone,
      'earliestDepartureAt': toUtc(_departure)?.toIso8601String(),
      'latestFinishAt': toUtc(_finish)?.toIso8601String(),
      'latestReturnAt': toUtc(_return)?.toIso8601String(),
      'maxTravelMinutes': maxTravel,
      'accessNeeds': _accessNeeds.text.trim().isEmpty
          ? null
          : _accessNeeds.text.trim(),
    });
  }

  Future<void> _pickOriginOnMap() async {
    final lat = double.tryParse(_originLat.text.trim()) ?? 36.7538;
    final lon = double.tryParse(_originLon.text.trim()) ?? 3.0588;
    final point = await LiveMapPickerPage.show(
      context,
      initialLat: lat,
      initialLon: lon,
      title: 'Choose starting location',
    );
    if (point == null || !mounted) return;
    setState(() {
      _originLat.text = point.lat.toStringAsFixed(5);
      _originLon.text = point.lon.toStringAsFixed(5);
    });
  }

  Future<void> _pickSite() async {
    final site = await showDialog<SiteDto>(
      context: context,
      builder: (_) => _SitePickerDialog(observerId: widget.observerId),
    );
    if (site != null) {
      await _patch({
        'siteSelection': {'mode': 'fixed', 'siteId': site.id},
      }, success: 'Site selection updated.');
    }
  }

  Future<void> _pickNearby() async {
    final radius = await _askNumber(context, 'Nearby search radius (km)', '50');
    if (radius == null) return;
    await _patch({
      'siteSelection': {'mode': 'nearby', 'radiusKm': radius},
    }, success: 'Nearby search enabled.');
  }

  Future<void> _pickGear() async {
    final profiles = await ref.read(
      equipmentProfilesProvider(widget.observerId).future,
    );
    final presets = await ref.read(gearPresetsProvider.future);
    if (!mounted) return;
    final choices = await showGearChoiceDialog(
      context,
      presets: presets,
      profiles: profiles,
    );
    if (choices == null || choices.isEmpty) return;
    await _patch({
      'gear': gearPayload(choices),
    }, success: 'Equipment selected.');
  }

  Future<void> _addTarget() async {
    final target = await showDialog<TargetDto>(
      context: context,
      builder: (_) => const _TargetPickerDialog(),
    );
    if (target == null) return;
    await _patch({
      'targets': {
        'add': [
          {
            'targetId': target.id,
            'requiredMinutes': 20,
            'priority': 3,
            'mustSee': false,
            'technique': 'visual',
          },
        ],
      },
    }, success: 'Target added.');
  }

  Future<void> _editTarget(SavedTargetDto target) async {
    final result =
        await showDialog<
          ({
            int minutes,
            int priority,
            bool mustSee,
            String technique,
            DateTime? windowStart,
            DateTime? windowEnd,
          })
        >(
          context: context,
          builder: (context) =>
              _TargetEditDialog(target: target, timeZone: widget.plan.timeZone),
        );
    if (result == null) return;
    await _patch({
      'targets': {
        'edit': [
          {
            'id': target.id,
            'requiredMinutes': result.minutes,
            'priority': result.priority,
            'mustSee': result.mustSee,
            'technique': result.technique,
            'eventWindowStart': result.windowStart == null
                ? null
                : wallClockToUtc(
                    result.windowStart!,
                    widget.plan.timeZone,
                  ).toIso8601String(),
            'eventWindowEnd': result.windowEnd == null
                ? null
                : wallClockToUtc(
                    result.windowEnd!,
                    widget.plan.timeZone,
                  ).toIso8601String(),
          },
        ],
      },
    }, success: 'Target updated.');
  }

  Future<void> _removeTarget(SavedTargetDto target) async {
    await _patch({
      'targets': {
        'remove': [target.id],
      },
    }, success: 'Target removed.');
  }

  Future<void> _recommend() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final comparison = await ref
          .read(liveApiProvider)
          .recommend(widget.observerId, widget.plan.id, {
            'expectedVersion': widget.plan.inputVersion,
            'weather': 'organizer',
            'setupMinutes': 20,
            'packMinutes': 15,
            'candidateLimit': 3,
          });
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => _ComparisonPage(
            observerId: widget.observerId,
            plan: widget.plan,
            comparison: comparison,
          ),
        ),
      );
    } on FeatureException catch (error) {
      if (mounted) showMessage(context, error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final plan = widget.plan;
    final site = plan.siteSelection;
    final gear = plan.gearSnapshots
        .where((snapshot) => snapshot.id == plan.currentGearId)
        .firstOrNull;
    return LivePage(
      children: [
        Text(
          'Version ${plan.inputVersion}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        const SectionHeading('Inputs'),
        Row(
          children: [
            Expanded(child: _field(_originLat, 'Origin latitude')),
            const SizedBox(width: 10),
            Expanded(child: _field(_originLon, 'Origin longitude')),
          ],
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _pickOriginOnMap,
            icon: const Icon(Icons.map_outlined),
            label: const Text('Pick starting location on map'),
          ),
        ),
        const SizedBox(height: 10),
        _field(_timeZone, 'IANA time zone'),
        const SizedBox(height: 10),
        _dateTile(
          'Earliest departure',
          _departure,
          (value) => setState(() => _departure = value),
        ),
        _dateTile(
          'Latest finish',
          _finish,
          (value) => setState(() => _finish = value),
        ),
        _dateTile(
          'Latest return',
          _return,
          (value) => setState(() => _return = value),
        ),
        const SizedBox(height: 10),
        _field(_maxTravel, 'Max travel minutes', numeric: true),
        const SizedBox(height: 10),
        _field(_accessNeeds, 'Access needs or transport limits'),
        const SizedBox(height: 14),
        FilledButton(
          onPressed: _busy ? null : _saveInputs,
          child: Text(_busy ? 'Saving…' : 'Save plan inputs'),
        ),
        const SizedBox(height: 20),
        const SectionHeading('Site and equipment'),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(switch (site?.mode) {
                'fixed' =>
                  'Fixed site ${site?.siteId == null ? '' : shortId(site!.siteId!)}',
                'nearby' =>
                  'Nearby search · ${site?.radiusKm?.toStringAsFixed(0) ?? '—'} km',
                _ => 'No site selected',
              }),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton(
                    onPressed: _busy ? null : _pickSite,
                    child: const Text('Pick site'),
                  ),
                  OutlinedButton(
                    onPressed: _busy ? null : _pickNearby,
                    child: const Text('Nearby search'),
                  ),
                  OutlinedButton(
                    onPressed: _busy ? null : _pickGear,
                    child: const Text('Choose gear'),
                  ),
                ],
              ),
              if (gear != null) ...[
                const SizedBox(height: 10),
                Text(
                  'Gear: ${titleCase(gear.configuration.instrumentType)}'
                  '${gear.configuration.apertureMm == null ? '' : ' · ${gear.configuration.apertureMm!.toStringAsFixed(0)} mm'}',
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            const Expanded(child: SectionHeading('Targets')),
            TextButton.icon(
              onPressed: _busy ? null : _addTarget,
              icon: const Icon(Icons.add),
              label: const Text('Add'),
            ),
          ],
        ),
        if (plan.targets.isEmpty)
          const Text('Add at least one target before requesting a comparison.')
        else
          for (final target in plan.targets)
            Panel(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(target.name ?? shortId(target.targetId)),
                subtitle: Text(
                  '${target.requiredMinutes ?? 20} min · priority ${target.priority ?? 3}'
                  '${target.mustSee == true ? ' · must see' : ''}',
                ),
                trailing: PopupMenuButton<String>(
                  enabled: !_busy,
                  onSelected: (value) {
                    if (value == 'edit') _editTarget(target);
                    if (value == 'remove') _removeTarget(target);
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Edit')),
                    PopupMenuItem(value: 'remove', child: Text('Remove')),
                  ],
                ),
              ),
            ),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: _busy || plan.targets.isEmpty ? null : _recommend,
          icon: const Icon(Icons.auto_graph),
          label: Text(_busy ? 'Working…' : 'Request comparison'),
        ),
        const SizedBox(height: 8),
        Text(
          'The backend owns scheduling. A complete plan (origin, site, windows, gear, and targets) is required.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    bool numeric = false,
  }) => TextField(
    controller: controller,
    keyboardType: numeric
        ? TextInputType.number
        : const TextInputType.numberWithOptions(decimal: true, signed: true),
    decoration: InputDecoration(labelText: label),
  );

  Widget _dateTile(
    String label,
    DateTime? value,
    ValueChanged<DateTime?> onChanged,
  ) {
    final timeZone = _timeZone.text.trim();
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      subtitle: Text(
        timeZone.isEmpty
            ? liveWallDate(value)
            : '${liveWallDate(value)} · $timeZone',
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Clear',
            onPressed: () => onChanged(null),
            icon: const Icon(Icons.clear),
          ),
          IconButton(
            tooltip: 'Pick date and time',
            onPressed: () async {
              final picked = await pickDateTime(
                context,
                value,
                timeZone: timeZone,
              );
              if (picked != null) onChanged(picked);
            },
            icon: const Icon(Icons.event),
          ),
        ],
      ),
    );
  }
}

class _ComparisonPage extends ConsumerStatefulWidget {
  const _ComparisonPage({
    required this.observerId,
    required this.plan,
    required this.comparison,
  });

  final String observerId;
  final SavedPlanDto plan;
  final ComparisonDto comparison;

  @override
  ConsumerState<_ComparisonPage> createState() => _ComparisonPageState();
}

class _ComparisonPageState extends ConsumerState<_ComparisonPage> {
  bool _starting = false;

  Future<void> _start(OptionDto option) async {
    if (_starting || option.id == null) return;
    setState(() => _starting = true);
    try {
      final trip = await ref
          .read(liveApiProvider)
          .startTrip(widget.observerId, widget.plan.id, {
            'comparisonId': widget.comparison.id,
            'optionId': option.id,
            'expectedVersion': widget.plan.inputVersion,
          });
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) =>
              LiveTripPage(observerId: widget.observerId, tripId: trip.id!),
        ),
      );
    } on FeatureException catch (error) {
      if (mounted) showMessage(context, error.message);
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final comparison = widget.comparison;
    final timeZone = widget.plan.timeZone;
    return Scaffold(
      appBar: AppBar(title: const Text('Comparison')),
      body: SafeArea(
        child: LivePage(
          children: [
            Text(
              comparison.status == 'noFit'
                  ? 'No feasible option'
                  : 'Ranked options',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            Text(
              'Algorithm ${comparison.algorithmVersion} · '
              '${comparison.options.length} option(s)',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            for (final reason in comparison.reasons) Text('• $reason'),
            const SizedBox(height: 14),
            if (comparison.status == 'noFit')
              const EmptyPanel(
                title: 'No fit for this plan',
                description:
                    'Adjust the windows, site, gear, or targets and compare again.',
              )
            else
              for (final option in comparison.options)
                Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              option.site.name,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ),
                          LiveBadge(label: 'Rank ${option.rank ?? '—'}'),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${option.observedMinutes ?? 0} observed minutes · '
                        'must-see ${option.mustSeeScheduled ?? 0} · '
                        'priority ${option.priorityCovered ?? 0}',
                      ),
                      if (option.readyAt != null)
                        Text(
                          'Ready ${liveDate(option.readyAt, timeZone: timeZone)} → '
                          'finish ${liveDate(option.finishBy, timeZone: timeZone)}',
                        ),
                      if (option.outbound case final route?)
                        if (route.durationSeconds != null)
                          Text(
                            'Outbound ${(route.durationSeconds! / 60).round()} min'
                            '${route.distanceMeters == null ? '' : ' · ${(route.distanceMeters! / 1000).toStringAsFixed(1)} km'}',
                          ),
                      if (option.inbound case final route?)
                        if (route.durationSeconds != null)
                          Text(
                            'Return ${(route.durationSeconds! / 60).round()} min'
                            '${route.distanceMeters == null ? '' : ' · ${(route.distanceMeters! / 1000).toStringAsFixed(1)} km'}',
                          ),
                      if (option.walkMinutes != null)
                        Text('Walk ${option.walkMinutes} min'),
                      for (final warning in option.warnings) Text('⚠ $warning'),
                      for (final reason in option.reasons) Text('• $reason'),
                      const SizedBox(height: 8),
                      Text(
                        '${option.slots.length} schedule slots',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      if ((option.observedMinutes ?? 0) > 0)
                        Align(
                          alignment: Alignment.centerRight,
                          child: FilledButton(
                            onPressed: _starting ? null : () => _start(option),
                            child: const Text('Start trip with this option'),
                          ),
                        ),
                    ],
                  ),
                ),
            if (comparison.status != 'noFit')
              const Text(
                'An option with zero observed minutes cannot start a trip.',
                style: TextStyle(fontSize: 12),
              ),
          ],
        ),
      ),
    );
  }
}

class _SitePickerDialog extends ConsumerStatefulWidget {
  const _SitePickerDialog({required this.observerId});
  final String observerId;

  @override
  ConsumerState<_SitePickerDialog> createState() => _SitePickerDialogState();
}

class _SitePickerDialogState extends ConsumerState<_SitePickerDialog> {
  final _lat = TextEditingController(text: '36.7538');
  final _lon = TextEditingController(text: '3.0588');
  late SiteSearchKey _key = (
    observerId: widget.observerId,
    lat: 36.7538,
    lon: 3.0588,
    radiusKm: 50,
  );

  @override
  void dispose() {
    _lat.dispose();
    _lon.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sites = ref.watch(nearbySitesProvider(_key));
    return AlertDialog(
      title: const Text('Pick a site'),
      content: SizedBox(
        width: 420,
        height: 460,
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _lat,
                    decoration: const InputDecoration(labelText: 'Lat'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _lon,
                    decoration: const InputDecoration(labelText: 'Lon'),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'Pick on map',
                  onPressed: () async {
                    final lat = double.tryParse(_lat.text) ?? 36.7538;
                    final lon = double.tryParse(_lon.text) ?? 3.0588;
                    final point = await LiveMapPickerPage.show(
                      context,
                      initialLat: lat,
                      initialLon: lon,
                      title: 'Choose site search center',
                    );
                    if (point == null || !mounted) return;
                    _lat.text = point.lat.toStringAsFixed(5);
                    _lon.text = point.lon.toStringAsFixed(5);
                    setState(
                      () => _key = (
                        observerId: widget.observerId,
                        lat: point.lat,
                        lon: point.lon,
                        radiusKm: 50,
                      ),
                    );
                  },
                  icon: const Icon(Icons.map_outlined),
                ),
                IconButton(
                  onPressed: () {
                    final lat = double.tryParse(_lat.text);
                    final lon = double.tryParse(_lon.text);
                    if (lat != null && lon != null) {
                      setState(
                        () => _key = (
                          observerId: widget.observerId,
                          lat: lat,
                          lon: lon,
                          radiusKm: 50,
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.search),
                ),
              ],
            ),
            Expanded(
              child: LiveAsync(
                value: sites,
                retry: () => ref.invalidate(nearbySitesProvider(_key)),
                builder: (items) => ListView(
                  children: [
                    for (final site in items)
                      ListTile(
                        title: Text(site.name),
                        subtitle: Text(
                          '${site.distanceKm?.toStringAsFixed(1) ?? '—'} km · '
                          'Bortle ${site.estimatedBortle ?? '—'}',
                        ),
                        onTap: () => Navigator.pop(context, site),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}

class _TargetPickerDialog extends ConsumerStatefulWidget {
  const _TargetPickerDialog();

  @override
  ConsumerState<_TargetPickerDialog> createState() =>
      _TargetPickerDialogState();
}

class _TargetPickerDialogState extends ConsumerState<_TargetPickerDialog> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final targets = ref.watch(targetSearchProvider(_query));
    return AlertDialog(
      title: const Text('Add a target'),
      content: SizedBox(
        width: 420,
        height: 460,
        child: Column(
          children: [
            TextField(
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Search the catalogue',
              ),
              onSubmitted: (value) => setState(() => _query = value.trim()),
            ),
            Expanded(
              child: LiveAsync(
                value: targets,
                retry: () => ref.invalidate(targetSearchProvider(_query)),
                builder: (items) => ListView(
                  children: [
                    for (final target in items)
                      ListTile(
                        title: Text(target.commonName ?? target.name),
                        subtitle: Text(
                          '${target.objectType} · ${target.sourceId}',
                        ),
                        onTap: () => Navigator.pop(context, target),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}

class _TargetEditDialog extends StatefulWidget {
  const _TargetEditDialog({required this.target, required this.timeZone});
  final SavedTargetDto target;
  final String? timeZone;

  @override
  State<_TargetEditDialog> createState() => _TargetEditDialogState();
}

class _TargetEditDialogState extends State<_TargetEditDialog> {
  late int _minutes = widget.target.requiredMinutes ?? 20;
  late int _priority = widget.target.priority ?? 3;
  late bool _mustSee = widget.target.mustSee ?? false;
  late String _technique = widget.target.technique ?? 'visual';
  late DateTime? _windowStart = widget.target.eventWindowStart == null
      ? null
      : instantInZone(widget.target.eventWindowStart!, widget.timeZone);
  late DateTime? _windowEnd = widget.target.eventWindowEnd == null
      ? null
      : instantInZone(widget.target.eventWindowEnd!, widget.timeZone);

  Widget _windowTile(
    String label,
    DateTime? value,
    ValueChanged<DateTime?> onChanged,
  ) => ListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(label),
    subtitle: Text(
      value == null ? 'None' : liveDate(value, timeZone: widget.timeZone),
    ),
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Clear',
          onPressed: () => onChanged(null),
          icon: const Icon(Icons.clear),
        ),
        IconButton(
          tooltip: 'Pick date and time',
          onPressed: () async {
            final picked = await pickDateTime(
              context,
              value,
              timeZone: widget.timeZone,
            );
            if (picked != null) onChanged(picked);
          },
          icon: const Icon(Icons.event),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.target.name ?? 'Target'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextFormField(
          initialValue: _minutes.toString(),
          decoration: const InputDecoration(labelText: 'Required minutes'),
          keyboardType: TextInputType.number,
          onChanged: (value) => _minutes = int.tryParse(value) ?? _minutes,
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<int>(
          initialValue: _priority,
          decoration: const InputDecoration(labelText: 'Priority (1–5)'),
          items: [
            for (var value = 1; value <= 5; value++)
              DropdownMenuItem(value: value, child: Text(value.toString())),
          ],
          onChanged: (value) => setState(() => _priority = value ?? _priority),
        ),
        DropdownButtonFormField<String>(
          initialValue: _technique,
          decoration: const InputDecoration(labelText: 'Technique'),
          items: const [
            DropdownMenuItem(value: 'visual', child: Text('Visual')),
            DropdownMenuItem(value: 'photo', child: Text('Photo')),
          ],
          onChanged: (value) =>
              setState(() => _technique = value ?? _technique),
        ),
        _windowTile('Event window start', _windowStart, (value) {
          setState(() => _windowStart = value);
        }),
        _windowTile('Event window end', _windowEnd, (value) {
          setState(() => _windowEnd = value);
        }),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Must see'),
          value: _mustSee,
          onChanged: (value) => setState(() => _mustSee = value),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, (
          minutes: _minutes,
          priority: _priority,
          mustSee: _mustSee,
          technique: _technique,
          windowStart: _windowStart,
          windowEnd: _windowEnd,
        )),
        child: const Text('Save'),
      ),
    ],
  );
}

Future<DateTime?> pickDateTime(
  BuildContext context,
  DateTime? initial, {
  String? timeZone,
}) async {
  final now = instantInZone(DateTime.now().toUtc(), timeZone);
  final firstDate = DateTime(now.year - 1, now.month, now.day);
  final lastDate = DateTime(now.year + 2, now.month, now.day);
  var start = initial ?? now;
  if (start.isBefore(firstDate)) start = firstDate;
  if (start.isAfter(lastDate)) start = lastDate;
  final date = await showDatePicker(
    context: context,
    initialDate: start,
    firstDate: firstDate,
    lastDate: lastDate,
  );
  if (date == null || !context.mounted) return null;
  final time = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.fromDateTime(start),
  );
  if (time == null) return null;
  return DateTime(date.year, date.month, date.day, time.hour, time.minute);
}

Future<double?> _askNumber(
  BuildContext context,
  String label,
  String initial,
) async {
  final controller = TextEditingController(text: initial);
  final result = await showDialog<double>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(label),
      content: TextField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: label),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () =>
              Navigator.pop(context, double.tryParse(controller.text.trim())),
          child: const Text('OK'),
        ),
      ],
    ),
  );
  controller.dispose();
  return result;
}
