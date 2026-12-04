import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/widgets.dart';
import '../../shared/models.dart';
import '../../shared/providers.dart';

class EquipmentCatalogPage extends ConsumerStatefulWidget {
  const EquipmentCatalogPage({super.key});
  @override
  ConsumerState<EquipmentCatalogPage> createState() =>
      _EquipmentCatalogPageState();
}

class _EquipmentCatalogPageState extends ConsumerState<EquipmentCatalogPage> {
  String query = '';
  EquipmentKind? kind;

  @override
  Widget build(BuildContext context) {
    final entries = ref
        .watch(equipmentCatalogRepositoryProvider)
        .search(query, kind: kind);
    return Scaffold(
      appBar: AppBar(title: const Text('Equipment catalog')),
      body: PageBody(
        children: [
          TextField(
            decoration: const InputDecoration(
              labelText: 'Search manufacturer or model',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (value) => setState(() => query = value),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<EquipmentKind>(
            initialValue: kind,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Equipment category'),
            items: [
              const DropdownMenuItem(child: Text('All equipment')),
              for (final item in EquipmentKind.values)
                DropdownMenuItem(value: item, child: Text(namedEnum(item))),
            ],
            onChanged: (value) => setState(() => kind = value),
          ),
          const SizedBox(height: 12),
          if (entries.isEmpty)
            const EmptyPanel(
              title: 'No matching gear',
              description:
                  'Try another category, maker or model. Custom equipment can be entered from My equipment.',
            ),
          for (final item in entries)
            Panel(
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text(item.model),
                subtitle: Text('${item.maker} · ${namedEnum(item.kind)}'),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final spec in item.specifications.entries)
                    Text('${spec.key} · ${spec.value}'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      TextButton(
                        onPressed: () async {
                          if (!await launchUrl(
                                Uri.parse(item.manufacturerUrl),
                                mode: LaunchMode.externalApplication,
                              ) &&
                              context.mounted) {
                            showMessage(
                              context,
                              'Could not open the manufacturer page.',
                            );
                          }
                        },
                        child: const Text('Manufacturer specifications'),
                      ),
                      FilledButton(
                        onPressed: () => context.pop(item),
                        child: const Text('Use this equipment'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
