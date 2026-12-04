import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets.dart';
import '../../shared/models.dart';
import '../../shared/providers.dart';
import '../ai_copilot/copilot.dart';

class EquipmentPage extends ConsumerWidget {
  const EquipmentPage({super.key});

  Future<void> _apply(
    BuildContext context,
    WidgetRef ref,
    Future<void> operation,
  ) async {
    try {
      await ref.read(workspaceProvider.notifier).apply(operation);
    } catch (_) {
      if (context.mounted) {
        showMessage(context, 'Could not save equipment changes. Try again.');
      }
    }
  }

  Future<void> _editItem(
    BuildContext context,
    WidgetRef ref, [
    Equipment? item,
  ]) async {
    final result = await showDialog<Equipment>(
      context: context,
      builder: (_) => _ItemDialog(item),
    );
    if (result == null || !context.mounted) return;
    await _apply(
      context,
      ref,
      ref.read(equipmentRepositoryProvider).saveEquipment(result),
    );
  }

  Future<void> _browse(BuildContext context, WidgetRef ref) async {
    final entry = await context.push<EquipmentCatalogEntry>('/gear-catalog');
    if (entry == null || !context.mounted) return;
    await _editItem(
      context,
      ref,
      Equipment(
        id: 'gear-${DateTime.now().microsecondsSinceEpoch}',
        name: '${entry.maker} ${entry.model}',
        kind: entry.kind,
        catalogId: entry.id,
        specifications: entry.specifications,
      ),
    );
  }

  Future<void> _editProfile(
    BuildContext context,
    WidgetRef ref,
    List<Equipment> items, [
    EquipmentProfile? profile,
  ]) async {
    final result = await showDialog<EquipmentProfile>(
      context: context,
      builder: (_) => _ProfileDialog(profile, items),
    );
    if (result == null || !context.mounted) return;
    await _apply(
      context,
      ref,
      ref.read(equipmentRepositoryProvider).saveProfile(result),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workspace = ref.watch(workspaceProvider).requireValue;
    return Scaffold(
      appBar: AppBar(
        title: const Text('My equipment'),
        actions: [
          IconButton(
            tooltip: 'Ask Copilot',
            onPressed: () =>
                openCopilot(context, const CopilotContext('Equipment')),
            icon: const Icon(Icons.auto_awesome_outlined),
          ),
        ],
      ),
      body: PageBody(
        children: [
          Text(
            'Equipment locker',
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          const SizedBox(height: 8),
          const Text(
            'Save your gear and combine it into reusable mission setups.',
          ),
          SectionHeading(
            'Equipment profiles',
            action: 'New profile',
            onAction: () => _editProfile(context, ref, workspace.equipment),
          ),
          if (workspace.profiles.isEmpty)
            const EmptyPanel(
              title: 'No equipment profiles',
              description: 'Create a setup from your equipment inventory.',
            ),
          for (final profile in workspace.profiles)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.inventory_2_outlined),
              title: Text(profile.name),
              subtitle: Text(
                profile.items.map((item) => item.name).join(' · '),
              ),
              onTap: () =>
                  _editProfile(context, ref, workspace.equipment, profile),
              trailing: IconButton(
                tooltip: 'Delete profile',
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  final okay = await confirmAction(
                    context,
                    title: 'Delete equipment profile?',
                    description: profile.name,
                    action: 'Delete profile',
                  );
                  if (okay && context.mounted) {
                    await _apply(
                      context,
                      ref,
                      ref
                          .read(equipmentRepositoryProvider)
                          .deleteProfile(profile.id),
                    );
                  }
                },
              ),
            ),
          OutlinedButton.icon(
            onPressed: () => _browse(context, ref),
            icon: const Icon(Icons.search),
            label: const Text('Browse equipment catalog'),
          ),
          SectionHeading(
            'Inventory',
            action: 'Add custom gear',
            onAction: () => _editItem(context, ref),
          ),
          if (workspace.equipment.isEmpty)
            const EmptyPanel(
              title: 'No gear saved',
              description:
                  'Add a telescope, camera or other observing accessory.',
            ),
          for (final item in workspace.equipment)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.build_outlined),
              title: Text(item.name),
              subtitle: Text(
                '${namedEnum(item.kind)}${item.optional ? ' · Optional' : ''}',
              ),
              onTap: () => _editItem(context, ref, item),
              trailing: IconButton(
                tooltip: 'Delete gear',
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  final okay = await confirmAction(
                    context,
                    title: 'Delete gear?',
                    description:
                        '${item.name} will be removed from the inventory and reusable equipment profiles.',
                    action: 'Delete gear',
                  );
                  if (okay && context.mounted) {
                    await _apply(
                      context,
                      ref,
                      ref
                          .read(equipmentRepositoryProvider)
                          .deleteEquipment(item.id),
                    );
                  }
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _ItemDialog extends StatefulWidget {
  const _ItemDialog(this.initial);
  final Equipment? initial;
  @override
  State<_ItemDialog> createState() => _ItemDialogState();
}

class _ItemDialogState extends State<_ItemDialog> {
  final key = GlobalKey<FormState>();
  late String name = widget.initial?.name ?? '';
  late EquipmentKind kind = widget.initial?.kind ?? EquipmentKind.telescope;
  late bool optional = widget.initial?.optional ?? false;
  late String specificationText =
      (widget.initial?.specifications ?? const <String, String>{}).entries
          .map((field) => '${field.key}: ${field.value}')
          .join('\n');

  Map<String, String> get specifications => {
    for (final line in specificationText.split('\n'))
      if (line.indexOf(':') > 0)
        line.substring(0, line.indexOf(':')).trim(): line
            .substring(line.indexOf(':') + 1)
            .trim(),
  };
  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text(widget.initial == null ? 'Add equipment' : 'Edit equipment'),
    content: Form(
      key: key,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextFormField(
            initialValue: name,
            decoration: const InputDecoration(labelText: 'Equipment name'),
            validator: (value) =>
                value == null || value.trim().isEmpty ? 'Enter a name.' : null,
            onChanged: (value) => name = value.trim(),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<EquipmentKind>(
            initialValue: kind,
            decoration: const InputDecoration(labelText: 'Type'),
            isExpanded: true,
            items: [
              for (final entry in EquipmentKind.values)
                DropdownMenuItem(value: entry, child: Text(namedEnum(entry))),
            ],
            onChanged: (entry) {
              if (entry != null) setState(() => kind = entry);
            },
          ),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: const Text('Specifications'),
            subtitle: const Text('Optional'),
            children: [
              TextFormField(
                initialValue: specificationText,
                minLines: 2,
                maxLines: 6,
                decoration: const InputDecoration(
                  labelText: 'One specification per line',
                  hintText: 'Aperture: 80 mm',
                ),
                onChanged: (text) => specificationText = text,
                validator: (text) =>
                    (text ?? '')
                        .split('\n')
                        .any(
                          (line) =>
                              line.trim().isNotEmpty && line.indexOf(':') <= 0,
                        )
                    ? 'Use a name and value separated by a colon.'
                    : null,
              ),
            ],
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Optional on checklists'),
            value: optional,
            onChanged: (value) => setState(() => optional = value ?? false),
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
          if (!key.currentState!.validate()) return;
          Navigator.pop(
            context,
            Equipment(
              id:
                  widget.initial?.id ??
                  'gear-${DateTime.now().microsecondsSinceEpoch}',
              name: name,
              kind: kind,
              optional: optional,
              catalogId: widget.initial?.catalogId,
              specifications: specifications,
            ),
          );
        },
        child: const Text('Save gear'),
      ),
    ],
  );
}

class _ProfileDialog extends StatefulWidget {
  const _ProfileDialog(this.initial, this.inventory);
  final EquipmentProfile? initial;
  final List<Equipment> inventory;
  @override
  State<_ProfileDialog> createState() => _ProfileDialogState();
}

class _ProfileDialogState extends State<_ProfileDialog> {
  final key = GlobalKey<FormState>();
  late String name = widget.initial?.name ?? '';
  late Set<String> selected =
      widget.initial?.items.map((item) => item.id).toSet() ?? {};
  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: const Text('Equipment profile'),
    content: Form(
      key: key,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextFormField(
            initialValue: name,
            decoration: const InputDecoration(labelText: 'Profile name'),
            validator: (value) =>
                value == null || value.trim().isEmpty ? 'Enter a name.' : null,
            onChanged: (value) => name = value.trim(),
          ),
          const SizedBox(height: 10),
          if (widget.inventory.isEmpty)
            const Text('The equipment inventory is empty.'),
          for (final item in widget.inventory)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: selected.contains(item.id),
              title: Text(item.name),
              onChanged: (value) => setState(() {
                if (value == true) {
                  selected.add(item.id);
                } else {
                  selected.remove(item.id);
                }
              }),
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
          if (!key.currentState!.validate()) return;
          Navigator.pop(
            context,
            EquipmentProfile(
              id:
                  widget.initial?.id ??
                  'setup-${DateTime.now().microsecondsSinceEpoch}',
              name: name,
              items: widget.inventory
                  .where((item) => selected.contains(item.id))
                  .toList(),
            ),
          );
        },
        child: const Text('Save profile'),
      ),
    ],
  );
}
