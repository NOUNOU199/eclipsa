import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets.dart';
import '../../shared/providers.dart';
import 'api_models.dart';
import 'live_api.dart';
import 'live_darkness.dart';
import 'live_map_picker.dart';
import 'live_plans.dart';
import 'live_spot_evaluation.dart';
import 'live_widgets.dart';

typedef SiteSearchKey = ({
  String observerId,
  double lat,
  double lon,
  double radiusKm,
});
typedef SiteDetailKey = ({String observerId, String siteId});
typedef PointKey = ({double lat, double lon});

final targetSearchProvider = FutureProvider.autoDispose
    .family<List<TargetDto>, String>((ref, query) {
      final token = CancelToken();
      ref.onDispose(token.cancel);
      return ref
          .watch(liveApiProvider)
          .targets(query: query.isEmpty ? null : query, limit: 50);
    }, retry: serviceRetry);

final nearbySitesProvider = FutureProvider.autoDispose
    .family<List<SiteDto>, SiteSearchKey>((ref, key) {
      final token = CancelToken();
      ref.onDispose(token.cancel);
      return ref
          .watch(liveApiProvider)
          .sites(
            observerId: key.observerId,
            lat: key.lat,
            lon: key.lon,
            radiusKm: key.radiusKm,
          );
    }, retry: serviceRetry);

final liveSiteProvider = FutureProvider.autoDispose
    .family<SiteDto, SiteDetailKey>(
      (ref, key) => ref.watch(liveApiProvider).site(key.observerId, key.siteId),
      retry: serviceRetry,
    );

final targetDetailProvider = FutureProvider.autoDispose
    .family<TargetDto, String>(
      (ref, id) => ref.watch(liveApiProvider).target(id),
      retry: serviceRetry,
    );

final darknessLookupProvider = FutureProvider.autoDispose
    .family<BaselineDto, PointKey>((ref, key) {
      final token = CancelToken();
      ref.onDispose(token.cancel);
      return ref.watch(liveApiProvider).darkness(lat: key.lat, lon: key.lon);
    }, retry: serviceRetry);

final siteEvidenceProvider = FutureProvider.autoDispose
    .family<EvidenceDto, ({String observerId, String siteId})>((ref, key) {
      final token = CancelToken();
      ref.onDispose(token.cancel);
      return ref
          .watch(liveApiProvider)
          .evidence(
            key.observerId,
            key.siteId,
            at: DateTime.now(),
            weather: 'organizer',
          );
    }, retry: serviceRetry);

class LiveExplorePage extends ConsumerStatefulWidget {
  const LiveExplorePage({super.key, required this.observerId});
  final String observerId;

  @override
  ConsumerState<LiveExplorePage> createState() => _LiveExplorePageState();
}

class _LiveExplorePageState extends ConsumerState<LiveExplorePage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 3, vsync: this);
  final _search = TextEditingController();
  final _lat = TextEditingController(text: '36.7538');
  final _lon = TextEditingController(text: '3.0588');
  final _radius = TextEditingController(text: '50');
  String _query = '';
  late SiteSearchKey _siteKey = (
    observerId: widget.observerId,
    lat: 36.7538,
    lon: 3.0588,
    radiusKm: 50,
  );
  PointKey _pointKey = (lat: 36.7538, lon: 3.0588);

  @override
  void dispose() {
    _tabs.dispose();
    _search.dispose();
    _lat.dispose();
    _lon.dispose();
    _radius.dispose();
    super.dispose();
  }

  Future<void> _evaluatePoint() async {
    final lat = double.tryParse(_lat.text.trim()) ?? 36.7538;
    final lon = double.tryParse(_lon.text.trim()) ?? 3.0588;
    final point = await LiveMapPickerPage.show(
      context,
      initialLat: lat,
      initialLon: lon,
      title: 'Choose a spot to evaluate',
    );
    if (point == null || !mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SpotEvaluationPage(
          observerId: widget.observerId,
          initialLat: point.lat,
          initialLon: point.lon,
        ),
      ),
    );
  }

  Future<void> _planFromPoint() async {
    try {
      final plan = await ref
          .read(liveApiProvider)
          .createPlan(
            widget.observerId,
            body: {
              'origin': {'lat': _pointKey.lat, 'lon': _pointKey.lon},
              'timeZone': 'Africa/Algiers',
            },
          );
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              LivePlanPage(observerId: widget.observerId, planId: plan.id),
        ),
      );
    } catch (error) {
      if (mounted) {
        showMessage(
          context,
          error is Exception ? error.toString() : 'Could not create the plan.',
        );
      }
    }
  }

  Future<void> _pickOnMap() async {
    final lat = double.tryParse(_lat.text.trim()) ?? 36.7538;
    final lon = double.tryParse(_lon.text.trim()) ?? 3.0588;
    final point = await LiveMapPickerPage.show(
      context,
      initialLat: lat,
      initialLon: lon,
      title: 'Choose search location',
    );
    if (point == null || !mounted) return;
    _lat.text = point.lat.toStringAsFixed(5);
    _lon.text = point.lon.toStringAsFixed(5);
    _applyPoint();
  }

  void _applyPoint() {
    final lat = double.tryParse(_lat.text.trim());
    final lon = double.tryParse(_lon.text.trim());
    final radius = double.tryParse(_radius.text.trim()) ?? 50;
    if (lat == null || lon == null) {
      showMessage(context, 'Enter valid latitude and longitude.');
      return;
    }
    setState(() {
      _siteKey = (
        observerId: widget.observerId,
        lat: lat,
        lon: lon,
        radiusKm: radius.clamp(1, 500),
      );
      _pointKey = (lat: lat, lon: lon);
    });
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      TabBar(
        controller: _tabs,
        tabs: const [
          Tab(text: 'Targets'),
          Tab(text: 'Sites'),
          Tab(text: 'Darkness'),
        ],
      ),
      Expanded(
        child: TabBarView(
          controller: _tabs,
          children: [
            _TargetsTab(
              query: _query,
              onQuery: (value) => setState(() => _query = value),
            ),
            _SitesTab(
              queryKey: _siteKey,
              lat: _lat,
              lon: _lon,
              radius: _radius,
              onApply: _applyPoint,
              onPickMap: _pickOnMap,
              onEvaluatePoint: _evaluatePoint,
              observerId: widget.observerId,
            ),
            _DarknessTab(
              point: _pointKey,
              lat: _lat,
              lon: _lon,
              onApply: _applyPoint,
              onPickMap: _pickOnMap,
              onPlanHere: _planFromPoint,
              observerId: widget.observerId,
            ),
          ],
        ),
      ),
    ],
  );
}

class _TargetsTab extends ConsumerWidget {
  const _TargetsTab({required this.query, required this.onQuery});
  final String query;
  final ValueChanged<String> onQuery;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final results = ref.watch(targetSearchProvider(query));
    final controller = TextEditingController(text: query)
      ..selection = TextSelection.collapsed(offset: query.length);
    return LivePage(
      children: [
        TextField(
          controller: controller,
          textInputAction: TextInputAction.search,
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            labelText: 'Search targets (name or catalogue ID)',
          ),
          onSubmitted: (value) => onQuery(value.trim()),
        ),
        const SizedBox(height: 8),
        Text(
          'The shared catalogue contains more than 20,000 targets.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        LiveAsync(
          value: results,
          retry: () => ref.invalidate(targetSearchProvider(query)),
          loadingLabel: 'Searching the catalogue…',
          builder: (items) => items.isEmpty
              ? const EmptyPanel(
                  title: 'No targets found',
                  description: 'Try a catalogue name or catalog identifier.',
                )
              : Column(
                  children: [
                    for (final target in items)
                      Panel(
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            target.commonName == null
                                ? target.name
                                : '${target.name} · ${target.commonName}',
                          ),
                          subtitle: Text(_targetSubtitle(target)),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  LiveTargetPage(targetId: target.id),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }

  static String _targetSubtitle(TargetDto target) => [
    titleCase(target.objectType),
    if (target.apparentMagnitude != null)
      'mag ${target.apparentMagnitude!.toStringAsFixed(1)}',
    if (target.angularSizeArcmin != null)
      '${target.angularSizeArcmin!.toStringAsFixed(1)}′',
    target.sourceId,
  ].join(' · ');
}

class _SitesTab extends ConsumerWidget {
  const _SitesTab({
    required this.queryKey,
    required this.lat,
    required this.lon,
    required this.radius,
    required this.onApply,
    required this.onPickMap,
    required this.onEvaluatePoint,
    required this.observerId,
  });

  final SiteSearchKey queryKey;
  final TextEditingController lat;
  final TextEditingController lon;
  final TextEditingController radius;
  final VoidCallback onApply;
  final VoidCallback onPickMap;
  final VoidCallback onEvaluatePoint;
  final String observerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sites = ref.watch(nearbySitesProvider(queryKey));
    return LivePage(
      children: [
        Row(
          children: [
            Expanded(child: _numericField(lat, 'Latitude')),
            const SizedBox(width: 10),
            Expanded(child: _numericField(lon, 'Longitude')),
            const SizedBox(width: 10),
            SizedBox(width: 90, child: _numericField(radius, 'Radius km')),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: onApply,
                icon: const Icon(Icons.travel_explore),
                label: const Text('Find observing sites'),
              ),
            ),
            const SizedBox(width: 10),
            OutlinedButton.icon(
              onPressed: onPickMap,
              icon: const Icon(Icons.map_outlined),
              label: const Text('Map'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        TextButton.icon(
          onPressed: onEvaluatePoint,
          icon: const Icon(Icons.radar),
          label: const Text('Evaluate a point on the map'),
        ),
        const SizedBox(height: 10),
        LiveAsync(
          value: sites,
          retry: () => ref.invalidate(nearbySitesProvider(queryKey)),
          loadingLabel: 'Searching sites…',
          builder: (items) => items.isEmpty
              ? const EmptyPanel(
                  title: 'No sites nearby',
                  description:
                      'Widen the radius or add a private observing pin in a plan.',
                )
              : Column(
                  children: [
                    for (final site in items)
                      Panel(
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(site.name),
                          subtitle: Text(_siteSubtitle(site)),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => LiveSitePage(
                                observerId: observerId,
                                siteId: site.id,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }

  static Widget _numericField(TextEditingController controller, String label) =>
      TextField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(
          decimal: true,
          signed: true,
        ),
        decoration: InputDecoration(labelText: label),
      );

  static String _siteSubtitle(SiteDto site) => [
    if (site.distanceKm != null) '${site.distanceKm!.toStringAsFixed(1)} km',
    if (site.estimatedBortle != null) 'Bortle ${site.estimatedBortle}',
    if (site.groundType != null) site.groundType!,
    if (site.private) 'Private pin',
  ].join(' · ');
}

class _DarknessTab extends ConsumerWidget {
  const _DarknessTab({
    required this.point,
    required this.lat,
    required this.lon,
    required this.onApply,
    required this.onPickMap,
    required this.onPlanHere,
    required this.observerId,
  });

  final PointKey point;
  final TextEditingController lat;
  final TextEditingController lon;
  final VoidCallback onApply;
  final VoidCallback onPickMap;
  final VoidCallback onPlanHere;
  final String observerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reading = ref.watch(darknessLookupProvider(point));
    return LivePage(
      children: [
        Row(
          children: [
            Expanded(child: _numberField(lat, 'Latitude')),
            const SizedBox(width: 10),
            Expanded(child: _numberField(lon, 'Longitude')),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: onApply,
                icon: const Icon(Icons.dark_mode_outlined),
                label: const Text('Look up darkness'),
              ),
            ),
            const SizedBox(width: 10),
            OutlinedButton.icon(
              onPressed: onPickMap,
              icon: const Icon(Icons.map_outlined),
              label: const Text('Map'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        LiveAsync(
          value: reading,
          retry: () => ref.invalidate(darknessLookupProvider(point)),
          loadingLabel: 'Reading the sky atlas…',
          builder: (baseline) => Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  baselineSummary(baseline),
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                if (baseline.uncertainty != null) ...[
                  const SizedBox(height: 6),
                  Text('Uncertainty: ±${baseline.uncertainty} Bortle'),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: onPlanHere,
          icon: const Icon(Icons.add_location_alt_outlined),
          label: const Text('Plan from this location'),
        ),
        const SizedBox(height: 18),
        const SectionHeading('Field darkness report'),
        const SizedBox(height: 8),
        Text(
          'Answer the fixed quiz to record what you actually see. Reports stay private.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => LiveDarknessQuizPage(
                    observerId: observerId,
                    point: point,
                  ),
                ),
              ),
              icon: const Icon(Icons.quiz_outlined),
              label: const Text('Take the quiz'),
            ),
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      LiveDarknessReportsPage(observerId: observerId),
                ),
              ),
              icon: const Icon(Icons.history),
              label: const Text('My reports'),
            ),
          ],
        ),
      ],
    );
  }

  static Widget _numberField(TextEditingController controller, String label) =>
      TextField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(
          decimal: true,
          signed: true,
        ),
        decoration: InputDecoration(labelText: label),
      );
}

class LiveTargetPage extends ConsumerWidget {
  const LiveTargetPage({super.key, required this.targetId});
  final String targetId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final target = ref.watch(targetDetailProvider(targetId));
    return Scaffold(
      appBar: AppBar(title: const Text('Target')),
      body: SafeArea(
        child: LiveAsync(
          value: target,
          retry: () => ref.invalidate(targetDetailProvider(targetId)),
          builder: (target) => LivePage(
            children: [
              Text(
                target.commonName ?? target.name,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              if (target.commonName != null) Text(target.name),
              const SizedBox(height: 16),
              LiveMetricGrid(
                metrics: [
                  ('Type', titleCase(target.objectType)),
                  ('RA', '${target.raDegrees.toStringAsFixed(3)}°'),
                  ('Dec', '${target.decDegrees.toStringAsFixed(3)}°'),
                  (
                    'Magnitude',
                    target.apparentMagnitude?.toStringAsFixed(2) ?? '—',
                  ),
                  (
                    'Angular size',
                    target.angularSizeArcmin == null
                        ? '—'
                        : '${target.angularSizeArcmin!.toStringAsFixed(1)}′',
                  ),
                  ('Spectral type', target.spectralType ?? '—'),
                  (
                    'Recommended exposure',
                    minutesLabel(target.recommendedExposureMinutes),
                  ),
                  ('Catalogue', '${target.source} · ${target.sourceId}'),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                'Use this target in a plan from the Plans tab. Identifiers are UUID values from the shared catalogue.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class LiveSitePage extends ConsumerWidget {
  const LiveSitePage({
    super.key,
    required this.observerId,
    required this.siteId,
  });

  final String observerId;
  final String siteId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final siteKey = (observerId: observerId, siteId: siteId);
    final site = ref.watch(liveSiteProvider(siteKey));
    final evidence = ref.watch(
      siteEvidenceProvider((observerId: observerId, siteId: siteId)),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Observing site')),
      body: SafeArea(
        child: LiveAsync(
          value: site,
          retry: () => ref.invalidate(liveSiteProvider(siteKey)),
          builder: (site) => LivePage(
            children: [
              Text(
                site.name,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 4),
              Text(site.private ? 'Private observing pin' : 'Catalogue site'),
              const SizedBox(height: 16),
              LiveMetricGrid(
                metrics: [
                  (
                    'Position',
                    '${site.lat.toStringAsFixed(4)}, ${site.lon.toStringAsFixed(4)}',
                  ),
                  (
                    'Elevation',
                    site.elevationMeters == null
                        ? '—'
                        : '${site.elevationMeters!.toStringAsFixed(0)} m',
                  ),
                  ('Bortle', site.estimatedBortle?.toString() ?? '—'),
                  ('Access', site.roadAccess ?? '—'),
                  ('Ground', site.groundType ?? '—'),
                  ('Safety', site.safetyRating ?? '—'),
                  ('Skyline', site.skylineCoverage),
                  ('Access points', site.accessPoints.length.toString()),
                ],
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => SpotEvaluationPage(
                      observerId: observerId,
                      initialLat: site.lat,
                      initialLon: site.lon,
                      siteId: site.id,
                      siteName: site.name,
                    ),
                  ),
                ),
                icon: const Icon(Icons.radar),
                label: const Text('Evaluate this spot'),
              ),
              if (site.notes != null) ...[
                const SizedBox(height: 16),
                Panel(child: Text(site.notes!)),
              ],
              if (site.horizonSectors.isNotEmpty) ...[
                const SectionHeading('Horizon sectors'),
                for (final sector in site.horizonSectors)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      '${sector.azimuthFromDeg.toStringAsFixed(0)}° – '
                      '${sector.azimuthToDeg.toStringAsFixed(0)}°',
                    ),
                    subtitle: Text(
                      'Minimum clear altitude '
                      '${sector.minimumClearAltitudeDeg.toStringAsFixed(0)}°',
                    ),
                  ),
              ],
              const SectionHeading('Conditions and evidence'),
              LiveAsync(
                value: evidence,
                retry: () => ref.invalidate(
                  siteEvidenceProvider((
                    observerId: observerId,
                    siteId: siteId,
                  )),
                ),
                loadingLabel: 'Collecting site evidence…',
                builder: (evidence) => _EvidenceView(evidence),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EvidenceView extends StatelessWidget {
  const _EvidenceView(this.evidence);
  final EvidenceDto evidence;

  @override
  Widget build(BuildContext context) {
    final sky = evidence.sky;
    final conditions = evidence.conditions;
    final m = conditions.measurements;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                baselineSummary(evidence.baseline),
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 10),
              Text(
                'Sun ${sky.sunAltitudeDeg.toStringAsFixed(1)}° · '
                '${titleCase(sky.twilight)} · Moon '
                '${sky.moonIlluminationPct.toStringAsFixed(0)}% at '
                '${sky.moonAltitudeDeg.toStringAsFixed(0)}°',
              ),
              if (sky.nextAstronomicalDusk != null)
                Text(
                  'Next astronomical dusk: ${liveDate(sky.nextAstronomicalDusk)}',
                ),
              if (sky.nextAstronomicalDawn != null)
                Text(
                  'Next astronomical dawn: ${liveDate(sky.nextAstronomicalDawn)}',
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Conditions · ${conditions.source}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(observationalSummary(conditions)),
              Text('Valid at ${liveDate(conditions.validAt)}'),
              if (evidence.provisional) const Text('Provisional evidence'),
              if (m != null && m.dewPointC != null)
                Text('Dew point ${m.dewPointC!.toStringAsFixed(1)} °C'),
              if (m != null && m.gustSpeedKmh != null)
                Text('Gusts ${m.gustSpeedKmh!.toStringAsFixed(1)} km/h'),
            ],
          ),
        ),
        if (evidence.equipment case final limits?) ...[
          const SizedBox(height: 10),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Equipment limits',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                if (limits.wind != null)
                  Text('Wind: ${titleCase(limits.wind!)}'),
                if (limits.trackingAvailable != null)
                  Text(
                    'Tracking: ${limits.trackingAvailable! ? 'available' : 'unavailable'}',
                  ),
                if (limits.setupMinutes != null)
                  Text('Setup: ${limits.setupMinutes} min'),
                if (limits.dewSpreadC != null)
                  Text(
                    'Dew spread: ${limits.dewSpreadC!.toStringAsFixed(1)} °C',
                  ),
                if (limits.targetSkyline != null)
                  Text(
                    'Target skyline: ${titleCase(limits.targetSkyline!.replaceAll(RegExp(r'(?=[A-Z])'), ' '))}',
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
