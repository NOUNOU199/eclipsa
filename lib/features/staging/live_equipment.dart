import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets.dart';
import '../../shared/providers.dart';
import '../../shared/repositories.dart';
import 'api_models.dart';
import 'live_api.dart';
import 'live_widgets.dart';

final equipmentProfilesProvider = FutureProvider.autoDispose
    .family<List<EquipmentProfileDto>, String>((ref, observerId) {
      final token = CancelToken();
      ref.onDispose(token.cancel);
      return ref.watch(liveApiProvider).equipmentProfiles(observerId);
    }, retry: serviceRetry);

const _instrumentTypes = [
  'nakedEye',
  'binoculars',
  'telescope',
  'camera',
  'other',
];

String gearSummary(GearDto gear) => [
  titleCase(gear.instrumentType),
  if (gear.apertureMm != null) '${gear.apertureMm!.toStringAsFixed(0)} mm',
  if (gear.focalLengthMm != null)
    '${gear.focalLengthMm!.toStringAsFixed(0)} mm focal',
  if (gear.mountType != null) gear.mountType!,
  if (gear.tracking == true) 'tracking',
  if (gear.setupMinutes != null) '${gear.setupMinutes} min setup',
].join(' · ');

typedef GearChoice = ({
  String kind,
  String id,
  String label,
  GearDto configuration,
});

String gearChoiceLabel(GearChoice choice) =>
    '${choice.label} · ${gearSummary(choice.configuration)}';

Json gearPayload(List<GearChoice> choices) {
  if (choices.length == 1) {
    final choice = choices.single;
    return {choice.kind: choice.id};
  }
  final primary = choices.first.configuration;
  final extras = [
    for (final choice in choices.skip(1))
      '${choice.label} (${titleCase(choice.configuration.instrumentType)})',
  ];
  return {
    'configuration': gearConfiguration((
      instrumentType: primary.instrumentType,
      apertureMm: primary.apertureMm,
      focalLengthMm: primary.focalLengthMm,
      mountType: primary.mountType,
      tracking: primary.tracking,
      slewSeconds: primary.slewSeconds,
      setupMinutes: primary.setupMinutes,
      windThresholdKmh: primary.windThresholdKmh,
      accessories: [...primary.accessories, ...extras],
    )),
  };
}

Future<List<GearChoice>?> showGearChoiceDialog(
  BuildContext context, {
  required List<PresetDto> presets,
  required List<EquipmentProfileDto> profiles,
  List<GearChoice> initial = const [],
}) => showDialog<List<GearChoice>>(
  context: context,
  builder: (_) =>
      _GearChoiceDialog(presets: presets, profiles: profiles, initial: initial),
);

class _GearChoiceDialog extends StatefulWidget {
  const _GearChoiceDialog({
    required this.presets,
    required this.profiles,
    required this.initial,
  });

  final List<PresetDto> presets;
  final List<EquipmentProfileDto> profiles;
  final List<GearChoice> initial;

  @override
  State<_GearChoiceDialog> createState() => _GearChoiceDialogState();
}

class _GearChoiceDialogState extends State<_GearChoiceDialog> {
  late final List<GearChoice> _selected = [...widget.initial];

  List<GearChoice> get _choices => [
    for (final profile in widget.profiles)
      (
        kind: 'profileId',
        id: profile.id,
        label: profile.name,
        configuration: profile.configuration,
      ),
    for (final preset in widget.presets)
      (
        kind: 'presetId',
        id: preset.id,
        label: preset.name,
        configuration: preset.configuration,
      ),
  ];

  bool _isSelected(GearChoice choice) =>
      _selected.any((item) => item.kind == choice.kind && item.id == choice.id);

  void _toggle(GearChoice choice) {
    setState(() {
      final index = _selected.indexWhere(
        (item) => item.kind == choice.kind && item.id == choice.id,
      );
      if (index >= 0) {
        _selected.removeAt(index);
      } else {
        _selected.add(choice);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final choices = _choices;
    return AlertDialog(
      title: const Text('Choose equipment'),
      content: SizedBox(
        width: 440,
        height: 460,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Select one or more setups. The first selection is the primary '
              'rig used for scheduling; additional choices are recorded as '
              'accessories.',
            ),
            const SizedBox(height: 10),
            Expanded(
              child: ListView(
                children: [
                  if (widget.profiles.isNotEmpty) ...[
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 4),
                      child: Text('Personal profiles'),
                    ),
                    for (final choice in choices.where(
                      (item) => item.kind == 'profileId',
                    ))
                      _tile(choice),
                  ],
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 4),
                    child: Text('Public presets'),
                  ),
                  for (final choice in choices.where(
                    (item) => item.kind == 'presetId',
                  ))
                    _tile(choice),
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
        FilledButton(
          onPressed: _selected.isEmpty
              ? null
              : () => Navigator.pop(context, List<GearChoice>.of(_selected)),
          child: Text('Use ${_selected.length} setup(s)'),
        ),
      ],
    );
  }

  Widget _tile(GearChoice choice) {
    final selected = _isSelected(choice);
    final primary =
        _selected.isNotEmpty &&
        _selected.first.kind == choice.kind &&
        _selected.first.id == choice.id;
    return CheckboxListTile(
      contentPadding: EdgeInsets.zero,
      value: selected,
      onChanged: (_) => _toggle(choice),
      title: Text(choice.label),
      subtitle: Text(gearSummary(choice.configuration)),
      secondary: primary ? const Chip(label: Text('Primary')) : null,
    );
  }
}

Json gearConfiguration(GearDto gear) => {
  'instrumentType': gear.instrumentType,
  if (gear.apertureMm != null) 'apertureMm': gear.apertureMm,
  if (gear.focalLengthMm != null) 'focalLengthMm': gear.focalLengthMm,
  if (gear.mountType != null) 'mountType': gear.mountType,
  if (gear.tracking != null) 'tracking': gear.tracking,
  if (gear.slewSeconds != null) 'slewSeconds': gear.slewSeconds,
  if (gear.setupMinutes != null) 'setupMinutes': gear.setupMinutes,
  if (gear.windThresholdKmh != null) 'windThresholdKmh': gear.windThresholdKmh,
  if (gear.accessories.isNotEmpty) 'accessories': gear.accessories,
};

class LiveEquipmentPage extends ConsumerWidget {
  const LiveEquipmentPage({super.key, required this.observerId});
  final String observerId;

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final input = await showDialog<({String name, GearDto gear})>(
      context: context,
      builder: (_) => const _GearDialog(title: 'New equipment profile'),
    );
    if (input == null) return;
    try {
      await ref.read(liveApiProvider).createEquipmentProfile(observerId, {
        'name': input.name,
        'configuration': gearConfiguration(input.gear),
      });
      ref.invalidate(equipmentProfilesProvider(observerId));
      if (context.mounted) showMessage(context, 'Equipment profile created.');
    } on FeatureException catch (error) {
      if (context.mounted) showMessage(context, error.message);
    }
  }

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    EquipmentProfileDto profile,
  ) async {
    final input = await showDialog<({String name, GearDto gear})>(
      context: context,
      builder: (_) => _GearDialog(
        title: 'Replace equipment profile',
        initialName: profile.name,
        initialGear: profile.configuration,
      ),
    );
    if (input == null) return;
    try {
      await ref
          .read(liveApiProvider)
          .replaceEquipmentProfile(observerId, profile.id, {
            'expectedVersion': profile.version,
            'name': input.name,
            'configuration': gearConfiguration(input.gear),
          });
      ref.invalidate(equipmentProfilesProvider(observerId));
      if (context.mounted) showMessage(context, 'Equipment profile replaced.');
    } on FeatureException catch (error) {
      if (context.mounted) {
        showMessage(
          context,
          error.statusCode == 409
              ? 'This profile changed on another device. Reload and try again.'
              : error.message,
        );
        if (error.statusCode == 409) {
          ref.invalidate(equipmentProfilesProvider(observerId));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profiles = ref.watch(equipmentProfilesProvider(observerId));
    return Scaffold(
      appBar: AppBar(
        title: const Text('Equipment profiles'),
        actions: [
          IconButton(
            tooltip: 'Refresh equipment',
            onPressed: () =>
                ref.invalidate(equipmentProfilesProvider(observerId)),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: LiveAsync(
          value: profiles,
          retry: () => ref.invalidate(equipmentProfilesProvider(observerId)),
          loadingLabel: 'Loading your equipment…',
          builder: (items) => LivePage(
            children: [
              Text(
                'Personal equipment profiles are stored by the backend and can be selected when a plan requests a comparison.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () => _create(context, ref),
                icon: const Icon(Icons.add),
                label: const Text('New profile'),
              ),
              const SizedBox(height: 16),
              if (items.isEmpty)
                const EmptyPanel(
                  title: 'No equipment profiles',
                  description:
                      'Create a profile from scratch, or start a plan with a public preset.',
                )
              else
                for (final profile in items)
                  Panel(
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(profile.name),
                      subtitle: Text(
                        '${gearSummary(profile.configuration)} · version ${profile.version}',
                      ),
                      trailing: IconButton(
                        tooltip: 'Replace profile',
                        onPressed: () => _edit(context, ref, profile),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GearDialog extends StatefulWidget {
  const _GearDialog({required this.title, this.initialName, this.initialGear});

  final String title;
  final String? initialName;
  final GearDto? initialGear;

  @override
  State<_GearDialog> createState() => _GearDialogState();
}

class _GearDialogState extends State<_GearDialog> {
  late final TextEditingController _name = TextEditingController(
    text: widget.initialName ?? '',
  );
  late final TextEditingController _aperture = TextEditingController(
    text: widget.initialGear?.apertureMm?.toStringAsFixed(0) ?? '',
  );
  late final TextEditingController _focal = TextEditingController(
    text: widget.initialGear?.focalLengthMm?.toStringAsFixed(0) ?? '',
  );
  late final TextEditingController _mount = TextEditingController(
    text: widget.initialGear?.mountType ?? '',
  );
  late final TextEditingController _setup = TextEditingController(
    text: widget.initialGear?.setupMinutes?.toString() ?? '',
  );
  late String _instrument = widget.initialGear?.instrumentType ?? 'telescope';
  late bool _tracking =
      widget.initialGear?.tracking ?? _instrument == 'telescope';
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _aperture.dispose();
    _focal.dispose();
    _mount.dispose();
    _setup.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Enter a profile name.');
      return;
    }
    Navigator.pop(context, (
      name: name,
      gear: (
        instrumentType: _instrument,
        apertureMm: double.tryParse(_aperture.text.trim()),
        focalLengthMm: double.tryParse(_focal.text.trim()),
        mountType: _mount.text.trim().isEmpty ? null : _mount.text.trim(),
        tracking: _tracking,
        slewSeconds: widget.initialGear?.slewSeconds,
        setupMinutes: int.tryParse(_setup.text.trim()),
        windThresholdKmh: widget.initialGear?.windThresholdKmh,
        accessories: widget.initialGear?.accessories ?? const [],
      ),
    ));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Profile name'),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: _instrument,
            decoration: const InputDecoration(labelText: 'Instrument type'),
            items: [
              for (final type in _instrumentTypes)
                DropdownMenuItem(value: type, child: Text(titleCase(type))),
            ],
            onChanged: (value) =>
                setState(() => _instrument = value ?? _instrument),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _aperture,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Aperture mm'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _focal,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Focal mm'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _mount,
            decoration: const InputDecoration(labelText: 'Mount type'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _setup,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Setup minutes'),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Tracking mount'),
            value: _tracking,
            onChanged: (value) => setState(() => _tracking = value),
          ),
          if (_error case final error?)
            Text(
              error,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(onPressed: _submit, child: const Text('Save')),
    ],
  );
}
