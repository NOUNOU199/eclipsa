import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets.dart';
import '../../shared/models.dart';
import '../../shared/availability.dart';
import '../../shared/providers.dart';
import '../explore/catalog_page.dart';
import 'plan_widgets.dart';

class RequirementFields extends StatelessWidget {
  const RequirementFields({
    super.key,
    required this.value,
    required this.update,
  });
  final ObservationRequirements value;
  final ValueChanged<ObservationRequirements Function(ObservationRequirements)>
  update;

  Future<void> _date(BuildContext context) async {
    final date = await showDatePicker(
      context: context,
      initialDate: value.start,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (date == null || !context.mounted) return;
    final start = DateTime(
      date.year,
      date.month,
      date.day,
      value.start.hour,
      value.start.minute,
    );
    update(
      (current) => current.copyWith(
        start: start,
        end: start.add(current.end.difference(current.start)),
        returnDeadline: current.returnDeadline?.add(
          start.difference(current.start),
        ),
      ),
    );
  }

  Future<void> _time(BuildContext context, {required bool end}) async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(end ? value.end : value.start),
    );
    if (time == null || !context.mounted) return;
    final date = value.start;
    final changed = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    final start = end ? value.start : changed;
    var finish = end
        ? changed
        : DateTime(
            start.year,
            start.month,
            start.day,
            value.end.hour,
            value.end.minute,
          );
    if (!finish.isAfter(start)) {
      finish = DateTime(
        finish.year,
        finish.month,
        finish.day + 1,
        finish.hour,
        finish.minute,
      );
    }
    update((current) => current.copyWith(start: start, end: finish));
  }

  Future<void> _deadline(BuildContext context) async {
    final firstDay = DateTime(
      value.start.year,
      value.start.month,
      value.start.day,
    );
    final suggested = value.returnDeadline ?? value.end;
    final date = await showDatePicker(
      context: context,
      initialDate: suggested.isBefore(firstDay) ? firstDay : suggested,
      firstDate: firstDay,
      lastDate: DateTime(2101),
    );
    if (date == null || !context.mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(value.returnDeadline ?? value.end),
    );
    if (time == null || !context.mounted) return;
    update(
      (current) => current.copyWith(
        returnDeadline: DateTime(
          date.year,
          date.month,
          date.day,
          time.hour,
          time.minute,
        ),
      ),
    );
  }

  void _updateDuration(
    ObservationRequirements Function(ObservationRequirements) adjust,
  ) {
    update((current) {
      final next = adjust(current);
      return next.availability == AvailabilityMode.now
          ? selectAvailability(next, AvailabilityMode.now, current.start)
          : next;
    });
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TextFormField(
        initialValue: value.name,
        decoration: const InputDecoration(
          labelText: 'Mission name',
          hintText: 'e.g. Orion after dusk',
        ),
        textCapitalization: TextCapitalization.sentences,
        onChanged: (name) => update((current) => current.copyWith(name: name)),
        validator: (name) => name == null || name.trim().isEmpty
            ? 'Enter a mission name.'
            : null,
      ),
      const SizedBox(height: 13),
      const SectionHeading('Observation location'),
      Panel(
        padding: EdgeInsets.zero,
        child: ListTile(
          leading: const Icon(Icons.location_on_outlined),
          title: const Text('Select on map'),
          subtitle: Text(
            value.origin?.label ?? 'Tap any point or search demo locations',
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () async {
            final point = await context.push<Coordinates>('/pick-location');
            if (point != null && context.mounted) {
              update((current) => current.copyWith(origin: point));
            }
          },
        ),
      ),
      const SizedBox(height: 9),
      OutlinedButton(
        onPressed: () async {
          final point = await showDialog<Coordinates>(
            context: context,
            builder: (_) => _CoordinateDialog(value.origin),
          );
          if (point != null && context.mounted) {
            update((current) => current.copyWith(origin: point));
          }
        },
        child: const Text('Enter coordinates'),
      ),
      const SizedBox(height: 12),
      DropdownButtonFormField<AvailabilityMode>(
        initialValue: value.availability,
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'When can you observe?'),
        items: const [
          DropdownMenuItem(
            value: AvailabilityMode.now,
            child: Text('Observe now'),
          ),
          DropdownMenuItem(
            value: AvailabilityMode.fixed,
            child: Text('Fixed time window'),
          ),
          DropdownMenuItem(
            value: AvailabilityMode.flexible,
            child: Text('Flexible hours'),
          ),
          DropdownMenuItem(
            value: AvailabilityMode.allNight,
            child: Text('All night'),
          ),
        ],
        onChanged: (mode) {
          if (mode != null) {
            update(
              (current) => selectAvailability(current, mode, DateTime.now()),
            );
          }
        },
      ),
      const SizedBox(height: 12),
      Panel(
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            ListTile(
              title: Text(
                value.availability == AvailabilityMode.now
                    ? 'Observing now'
                    : 'Observation date',
              ),
              subtitle: Text(dateLabel(context, value.start)),
              leading: const Icon(Icons.calendar_today_outlined),
              trailing: value.availability == AvailabilityMode.now
                  ? null
                  : const Icon(Icons.edit_outlined),
              onTap: value.availability == AvailabilityMode.now
                  ? null
                  : () => _date(context),
            ),
            const Divider(height: 1),
            Row(
              children: [
                Expanded(
                  child: ListTile(
                    title: const Text('Starts'),
                    subtitle: Text(timeLabel(context, value.start)),
                    onTap:
                        value.availability == AvailabilityMode.fixed ||
                            value.availability == AvailabilityMode.flexible
                        ? () => _time(context, end: false)
                        : null,
                  ),
                ),
                Expanded(
                  child: ListTile(
                    title: const Text('Ends'),
                    subtitle: Text(
                      '${timeLabel(context, value.end)}${value.end.day != value.start.day ? ' +1 day' : ''}',
                    ),
                    onTap:
                        value.availability == AvailabilityMode.fixed ||
                            value.availability == AvailabilityMode.flexible
                        ? () => _time(context, end: true)
                        : null,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      if (value.availability == AvailabilityMode.flexible ||
          value.availability == AvailabilityMode.allNight)
        Padding(
          padding: const EdgeInsets.only(top: 7),
          child: Text(
            value.availability == AvailabilityMode.allNight
                ? 'All-night availability covers 19:00 to 07:00. Astronomical darkness is listed separately.'
                : 'Set the widest window you can make. Your scheduled session can start anywhere within it.',
          ),
        ),
      const SizedBox(height: 13),
      TextFormField(
        initialValue: value.minutes == 0 ? '' : '${value.minutes}',
        decoration: const InputDecoration(
          labelText: 'Observation duration (min)',
        ),
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        validator: (text) {
          final minutes = int.tryParse(text ?? '') ?? 0;
          if (minutes <= 0) return 'Enter a positive duration.';
          if (minutes > value.availableMinutes) {
            return 'Duration does not fit after setup and before your deadline.';
          }
          return null;
        },
        onChanged: (text) => _updateDuration(
          (current) => current.copyWith(minutes: int.tryParse(text) ?? 0),
        ),
      ),
      const SizedBox(height: 13),
      DropdownButtonFormField<ObservationMode>(
        initialValue: value.mode,
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'Observation mode'),
        items: [
          for (final mode in ObservationMode.values)
            DropdownMenuItem(value: mode, child: Text(namedEnum(mode))),
        ],
        onChanged: (mode) {
          if (mode != null) update((current) => current.copyWith(mode: mode));
        },
      ),
      ExpansionTile(
        tilePadding: EdgeInsets.zero,
        title: const Text('Setup and return deadline'),
        subtitle: const Text('Optional'),
        children: [
          TextFormField(
            initialValue: value.setupMinutes > 0 ? '${value.setupMinutes}' : '',
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(3),
            ],
            decoration: const InputDecoration(labelText: 'Setup time (min)'),
            onChanged: (text) => _updateDuration(
              (current) =>
                  current.copyWith(setupMinutes: int.tryParse(text) ?? 0),
            ),
          ),
          ListTile(
            title: const Text('Return by'),
            subtitle: Text(
              value.returnDeadline == null
                  ? 'No deadline'
                  : '${dateLabel(context, value.returnDeadline!)} · ${timeLabel(context, value.returnDeadline!)}',
            ),
            onTap: () => _deadline(context),
            trailing: value.returnDeadline == null
                ? const Icon(Icons.schedule)
                : IconButton(
                    tooltip: 'Remove return deadline',
                    icon: const Icon(Icons.close),
                    onPressed: () => update(
                      (current) => current.copyWith(returnDeadline: null),
                    ),
                  ),
          ),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Travel time requires a routing source. Leave time to return when choosing your window.',
            ),
          ),
        ],
      ),
    ],
  );
}

class _CoordinateDialog extends StatefulWidget {
  const _CoordinateDialog(this.point);
  final Coordinates? point;
  @override
  State<_CoordinateDialog> createState() => _CoordinateDialogState();
}

class _CoordinateDialogState extends State<_CoordinateDialog> {
  final key = GlobalKey<FormState>();
  late String latitude = widget.point?.latitude.toString() ?? '';
  late String longitude = widget.point?.longitude.toString() ?? '';

  String? validate(String? input, int limit) {
    final number = double.tryParse(input?.trim() ?? '');
    return number == null || !number.isFinite || number.abs() > limit
        ? 'Enter a value from −$limit to $limit.'
        : null;
  }

  @override
  Widget build(BuildContext context) {
    const keyboard = TextInputType.numberWithOptions(
      decimal: true,
      signed: true,
    );
    return AlertDialog(
      title: const Text('Observation coordinates'),
      content: Form(
        key: key,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              initialValue: latitude,
              keyboardType: keyboard,
              decoration: const InputDecoration(labelText: 'Latitude'),
              validator: (text) => validate(text, 90),
              onChanged: (text) => latitude = text,
            ),
            const SizedBox(height: 12),
            TextFormField(
              initialValue: longitude,
              keyboardType: keyboard,
              decoration: const InputDecoration(labelText: 'Longitude'),
              validator: (text) => validate(text, 180),
              onChanged: (text) => longitude = text,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (key.currentState!.validate()) {
              Navigator.pop(
                context,
                Coordinates(double.parse(latitude), double.parse(longitude)),
              );
            }
          },
          child: const Text('Use coordinates'),
        ),
      ],
    );
  }
}

class TargetFields extends ConsumerStatefulWidget {
  const TargetFields({super.key, required this.targets, required this.update});
  final List<TargetRequest> targets;
  final ValueChanged<List<TargetRequest>> update;
  @override
  ConsumerState<TargetFields> createState() => _TargetFieldsState();
}

class _TargetFieldsState extends ConsumerState<TargetFields> {
  String query = '';
  TargetKind? kind;
  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(catalogProvider);
    final targets = widget.targets;
    final matches = catalog
        .where(
          (item) =>
              (kind == null || kind == item.kind) &&
              '${item.name} ${item.id} ${item.constellation}'
                  .toLowerCase()
                  .contains(query),
        )
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          onChanged: (text) =>
              setState(() => query = text.trim().toLowerCase()),
          decoration: const InputDecoration(
            labelText: 'Search names or catalog IDs',
            prefixIcon: Icon(Icons.search),
          ),
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<TargetKind>(
          initialValue: kind,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Target category'),
          items: [
            const DropdownMenuItem(child: Text('All targets')),
            for (final item in TargetKind.values)
              DropdownMenuItem(value: item, child: Text(targetKindLabel(item))),
          ],
          onChanged: (value) => setState(() => kind = value),
        ),
        const SectionHeading('Catalog'),
        Panel(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (final target in matches)
                CheckboxListTile(
                  title: Text(target.name),
                  secondary: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: SizedBox.square(
                      dimension: 39,
                      child: AstroImage(target.image),
                    ),
                  ),
                  subtitle: Text(
                    '${target.id} · ${targetKindLabel(target.kind)}',
                  ),
                  value: targets.any((choice) => choice.targetId == target.id),
                  onChanged: (checked) => widget.update([
                    ...targets.where((choice) => choice.targetId != target.id),
                    if (checked == true) TargetRequest(targetId: target.id),
                  ]),
                ),
              if (matches.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(15),
                  child: Text('No matching targets.'),
                ),
            ],
          ),
        ),
        SectionHeading('Selected targets (${targets.length})'),
        if (targets.isEmpty)
          const Text('Select at least one target to continue.'),
        for (final choice in targets)
          Padding(
            key: ValueKey(choice.targetId),
            padding: const EdgeInsets.only(bottom: 9),
            child: Panel(
              padding: EdgeInsets.zero,
              child: ListTile(
                title: Text(
                  catalog
                          .where((item) => item.id == choice.targetId)
                          .firstOrNull
                          ?.name ??
                      choice.targetId,
                ),
                subtitle: Text(
                  '${namedEnum(choice.priority)} priority · ${choice.minutes} min${choice.mustSee ? ' · Must see' : ''}${choice.preferences.isEmpty ? '' : '\n${choice.preferences}'}',
                ),
                trailing: IconButton(
                  tooltip: 'Remove ${choice.targetId}',
                  icon: const Icon(Icons.close),
                  onPressed: () => widget.update(
                    targets
                        .where((item) => item.targetId != choice.targetId)
                        .toList(),
                  ),
                ),
                onTap: () async {
                  final edited = await showModalBottomSheet<TargetRequest>(
                    isScrollControlled: true,
                    context: context,
                    builder: (_) => _TargetOptions(choice),
                  );
                  if (edited != null && mounted) {
                    widget.update([
                      for (final item in widget.targets)
                        item.targetId == choice.targetId ? edited : item,
                    ]);
                  }
                },
              ),
            ),
          ),
      ],
    );
  }
}

class _TargetOptions extends StatefulWidget {
  const _TargetOptions(this.initial);
  final TargetRequest initial;
  @override
  State<_TargetOptions> createState() => _TargetOptionsState();
}

class _TargetOptionsState extends State<_TargetOptions> {
  final key = GlobalKey<FormState>();
  late TargetRequest value = widget.initial;
  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        22,
        0,
        22,
        22 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Form(
        key: key,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Target preferences',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<Priority>(
              initialValue: value.priority,
              decoration: const InputDecoration(labelText: 'Priority'),
              items: [
                for (final choice in Priority.values)
                  DropdownMenuItem(
                    value: choice,
                    child: Text(namedEnum(choice)),
                  ),
              ],
              onChanged: (priority) {
                if (priority != null) {
                  value = value.copyWith(priority: priority);
                }
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              initialValue: '${value.minutes}',
              decoration: const InputDecoration(
                labelText: 'Target duration (min)',
              ),
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              validator: (text) => (int.tryParse(text ?? '') ?? 0) <= 0
                  ? 'Enter a positive duration.'
                  : null,
              onChanged: (text) =>
                  value = value.copyWith(minutes: int.tryParse(text) ?? 0),
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Must-see target'),
              subtitle: const Text('Flag plans that cannot fit this target.'),
              value: value.mustSee,
              onChanged: (enabled) =>
                  setState(() => value = value.copyWith(mustSee: enabled)),
            ),
            TextFormField(
              initialValue: value.preferences,
              decoration: const InputDecoration(
                labelText: 'Observing preferences',
              ),
              onChanged: (text) => value = value.copyWith(preferences: text),
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: () {
                if (key.currentState!.validate()) Navigator.pop(context, value);
              },
              child: const Text('Save target preferences'),
            ),
          ],
        ),
      ),
    ),
  );
}

class EquipmentFields extends ConsumerWidget {
  const EquipmentFields({super.key, required this.value, required this.update});
  final EquipmentProfile? value;
  final ValueChanged<EquipmentProfile?> update;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workspace = ref.watch(workspaceProvider).requireValue;
    final fromSavedProfile = workspace.profiles.any((item) => item == value);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RadioGroup<String>(
          groupValue: fromSavedProfile
              ? value?.id
              : (value == null ? '' : 'custom'),
          onChanged: (id) {
            if (id == '') update(null);
            if (id == 'custom') {
              update(
                EquipmentProfile(
                  id: 'custom',
                  name: 'Mission setup',
                  items: value?.items ?? [],
                ),
              );
            }
            for (final profile in workspace.profiles.where(
              (item) => item.id == id,
            )) {
              update(profile);
            }
          },
          child: Column(
            children: [
              const RadioListTile(
                value: '',
                title: Text('No equipment profile'),
                subtitle: Text('Naked-eye observing or decide later'),
              ),
              for (final profile in workspace.profiles)
                RadioListTile(
                  value: profile.id,
                  title: Text(profile.name),
                  subtitle: Text('${profile.items.length} items'),
                ),
              const RadioListTile(
                value: 'custom',
                title: Text('Configure this mission'),
              ),
            ],
          ),
        ),
        if (value case EquipmentProfile(id: 'custom', :final items)) ...[
          for (final item in workspace.equipment)
            CheckboxListTile(
              value: items.any((entry) => entry.id == item.id),
              title: Text(item.name),
              subtitle: Text(namedEnum(item.kind)),
              onChanged: (selected) => update(
                value!.copyWith(
                  items: [
                    ...items.where((entry) => entry.id != item.id),
                    if (selected == true) item,
                  ],
                ),
              ),
            ),
          OutlinedButton.icon(
            onPressed: () async {
              final entry = await context.push<EquipmentCatalogEntry>(
                '/gear-catalog',
              );
              if (entry == null || !context.mounted) return;
              final gear = Equipment(
                id: 'catalog-${entry.id}',
                catalogId: entry.id,
                name: '${entry.maker} ${entry.model}',
                kind: entry.kind,
                specifications: entry.specifications,
              );
              update(
                value!.copyWith(
                  items: [...items.where((item) => item.id != gear.id), gear],
                ),
              );
            },
            icon: const Icon(Icons.search),
            label: const Text('Choose from equipment catalog'),
          ),
          for (final item in items.where(
            (item) => !workspace.equipment.any((saved) => saved.id == item.id),
          ))
            ListTile(
              title: Text(item.name),
              subtitle: Text(namedEnum(item.kind)),
              trailing: IconButton(
                tooltip: 'Remove ${item.name}',
                icon: const Icon(Icons.close),
                onPressed: () => update(
                  value!.copyWith(
                    items: items.where((gear) => gear.id != item.id).toList(),
                  ),
                ),
              ),
            ),
          OutlinedButton.icon(
            onPressed: () => context.push('/equipment'),
            icon: const Icon(Icons.add),
            label: const Text('Manage equipment inventory'),
          ),
        ],
        if (value != null && value!.items.isNotEmpty) ...[
          const SectionHeading('Selected setup'),
          Text(value!.items.map((item) => item.name).join(' · ')),
        ],
      ],
    );
  }
}

class ConstraintFields extends ConsumerWidget {
  const ConstraintFields({
    super.key,
    required this.value,
    required this.update,
  });
  final ObservationRequirements value;
  final ValueChanged<ObservationRequirements> update;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final imperial = ref
        .watch(workspaceProvider)
        .requireValue
        .settings
        .imperial;
    final conversion = imperial ? 1.609344 : 1.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<LocationMode>(
          initialValue: value.locationMode,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Location evaluation mode',
          ),
          items: const [
            DropdownMenuItem(
              value: LocationMode.exact,
              child: Text('Observe here'),
            ),
            DropdownMenuItem(
              value: LocationMode.alternatives,
              child: Text('Find a better location'),
            ),
          ],
          onChanged: (mode) {
            if (mode != null) update(value.copyWith(locationMode: mode));
          },
        ),
        const SizedBox(height: 12),
        TextFormField(
          initialValue: value.maxTravelKm == null
              ? ''
              : (value.maxTravelKm! / conversion).toStringAsFixed(1),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: 'Maximum travel distance (${imperial ? 'mi' : 'km'})',
          ),
          validator: (text) {
            if (text == null || text.trim().isEmpty) return null;
            final distance = double.tryParse(text);
            return distance == null || !distance.isFinite || distance < 0
                ? 'Enter a non-negative distance.'
                : null;
          },
          onChanged: (text) {
            final distance = double.tryParse(text);
            update(
              value.copyWith(
                maxTravelKm:
                    distance != null && distance.isFinite && distance >= 0
                    ? distance * conversion
                    : null,
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        TextFormField(
          initialValue: value.skyPreferences,
          decoration: const InputDecoration(
            labelText: 'Preferred sky conditions',
          ),
          onChanged: (text) => update(value.copyWith(skyPreferences: text)),
        ),
        const SizedBox(height: 12),
        TextFormField(
          initialValue: value.equipmentRestrictions,
          decoration: const InputDecoration(
            labelText: 'Equipment restrictions',
          ),
          onChanged: (text) =>
              update(value.copyWith(equipmentRestrictions: text)),
        ),
        const SizedBox(height: 12),
        TextFormField(
          initialValue: value.accessibility,
          decoration: const InputDecoration(
            labelText: 'Accessibility preferences',
          ),
          onChanged: (text) => update(value.copyWith(accessibility: text)),
        ),
        const SizedBox(height: 12),
        Text(
          'Observation duration · ${value.minutes} minutes within a ${math.max(0, value.availableMinutes)}-minute window',
        ),
      ],
    );
  }
}

class EvaluationFields extends StatelessWidget {
  const EvaluationFields({
    super.key,
    required this.value,
    required this.selected,
    required this.select,
    required this.retry,
    required this.editStep,
  });
  final VoidCallback? Function(int) editStep;
  final AsyncValue<LocationRecommendation> value;
  final CandidateLocation? selected;
  final ValueChanged<CandidateLocation> select;
  final VoidCallback retry;

  @override
  Widget build(BuildContext context) => value.when(
    loading: () => const LoadingPanel(
      label: 'Preparing a sample schedule for each candidate…',
    ),
    error: (error, _) => ErrorPanel(error, retry: retry),
    data: (result) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Origin · ${result.origin.label}'),
        const SizedBox(height: 7),
        const StatusLabel('Demo evaluation', icon: Icons.science_outlined),
        const SizedBox(height: 12),
        if (result.candidates.isEmpty)
          const EmptyPanel(
            title: 'No suitable demo locations',
            description:
                'Try Observe here, or use the Algiers marker to see the alternative-location fixture.',
          ),
        if (result.candidates.isEmpty ||
            result.candidates.any(
              (item) =>
                  item.assessment?.status != AssessmentStatus.suitable ||
                  item.assessment!.affectedTargetIds.isNotEmpty,
            )) ...[
          Wrap(
            spacing: 5,
            children: [
              TextButton(
                onPressed: editStep(0),
                child: const Text('Edit availability'),
              ),
              TextButton(
                onPressed: editStep(1),
                child: const Text('Edit targets'),
              ),
              TextButton(
                onPressed: editStep(2),
                child: const Text('Edit equipment'),
              ),
              TextButton(
                onPressed: editStep(3),
                child: const Text('Change location mode'),
              ),
            ],
          ),
        ],
        for (final candidate in result.candidates)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: CandidateCard(
              candidate,
              selected: candidate == selected,
              onSelect: () => select(candidate),
            ),
          ),
      ],
    ),
  );
}
