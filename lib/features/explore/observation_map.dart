import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/widgets.dart';
import '../../shared/models.dart';
import '../../shared/providers.dart';
import 'map_services.dart';

final locationEvaluationProvider = FutureProvider.autoDispose
    .family<LocationEvaluation, Coordinates>(
      (ref, point) => ref.watch(locationRepositoryProvider).evaluate(point),
      retry: serviceRetry,
    );

class ObservationMap extends ConsumerStatefulWidget {
  const ObservationMap({super.key, this.picker = false});
  final bool picker;
  @override
  ConsumerState<ObservationMap> createState() => _ObservationMapState();
}

class _ObservationMapState extends ConsumerState<ObservationMap> {
  final controller = MapController();
  final searchController = TextEditingController();
  Coordinates? device;
  Coordinates? pickerSelection;
  List<ObservationLocation>? results;
  Object? searchError;
  bool searching = false;
  bool locating = false;
  bool tileFailed = false;
  bool showSites = true;
  MapLayer? overlay;
  int request = 0;

  @override
  void dispose() {
    controller.dispose();
    searchController.dispose();
    super.dispose();
  }

  LatLng _point(Coordinates point) => LatLng(point.latitude, point.longitude);

  void _choose(Coordinates point) {
    if (widget.picker) {
      setState(() => pickerSelection = point);
    } else {
      ref.read(selectedPointProvider.notifier).select(point);
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _LocationSheet(point: point, picker: widget.picker),
    );
  }

  Future<void> _locate() async {
    setState(() => locating = true);
    try {
      final point = await ref.read(deviceLocationProvider).locate();
      if (!mounted) return;
      setState(() => device = point);
      controller.move(_point(point), 13);
    } catch (error) {
      if (mounted) showMessage(context, error.toString());
    } finally {
      if (mounted) setState(() => locating = false);
    }
  }

  Future<void> _search(String query) async {
    FocusScope.of(context).unfocus();
    final generation = ++request;
    setState(() {
      searching = true;
      searchError = null;
      results = null;
    });
    try {
      final found = await ref.read(locationRepositoryProvider).search(query);
      if (mounted && generation == request) setState(() => results = found);
    } catch (error) {
      if (mounted && generation == request) setState(() => searchError = error);
    } finally {
      if (mounted && generation == request) setState(() => searching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final origin = ref.watch(initialCoordinatesProvider);
    final selection = pickerSelection ?? ref.watch(selectedPointProvider);
    final tiles = ref.watch(mapProvider);
    final offline = ref.watch(demoScenarioProvider) == DemoScenario.offline;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 12),
          child: TextField(
            controller: searchController,
            textInputAction: TextInputAction.search,
            onSubmitted: _search,
            decoration: InputDecoration(
              labelText: 'Search demo locations',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                tooltip: 'Search',
                onPressed: () => _search(searchController.text),
                icon: const Icon(Icons.arrow_forward),
              ),
            ),
          ),
        ),
        if (searching)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 22),
            child: LoadingPanel(label: 'Searching locations…'),
          ),
        if (searchError != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: ErrorPanel(
              searchError!,
              retry: () => _search(searchController.text),
            ),
          ),
        if (results != null)
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(horizontal: 22),
              children: [
                if (results!.isEmpty)
                  const Text(
                    'No matching demo locations. Select any point on the map.',
                  ),
                for (final site in results!)
                  ListTile(
                    title: Text(site.name!),
                    subtitle: Text(site.coordinates.label),
                    trailing: const Icon(Icons.arrow_outward),
                    onTap: () {
                      setState(() => results = null);
                      controller.move(_point(site.coordinates), 11);
                      _choose(site.coordinates);
                    },
                  ),
              ],
            ),
          ),
        Expanded(
          flex: 3,
          child: Stack(
            children: [
              Positioned.fill(
                child: FlutterMap(
                  mapController: controller,
                  options: MapOptions(
                    initialCenter: _point(selection ?? origin),
                    initialZoom: 8,
                    minZoom: 2,
                    maxZoom: 19,
                    backgroundColor: const Color(0xff202622),
                    onTap: (_, point) =>
                        _choose(Coordinates(point.latitude, point.longitude)),
                  ),
                  children: [
                    const SizedBox.expand(
                      child: CustomPaint(painter: _MapGrid()),
                    ),
                    if (!offline)
                      TileLayer(
                        urlTemplate: tiles.base.url,
                        userAgentPackageName: 'app.astrogaze.astrogaze',
                        errorTileCallback: (_, _, _) {
                          if (!tileFailed) {
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              if (mounted && !tileFailed) {
                                setState(() => tileFailed = true);
                              }
                            });
                          }
                        },
                      ),
                    if (!offline && overlay != null)
                      TileLayer(
                        urlTemplate: overlay!.url,
                        userAgentPackageName: 'app.astrogaze.astrogaze',
                      ),
                    MarkerLayer(
                      markers: [
                        if (showSites)
                          for (final site in ref.watch(siteMarkersProvider))
                            Marker(
                              point: _point(site.coordinates),
                              width: 48,
                              height: 48,
                              child: IconButton.filled(
                                tooltip: site.name!,
                                onPressed: () => _choose(site.coordinates),
                                icon: const Icon(
                                  Icons.place_outlined,
                                  size: 21,
                                ),
                              ),
                            ),
                        if (device != null)
                          Marker(
                            point: _point(device!),
                            width: 44,
                            height: 44,
                            child: IconButton.filled(
                              tooltip: 'Select device location',
                              onPressed: () => _choose(device!),
                              icon: const Icon(Icons.my_location),
                            ),
                          ),
                        if (selection != null)
                          Marker(
                            point: _point(selection),
                            width: 40,
                            height: 45,
                            child: GestureDetector(
                              onTap: () => _choose(selection),
                              child: const Icon(
                                Icons.location_pin,
                                size: 36,
                                color: Color(0xffe1a57f),
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (!offline)
                      SimpleAttributionLayer.singleLink(
                        text: [
                          tiles.base.attribution,
                          if (overlay != null) overlay!.attribution,
                        ].join(' · '),
                        onTap: () {
                          final link =
                              overlay?.attributionUrl ??
                              tiles.base.attributionUrl;
                          if (link != null) {
                            launchUrl(
                              Uri.parse(link),
                              mode: LaunchMode.externalApplication,
                            );
                          }
                        },
                      ),
                  ],
                ),
              ),
              Positioned(
                top: 10,
                right: 12,
                child: Column(
                  children: [
                    IconButton.filledTonal(
                      tooltip: 'Use my location',
                      onPressed: locating ? null : _locate,
                      icon: locating
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.my_location),
                    ),
                    IconButton.filledTonal(
                      tooltip: 'Re-center map',
                      onPressed: () => controller.move(
                        _point(selection ?? device ?? origin),
                        10,
                      ),
                      icon: const Icon(Icons.center_focus_strong),
                    ),
                    PopupMenuButton<Object>(
                      tooltip: 'Map layers',
                      icon: const Icon(Icons.layers_outlined),
                      onSelected: (value) => setState(() {
                        if (value is MapLayer) {
                          overlay = value;
                        } else if (value == 'base') {
                          overlay = null;
                        } else {
                          showSites = !showSites;
                        }
                      }),
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: 'base',
                          child: Text(tiles.base.name),
                        ),
                        PopupMenuItem(
                          value: 'sites',
                          child: Text(
                            showSites ? 'Hide demo sites' : 'Show demo sites',
                          ),
                        ),
                        for (final layer in tiles.overlays)
                          PopupMenuItem(value: layer, child: Text(layer.name)),
                      ],
                    ),
                  ],
                ),
              ),
              if (offline || tileFailed)
                const Positioned(
                  top: 12,
                  left: 12,
                  child: StatusLabel(
                    'Map tiles unavailable',
                    icon: Icons.cloud_off_outlined,
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 16),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  selection?.label ?? 'Tap the map to select any coordinates.',
                ),
              ),
              if (selection != null)
                TextButton(
                  onPressed: () => _choose(selection),
                  child: const Text('Inspect'),
                ),
              if (selection == null && !widget.picker)
                TextButton(
                  onPressed: () =>
                      context.push(coordinateRoute('/darkness', origin)),
                  child: const Text('Darkness'),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LocationSheet extends ConsumerWidget {
  const _LocationSheet({required this.point, required this.picker});
  final Coordinates point;
  final bool picker;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(locationEvaluationProvider(point));
    final evaluation = value.asData?.value;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 0, 22, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              evaluation?.location.name ?? 'Selected coordinates',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Text(point.label),
            const SizedBox(height: 10),
            value.when(
              data: (result) => Text(
                [
                  if (result.location.elevationMeters != null)
                    '${result.location.elevationMeters} m elevation',
                  if (result.darkness.bortle != null)
                    'Bortle ${result.darkness.bortle}',
                  result.atmosphere.summary ?? 'Atmosphere unavailable',
                  sourceLabel(result.atmosphere.source),
                ].join(' · '),
              ),
              loading: () => const LoadingPanel(label: 'Checking location…'),
              error: (error, _) => ErrorPanel(
                error,
                retry: () => ref.invalidate(locationEvaluationProvider(point)),
              ),
            ),
            const SizedBox(height: 12),
            if (!picker)
              OutlinedButton(
                onPressed: () {
                  final router = GoRouter.of(context);
                  Navigator.pop(context);
                  router.push(coordinateRoute('/location', point));
                },
                child: const Text('Evaluate location'),
              ),
            FilledButton.icon(
              onPressed: () {
                final router = GoRouter.of(context);
                Navigator.pop(context);
                if (picker) {
                  router.pop(point);
                } else {
                  router.push(coordinateRoute('/planner', point));
                }
              },
              icon: Icon(picker ? Icons.check : Icons.add),
              label: Text(
                picker ? 'Use these coordinates' : 'Create mission here',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MapGrid extends CustomPainter {
  const _MapGrid();

  @override
  void paint(Canvas canvas, Size size) {
    const cell = 42.0;
    final line = Paint()..color = const Color(0xff303832);
    for (double x = 0; x < size.width; x += cell) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
    }
    for (double y = 0; y < size.height; y += cell) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
    }
  }

  @override
  bool shouldRepaint(_MapGrid oldDelegate) => false;
}
