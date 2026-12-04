import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/widgets.dart';
import '../../shared/models.dart';
import '../../shared/providers.dart';
import '../weather/forecast_page.dart';
import 'map_services.dart';
import 'observation_map.dart';

class LocationDetailsPage extends ConsumerWidget {
  const LocationDetailsPage(this.point, {super.key});
  final Coordinates point;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = forecastQuery(point);
    final evaluation = ref.watch(locationEvaluationProvider(point));
    final forecast = ref.watch(observationForecastProvider(query));
    final site = evaluation.asData?.value.location;
    return Scaffold(
      appBar: AppBar(title: const Text('Observation site')),
      body: PageBody(
        children: [
          Text(
            site?.name ?? 'Selected coordinates',
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          SelectableText(point.label),
          const SizedBox(height: 12),
          _LocationPreview(point, photo: site?.photo),
          const SectionHeading('Site details'),
          evaluation.when(
            loading: () => const LoadingPanel(label: 'Checking site details…'),
            error: (error, _) => ErrorPanel(
              error,
              retry: () => ref.invalidate(locationEvaluationProvider(point)),
            ),
            data: (result) => Panel(
              child: Wrap(
                spacing: 20,
                runSpacing: 12,
                children: [
                  Metric(
                    'Elevation',
                    site?.elevationMeters == null
                        ? 'Unavailable'
                        : '${site!.elevationMeters} m',
                  ),
                  Metric('Terrain', site?.terrain ?? 'Unavailable'),
                  Metric('Accessibility', site?.access ?? 'Unverified'),
                  Metric('Horizon obstructions', site?.horizon ?? 'Unverified'),
                  Metric(
                    'Bortle class',
                    result.darkness.bortle == null
                        ? 'Unavailable'
                        : '${result.darkness.bortle} · ${sourceLabel(result.darkness.source)}',
                  ),
                  Metric(
                    'Light pollution',
                    result.darkness.lightPollution ?? 'Unavailable',
                  ),
                ],
              ),
            ),
          ),
          TextButton.icon(
            onPressed: () => context.push(coordinateRoute('/darkness', point)),
            icon: const Icon(Icons.dark_mode_outlined),
            label: const Text('Open darkness estimator'),
          ),
          const SectionHeading('Observing outlook'),
          forecast.when(
            loading: () => const LoadingPanel(label: 'Checking weather…'),
            error: (error, _) => ErrorPanel(
              error,
              retry: () => ref.invalidate(observationForecastProvider(query)),
            ),
            data: ForecastSummary.new,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: () =>
                    context.push(coordinateRoute('/weather', point)),
                child: const Text('Detailed weather'),
              ),
              FilledButton.icon(
                onPressed: () =>
                    context.push(coordinateRoute('/planner', point)),
                icon: const Icon(Icons.add),
                label: const Text('Create mission here'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LocationPreview extends ConsumerWidget {
  const _LocationPreview(this.point, {this.photo});
  final Coordinates point;
  final String? photo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offline = ref.watch(demoScenarioProvider) == DemoScenario.offline;
    final layer = ref.watch(mapProvider).base;
    final latLng = LatLng(point.latitude, point.longitude);
    final map = offline
        ? const EmptyPanel(
            title: 'Map preview offline',
            description:
                'The selected coordinates are saved without a preview.',
            icon: Icons.map_outlined,
          )
        : FlutterMap(
            options: MapOptions(
              initialCenter: latLng,
              initialZoom: 12,
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.none,
              ),
            ),
            children: [
              TileLayer(
                urlTemplate: layer.url,
                userAgentPackageName: 'app.astrogaze.astrogaze',
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: latLng,
                    child: const Icon(
                      Icons.location_pin,
                      color: Color(0xffdf958c),
                      size: 36,
                    ),
                  ),
                ],
              ),
              SimpleAttributionLayer.singleLink(
                text: layer.attribution,
                onTap: () {
                  final url = layer.attributionUrl;
                  if (url != null) {
                    launchUrl(
                      Uri.parse(url),
                      mode: LaunchMode.externalApplication,
                    );
                  }
                },
              ),
            ],
          );
    final validPhoto =
        !offline && (Uri.tryParse(photo ?? '')?.scheme == 'https');
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: AspectRatio(
        aspectRatio: 1.8,
        child: validPhoto
            ? Image.network(
                photo!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => map,
              )
            : map,
      ),
    );
  }
}
