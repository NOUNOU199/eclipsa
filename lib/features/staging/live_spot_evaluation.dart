import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets.dart';
import '../../shared/repositories.dart';
import 'api_models.dart';
import 'live_api.dart';
import 'live_equipment.dart';
import 'live_map_picker.dart';
import 'live_plans.dart';
import 'live_trips.dart';
import 'live_widgets.dart';
import 'time_zones.dart';

/// Quick, spot-first evaluation. It creates a real backend plan (private pin
/// or catalogue site), asks the scheduler, and can retry as a nearby search.
class SpotEvaluationPage extends ConsumerStatefulWidget {
  const SpotEvaluationPage({
    super.key,
    required this.observerId,
    required this.initialLat,
    required this.initialLon,
    this.siteId,
    this.siteName,
  });

  final String observerId;
  final double initialLat;
  final double initialLon;
  final String? siteId;
  final String? siteName;

  @override
  ConsumerState<SpotEvaluationPage> createState() => _SpotEvaluationPageState();
}

class _SpotEvaluationPageState extends ConsumerState<SpotEvaluationPage> {
  final _timeZone = TextEditingController(text: 'Africa/Algiers');
  final _radius = TextEditingController(text: '75');
  late DateTime? _start = _defaultStart();
  late DateTime? _finish = _defaultFinish();
  final List<TargetDto> _targets = [];
  List<GearChoice> _gear = const [];
  bool _busy = false;
  String? _error;
  SavedPlanDto? _plan;
  ComparisonDto? _result;
  bool _usedNearby = false;

  DateTime? _defaultStart() {
    final now = instantInZone(DateTime.now().toUtc(), 'Africa/Algiers');
    final next = now.add(const Duration(hours: 2));
    return DateTime(next.year, next.month, next.day, next.hour);
  }

  DateTime? _defaultFinish() {
    final start = _defaultStart();
    return start?.add(const Duration(hours: 4));
  }

  @override
  void dispose() {
    _timeZone.dispose();
    _radius.dispose();
    super.dispose();
  }

  Future<void> _pickTarget() async {
    final target = await showDialog<TargetDto>(
      context: context,
      builder: (_) => const _SpotTargetDialog(),
    );
    if (target == null || !mounted) return;
    setState(() {
      if (!_targets.any((item) => item.id == target.id)) _targets.add(target);
    });
  }

  Future<void> _pickGear() async {
    final api = ref.read(liveApiProvider);
    try {
      final results = await Future.wait([
        api.equipmentPresets(),
        api.equipmentProfiles(widget.observerId),
      ]);
      final presets = results[0] as List<PresetDto>;
      final profiles = results[1] as List<EquipmentProfileDto>;
      if (!mounted) return;
      final choices = await showGearChoiceDialog(
        context,
        presets: presets,
        profiles: profiles,
        initial: _gear,
      );
      if (choices != null && choices.isNotEmpty) {
        setState(() => _gear = choices);
      }
    } on FeatureException catch (error) {
      if (mounted) showMessage(context, error.message);
    }
  }

  Future<void> _changePoint() async {
    final point = await LiveMapPickerPage.show(
      context,
      initialLat: widget.initialLat,
      initialLon: widget.initialLon,
      title: 'Choose observation point',
    );
    if (point == null || !mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => SpotEvaluationPage(
          observerId: widget.observerId,
          initialLat: point.lat,
          initialLon: point.lon,
        ),
      ),
    );
  }

  Future<void> _pickTime({required bool start}) async {
    final current = start ? _start : _finish;
    final value = await pickDateTime(
      context,
      current,
      timeZone: _timeZone.text.trim(),
    );
    if (value == null) return;
    setState(() {
      if (start) {
        _start = value;
      } else {
        _finish = value;
      }
    });
  }

  Json _planBody() {
    final timeZone = _timeZone.text.trim().isEmpty
        ? 'Africa/Algiers'
        : _timeZone.text.trim();
    final start = wallClockToUtc(_start!, timeZone);
    final finish = wallClockToUtc(_finish!, timeZone);
    return {
      'origin': {'lat': widget.initialLat, 'lon': widget.initialLon},
      'timeZone': timeZone,
      'earliestDepartureAt': start.toIso8601String(),
      'latestFinishAt': finish.toIso8601String(),
      'latestReturnAt': finish.add(const Duration(hours: 2)).toIso8601String(),
      'siteSelection': widget.siteId == null
          ? {
              'mode': 'privatePin',
              'name': widget.siteName ?? 'Spot evaluation',
              'lat': widget.initialLat,
              'lon': widget.initialLon,
            }
          : {'mode': 'fixed', 'siteId': widget.siteId},
      'gear': gearPayload(_gear),
      'targets': [
        for (final target in _targets)
          {
            'targetId': target.id,
            'technique': 'visual',
            'requiredMinutes': 20,
            'priority': 3,
            'mustSee': false,
          },
      ],
    };
  }

  Future<void> _evaluate() async {
    if (_busy) return;
    if (_targets.isEmpty) {
      setState(() => _error = 'Choose at least one target first.');
      return;
    }
    if (_gear.isEmpty) {
      setState(() => _error = 'Choose equipment first.');
      return;
    }
    if (_start == null || _finish == null || !_finish!.isAfter(_start!)) {
      setState(() => _error = 'Choose a valid observing window.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _result = null;
      _plan = null;
      _usedNearby = false;
    });
    final api = ref.read(liveApiProvider);
    try {
      var plan = await api.createPlan(widget.observerId, body: _planBody());
      var comparison = await _recommend(api, plan);

      if (comparison.options.isEmpty) {
        final radius = double.tryParse(_radius.text.trim()) ?? 75;
        plan = await api.patchPlan(widget.observerId, plan.id, {
          'expectedVersion': plan.inputVersion,
          'siteSelection': {'mode': 'nearby', 'radiusKm': radius.clamp(1, 500)},
        });
        comparison = await _recommend(api, plan);
        _usedNearby = true;
      }
      if (!mounted) return;
      setState(() {
        _plan = plan;
        _result = comparison;
      });
    } on FeatureException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<ComparisonDto> _recommend(LiveApi api, SavedPlanDto plan) =>
      api.recommend(widget.observerId, plan.id, {
        'expectedVersion': plan.inputVersion,
        'weather': 'organizer',
        'setupMinutes': 20,
        'packMinutes': 15,
        'candidateLimit': 3,
      });

  Future<void> _startTrip(ComparisonDto comparison, OptionDto option) async {
    if (_busy || option.id == null) return;
    setState(() => _busy = true);
    try {
      final trip = await ref
          .read(liveApiProvider)
          .startTrip(widget.observerId, comparison.plan.id, {
            'comparisonId': comparison.id,
            'optionId': option.id,
            'expectedVersion': comparison.plan.inputVersion,
          });
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) =>
              LiveTripPage(observerId: widget.observerId, tripId: trip.id!),
        ),
      );
    } on FeatureException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _refine() async {
    if (_plan == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            LivePlanPage(observerId: widget.observerId, planId: _plan!.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final timeZone = _timeZone.text.trim();
    return Scaffold(
      appBar: AppBar(title: const Text('Evaluate this spot')),
      body: SafeArea(
        child: PageBody(
          children: [
            Text(
              widget.siteName ?? 'Custom spot',
              style: Theme.of(context).textTheme.headlineLarge,
            ),
            const SizedBox(height: 4),
            Text(
              '${widget.initialLat.toStringAsFixed(5)}, '
              '${widget.initialLon.toStringAsFixed(5)}',
            ),
            const SizedBox(height: 12),
            const Text(
              'Choose what you want to observe and when. AstroGaze will test '
              'this spot with the backend scheduler and look for nearby '
              'alternatives if it does not fit.',
            ),
            const SizedBox(height: 18),
            Panel(
              child: Column(
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.location_on_outlined),
                    title: const Text('Observation point'),
                    subtitle: Text(widget.siteName ?? 'Private map point'),
                    trailing: TextButton(
                      onPressed: _changePoint,
                      child: const Text('Map'),
                    ),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.center_focus_strong),
                    title: Text(
                      _targets.isEmpty
                          ? 'Choose targets'
                          : '${_targets.length} target(s)',
                    ),
                    subtitle: _targets.isEmpty
                        ? null
                        : Text(
                            _targets.map((target) => target.name).join(' · '),
                          ),
                    trailing: const Icon(Icons.add),
                    onTap: _pickTarget,
                  ),
                  if (_targets.isNotEmpty)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final target in _targets)
                            InputChip(
                              label: Text(target.name),
                              onDeleted: () => setState(
                                () => _targets.removeWhere(
                                  (item) => item.id == target.id,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.build_outlined),
                    title: Text(
                      _gear.isEmpty
                          ? 'Choose equipment'
                          : _gear.map((item) => item.label).join(', '),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _pickGear,
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.schedule),
                    title: const Text('Observing from'),
                    subtitle: Text(
                      _start == null
                          ? 'Not set'
                          : '${liveWallDate(_start)} · $timeZone',
                    ),
                    trailing: const Icon(Icons.event),
                    onTap: () => _pickTime(start: true),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.schedule_outlined),
                    title: const Text('Observing until'),
                    subtitle: Text(
                      _finish == null ? 'Not set' : liveWallDate(_finish),
                    ),
                    trailing: const Icon(Icons.event),
                    onTap: () => _pickTime(start: false),
                  ),
                  TextField(
                    controller: _timeZone,
                    decoration: const InputDecoration(
                      labelText: 'IANA time zone',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _radius,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Nearby fallback radius (km)',
                    ),
                  ),
                ],
              ),
            ),
            if (_error case final error?) ...[
              const SizedBox(height: 12),
              Semantics(liveRegion: true, child: Text(error)),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _busy ? null : _evaluate,
              icon: const Icon(Icons.radar),
              label: Text(_busy ? 'Evaluating…' : 'Evaluate this spot'),
            ),
            if (_result case final result?) ...[
              const SizedBox(height: 22),
              _SpotResult(
                result: result,
                usedNearby: _usedNearby,
                busy: _busy,
                onStart: (option) => _startTrip(result, option),
                onRefine: _refine,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SpotResult extends StatelessWidget {
  const _SpotResult({
    required this.result,
    required this.usedNearby,
    required this.busy,
    required this.onStart,
    required this.onRefine,
  });

  final ComparisonDto result;
  final bool usedNearby;
  final bool busy;
  final ValueChanged<OptionDto> onStart;
  final VoidCallback onRefine;

  @override
  Widget build(BuildContext context) {
    final timeZone = result.plan.timeZone;
    final hasOptions = result.options.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(hasOptions ? 'Suitable options' : 'No suitable option'),
        if (usedNearby)
          const Text(
            'The selected point did not fit, so nearby sites were tested.',
          ),
        for (final reason in result.reasons) Text('• $reason'),
        if (!hasOptions)
          const Text(
            'Change the target, time, equipment, or radius and evaluate again.',
          ),
        for (final option in result.options)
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
                    if (option.rank != null)
                      LiveBadge(label: 'Rank ${option.rank}'),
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
                    Text('Return ${(route.durationSeconds! / 60).round()} min'),
                if (option.walkMinutes != null)
                  Text('Walk ${option.walkMinutes} min'),
                for (final warning in option.warnings) Text('⚠ $warning'),
                for (final reason in option.reasons) Text('• $reason'),
                const SizedBox(height: 8),
                Row(
                  children: [
                    FilledButton(
                      onPressed: busy ? null : () => onStart(option),
                      child: const Text('Start trip'),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: busy ? null : onRefine,
                      child: const Text('Refine as full plan'),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _SpotTargetDialog extends ConsumerStatefulWidget {
  const _SpotTargetDialog();

  @override
  ConsumerState<_SpotTargetDialog> createState() => _SpotTargetDialogState();
}

class _SpotTargetDialogState extends ConsumerState<_SpotTargetDialog> {
  final _query = TextEditingController();
  List<TargetDto>? _results;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final results = await ref
          .read(liveApiProvider)
          .targets(query: _query.text.trim(), limit: 30);
      if (mounted) setState(() => _results = results);
    } on FeatureException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Choose a target'),
    content: SizedBox(
      width: 420,
      height: 430,
      child: Column(
        children: [
          TextField(
            controller: _query,
            autofocus: true,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              labelText: 'Search catalogue',
              suffixIcon: IconButton(
                onPressed: _busy ? null : _search,
                icon: const Icon(Icons.search),
              ),
            ),
            onSubmitted: (_) => _search(),
          ),
          const SizedBox(height: 8),
          if (_error case final error?) Text(error),
          Expanded(
            child: _busy
                ? const Center(child: CircularProgressIndicator())
                : _results == null
                ? const Center(
                    child: Text('Search by target name or catalogue ID.'),
                  )
                : _results!.isEmpty
                ? const Center(child: Text('No matching targets.'))
                : ListView(
                    children: [
                      for (final target in _results!)
                        ListTile(
                          title: Text(target.name),
                          subtitle: Text(target.commonName ?? target.sourceId),
                          onTap: () => Navigator.pop(context, target),
                        ),
                    ],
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
