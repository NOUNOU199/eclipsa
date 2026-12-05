import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets.dart';
import 'api_models.dart';
import 'time_zones.dart';

DateTime? asLocal(DateTime? value) => value?.toLocal();

String liveDate(DateTime? value, {bool time = true, String? timeZone}) {
  if (value == null) return '—';
  final local = instantInZone(value, timeZone);
  final date =
      '${local.year.toString().padLeft(4, '0')}-'
      '${local.month.toString().padLeft(2, '0')}-'
      '${local.day.toString().padLeft(2, '0')}';
  if (!time) return date;
  return '$date ${local.hour.toString().padLeft(2, '0')}:'
      '${local.minute.toString().padLeft(2, '0')}';
}

String liveWallDate(DateTime? value, {bool time = true}) {
  if (value == null) return '—';
  final date =
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';
  if (!time) return date;
  return '$date ${value.hour.toString().padLeft(2, '0')}:'
      '${value.minute.toString().padLeft(2, '0')}';
}

String minutesLabel(int? minutes) => minutes == null ? '—' : '$minutes min';

String titleCase(String value) =>
    value.isEmpty ? value : value[0].toUpperCase() + value.substring(1);

String shortId(String id) => id.length <= 8 ? id : '${id.substring(0, 8)}…';

/// Scrollable page body used by live screens embedded in the tab shell.
class LivePage extends StatelessWidget {
  const LivePage({super.key, required this.children, this.padding});
  final List<Widget> children;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: padding ?? const EdgeInsets.fromLTRB(20, 16, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  );
}

/// Standard async section: loading, error with retry, data builder.
class LiveAsync<T> extends StatelessWidget {
  const LiveAsync({
    super.key,
    required this.value,
    required this.retry,
    required this.builder,
    this.loadingLabel = 'Loading…',
  });

  final AsyncValue<T> value;
  final VoidCallback retry;
  final Widget Function(T data) builder;
  final String loadingLabel;

  @override
  Widget build(BuildContext context) => value.when(
    data: builder,
    loading: () => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: LoadingPanel(label: loadingLabel),
    ),
    error: (error, _) => ErrorPanel(error, retry: retry),
  );
}

class LiveMetricGrid extends StatelessWidget {
  const LiveMetricGrid({super.key, required this.metrics});
  final List<(String, String)> metrics;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 24,
    runSpacing: 14,
    children: [for (final (label, value) in metrics) Metric(label, value)],
  );
}

class LiveBadge extends StatelessWidget {
  const LiveBadge({super.key, required this.label, this.tone});
  final String label;
  final Color? tone;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: (tone ?? Theme.of(context).colorScheme.primary).withValues(
        alpha: 0.12,
      ),
      borderRadius: BorderRadius.circular(999),
      border: Border.all(
        color: (tone ?? Theme.of(context).colorScheme.primary).withValues(
          alpha: 0.4,
        ),
      ),
    ),
    child: Text(label, style: Theme.of(context).textTheme.labelMedium),
  );
}

String observationalSummary(ConditionsDto? conditions) {
  if (conditions == null) return 'No conditions reported.';
  if (conditions.status == 'unavailable') {
    return conditions.reason ??
        'Conditions are unavailable for this site and time.';
  }
  if (conditions.status == 'ambiguous') {
    return 'Conditions are ambiguous. Treat missing values as unknown.';
  }
  final m = conditions.measurements;
  if (m == null) return 'Conditions available without measurements.';
  final parts = <String>[
    if (m.cloudCoverPct != null) '${m.cloudCoverPct}% cloud',
    if (m.windSpeedKmh case final wind?) '${wind.toStringAsFixed(1)} km/h wind',
    if (m.temperatureC case final temperature?)
      '${temperature.toStringAsFixed(1)} °C',
    if (m.humidityPct != null) '${m.humidityPct}% humidity',
    if (m.seeingArcsec case final seeing?)
      '${seeing.toStringAsFixed(1)}″ seeing',
  ];
  return parts.isEmpty
      ? 'Conditions available without measurements.'
      : parts.join(' · ');
}

String baselineSummary(BaselineDto baseline) => switch (baseline.status) {
  'organizerEstimate' => [
    'Organizer estimate',
    if (baseline.estimatedBortle != null) 'Bortle ${baseline.estimatedBortle}',
    if (baseline.source != null) 'Source: ${baseline.source}',
  ].join(' · '),
  'atlasEstimate' => [
    'Atlas estimate',
    if (baseline.brightnessMagPerArcsec2 != null)
      '${baseline.brightnessMagPerArcsec2!.toStringAsFixed(2)} mag/arcsec²',
    if (baseline.referenceDate != null)
      'Reference ${liveDate(baseline.referenceDate, time: false)}',
  ].join(' · '),
  _ =>
    baseline.reason == null
        ? 'No baseline estimate is available.'
        : 'No baseline estimate: ${baseline.reason}.',
};
