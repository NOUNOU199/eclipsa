import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets.dart';
import '../../shared/demo_forecast.dart' show forecastParameters;
import '../../shared/models.dart';
import '../../shared/providers.dart';

class ForecastPage extends ConsumerWidget {
  const ForecastPage(this.query, {super.key});
  final ForecastQuery query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(observationForecastProvider(query));
    return Scaffold(
      appBar: AppBar(title: const Text('Astronomical weather')),
      body: PageBody(
        children: [
          Text(
            'Observing conditions',
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          Text('${query.point.label} · ${dateLabel(context, query.night)}'),
          const SizedBox(height: 14),
          value.when(
            loading: () =>
                const LoadingPanel(label: 'Gathering forecast data…'),
            error: (error, _) => ErrorPanel(
              error,
              retry: () => ref.invalidate(observationForecastProvider(query)),
            ),
            data: (sample) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ForecastSummary(sample),
                const SectionHeading('Hourly forecast'),
                if (sample.hours.isEmpty)
                  const EmptyPanel(
                    title: 'Hourly data unavailable',
                    description:
                        'A forecast provider is needed for this location and time.',
                  )
                else
                  Panel(child: HourlyForecastChart(sample.hours)),
                const SectionHeading('What the conditions mean'),
                for (final reading
                    in sample.readings.isEmpty
                        ? forecastParameters
                        : sample.readings)
                  _ReadingTile(reading),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ForecastSummary extends StatelessWidget {
  const ForecastSummary(this.sample, {super.key});
  final ObservationForecast sample;

  @override
  Widget build(BuildContext context) => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StatusLabel(sourceLabel(sample.source), icon: Icons.cloud_outlined),
        const SizedBox(height: 8),
        Text(
          sample.summary ?? 'Forecast unavailable',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        if (sample.provenance != null) Text(sample.provenance!),
        Text(
          sample.issuedAt == null
              ? 'Forecast issue time unavailable'
              : 'Issued ${dateLabel(context, sample.issuedAt!)} · ${timeLabel(context, sample.issuedAt!)}',
        ),
        const Divider(height: 24),
        Wrap(
          spacing: 18,
          runSpacing: 12,
          children: [
            Metric(
              'Sky suitability',
              sample.overall == null ? 'Unavailable' : '${sample.overall}/100',
            ),
            Metric(
              'Atmospheric quality',
              sample.atmosphere == null
                  ? 'Unavailable'
                  : '${sample.atmosphere}/100',
            ),
            Metric('Moon phase', sample.moonPhase ?? 'Unavailable'),
            Metric(
              'Astronomical darkness',
              observingWindowLabel(context, sample.darkness),
            ),
            Metric(
              'Recommended hours',
              observingWindowLabel(context, sample.recommended),
            ),
          ],
        ),
      ],
    ),
  );
}

String observingWindowLabel(BuildContext context, ObservationWindow? window) =>
    window == null
    ? 'Unavailable'
    : windowLabel(context, window.start, window.end);

class _ReadingTile extends StatelessWidget {
  const _ReadingTile(this.reading);
  final ForecastReading reading;
  @override
  Widget build(BuildContext context) => ExpansionTile(
    tilePadding: EdgeInsets.zero,
    title: Text(reading.label),
    subtitle: Text(
      [
        reading.value ?? 'Unavailable',
        if (reading.interpretation != null) reading.interpretation!,
      ].join(' · '),
    ),
    expandedCrossAxisAlignment: CrossAxisAlignment.start,
    childrenPadding: const EdgeInsets.only(bottom: 12),
    children: [
      Align(alignment: Alignment.centerLeft, child: Text(reading.impact)),
    ],
  );
}

class HourlyForecastChart extends StatelessWidget {
  const HourlyForecastChart(this.hours, {super.key});
  final List<HourlyConditions> hours;

  @override
  Widget build(BuildContext context) {
    if (hours.isEmpty) return const Text('Hourly suitability unavailable.');
    final palette = Theme.of(context).colorScheme;
    final clouds = [
      for (final (index, hour) in hours.indexed)
        hour.cloudPercent == null
            ? FlSpot.nullSpot
            : FlSpot(index.toDouble(), hour.cloudPercent!.toDouble()),
    ];
    final suitability = [
      for (final (index, hour) in hours.indexed)
        hour.suitability == null
            ? FlSpot.nullSpot
            : FlSpot(index.toDouble(), hour.suitability!.toDouble()),
    ];
    final hasValues = hours.any(
      (hour) => hour.cloudPercent != null || hour.suitability != null,
    );
    if (!hasValues) return const Text('Hourly readings are unavailable.');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Cloud cover (%) and observing suitability (/100)'),
        const SizedBox(height: 10),
        Semantics(
          label: 'Hourly cloud cover and suitability chart, with a table below',
          child: SizedBox(
            height: 115,
            child: LineChart(
              LineChartData(
                minX: 0,
                maxX: (hours.length > 1 ? hours.length - 1 : 1).toDouble(),
                minY: 0,
                maxY: 100,
                titlesData: const FlTitlesData(show: false),
                borderData: FlBorderData(show: false),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 25,
                  getDrawingHorizontalLine: (_) =>
                      FlLine(color: palette.outline, strokeWidth: 1),
                ),
                lineTouchData: const LineTouchData(enabled: false),
                lineBarsData: [
                  if (hours.any((hour) => hour.cloudPercent != null))
                    LineChartBarData(
                      spots: clouds,
                      color: palette.onSurfaceVariant,
                      barWidth: 2,
                      dashArray: [4, 4],
                      dotData: const FlDotData(show: false),
                    ),
                  if (hours.any((hour) => hour.suitability != null))
                    LineChartBarData(
                      spots: suitability,
                      color: palette.secondary,
                      barWidth: 2,
                      dotData: const FlDotData(show: false),
                    ),
                ],
              ),
            ),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(timeLabel(context, hours.first.time)),
            if (hours.length > 2)
              Text(timeLabel(context, hours[hours.length ~/ 2].time)),
            if (hours.length > 1) Text(timeLabel(context, hours.last.time)),
          ],
        ),
        const SizedBox(height: 6),
        const Text('Dashed: clouds · Solid: suitability'),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: const Text('Hourly values'),
          children: [
            for (final hour in hours)
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(timeLabel(context, hour.time)),
                subtitle: Text(
                  'Clouds ${hour.cloudPercent == null ? 'unavailable' : '${hour.cloudPercent}%'} · Suitability ${hour.suitability == null ? 'unavailable' : '${hour.suitability}/100'}',
                ),
              ),
          ],
        ),
      ],
    );
  }
}
