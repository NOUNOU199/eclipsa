import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../shared/models.dart';
import '../../shared/providers.dart';

typedef DarknessReading = ({SkyDarkness baseline, String? atmosphere});

final darknessReadingProvider = FutureProvider.autoDispose
    .family<DarknessReading, Coordinates>((ref, point) async {
      if (ref.watch(apiBaseUrlProvider).isEmpty) {
        final local = await ref
            .watch(locationRepositoryProvider)
            .evaluate(point);
        return (baseline: local.darkness, atmosphere: local.atmosphere.summary);
      }

      final cancelToken = CancelToken();
      ref.onDispose(cancelToken.cancel);
      final baseline = await ref
          .watch(apiClientProvider)
          .request(
            '/darkness',
            _decodeBaseline,
            query: {'lat': point.latitude, 'lon': point.longitude},
            cancelToken: cancelToken,
          );
      return (baseline: baseline, atmosphere: null);
    }, retry: serviceRetry);

SkyDarkness _decodeBaseline(Object? body) {
  final data = body as Map<String, dynamic>;
  final status = data['status'] as String;
  final explanation = switch (status) {
    'organizerEstimate' =>
      'Baseline estimate from the organizer’s site catalogue.',
    'atlasEstimate' => 'Baseline sky brightness estimated at the zenith.',
    'unknown' => switch (data['reason']) {
      'outsideMapCoverage' =>
        'These coordinates are outside the sky atlas coverage.',
      'mapUnavailable' => 'The sky atlas is temporarily unavailable.',
      _ => 'No baseline darkness estimate is available for these coordinates.',
    },
    _ => throw FormatException('Unknown baseline status: $status'),
  };
  final source = data['source'] as String?;
  final referenceDate = data['referenceDate'] as String?;
  return SkyDarkness(
    source: status == 'unknown' ? DataSource.unavailable : DataSource.estimated,
    bortle: status == 'organizerEstimate'
        ? data['estimatedBortle'] as int?
        : null,
    brightness: status == 'atlasEstimate'
        ? (data['brightnessMagPerArcsec2'] as num?)?.toDouble()
        : null,
    explanation: [
      explanation,
      if (source != null) 'Source: $source.',
      if (referenceDate != null) 'Reference date: $referenceDate.',
    ].join(' '),
  );
}
