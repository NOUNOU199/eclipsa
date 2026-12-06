import 'package:flutter/material.dart';

import '../../core/widgets.dart';
import 'catalog_page.dart';
import '../../core/night_vision.dart';
import 'observation_map.dart';

class ExplorePage extends StatefulWidget {
  const ExplorePage({super.key});

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  int tab = 0;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Explore'),
      actions: const [NightVisionToggle()],
    ),
    body: SafeArea(
      top: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 6, 22, 14),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<int>(
                segments: const [
                  ButtonSegment(
                    value: 0,
                    label: Text('Sky map'),
                    icon: Icon(Icons.map_outlined),
                  ),
                  ButtonSegment(
                    value: 1,
                    label: Text('Catalog'),
                    icon: Icon(Icons.auto_awesome_outlined),
                  ),
                ],
                selected: {tab},
                onSelectionChanged: (value) =>
                    setState(() => tab = value.single),
              ),
            ),
          ),
          Expanded(
            child: IndexedStack(
              index: tab,
              children: const [ObservationMap(), CatalogList()],
            ),
          ),
        ],
      ),
    ),
  );
}

class LocationPickerPage extends StatelessWidget {
  const LocationPickerPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Choose observation site')),
    body: const SafeArea(top: false, child: ObservationMap(picker: true)),
  );
}

class CatalogPage extends StatelessWidget {
  const CatalogPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Celestial catalog')),
    body: const CatalogList(),
  );
}

class ExploreNotFound extends StatelessWidget {
  const ExploreNotFound({super.key, required this.title});
  final String title;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: PageBody(
      children: [
        EmptyPanel(
          title: title,
          description: 'Return to Explore and choose another item.',
        ),
      ],
    ),
  );
}
