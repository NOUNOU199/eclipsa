import 'package:astrogaze/core/api_client.dart';
import 'package:astrogaze/features/explore/darkness_service.dart';
import 'package:astrogaze/shared/models.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const point = Coordinates(36.42123456, 2.87123456);
  const baseUrl = 'https://api.example.test/api/v1';

  Future<DarknessReading> lookup(Map<String, Object?> response) async {
    final dio = Dio(BaseOptions(baseUrl: baseUrl));
    addTearDown(dio.close);
    RequestOptions? sent;
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          sent = request;
          handler.resolve(
            Response(requestOptions: request, data: response, statusCode: 200),
          );
        },
      ),
    );
    final container = ProviderContainer.test(
      overrides: [
        apiBaseUrlProvider.overrideWithValue(baseUrl),
        apiClientProvider.overrideWithValue(
          ApiClient(dio, const NoAccessToken()),
        ),
      ],
    );
    final provider = darknessReadingProvider(point);
    container.listen(provider, (_, _) {});
    final reading = await container.read(provider.future);
    expect(sent?.uri.path, '/api/v1/darkness');
    expect(sent?.uri.queryParameters, {
      'lat': point.latitude.toString(),
      'lon': point.longitude.toString(),
    });
    return reading;
  }

  test('loads the organizer estimate at the exact coordinates', () async {
    final result = await lookup({
      'status': 'organizerEstimate',
      'source': 'dark-sky catalogue',
      'estimatedBortle': 4,
    });
    expect(result.baseline.bortle, 4);
    expect(result.baseline.source, DataSource.estimated);
    expect(result.baseline.explanation, contains('dark-sky catalogue'));
    expect(result.atmosphere, isNull);
  });

  test('keeps atlas brightness separate from Bortle', () async {
    final result = await lookup({
      'status': 'atlasEstimate',
      'brightnessMagPerArcsec2': 21,
      'referenceDate': '2026-01-01',
    });
    expect(result.baseline.brightness, 21);
    expect(result.baseline.bortle, isNull);
    expect(result.baseline.explanation, contains('2026-01-01'));
  });

  test('unknown coverage keeps measurements unavailable', () async {
    final result = await lookup({
      'status': 'unknown',
      'reason': 'outsideMapCoverage',
    });
    expect(result.baseline.source, DataSource.unavailable);
    expect(result.baseline.bortle, isNull);
    expect(result.baseline.brightness, isNull);
    expect(result.baseline.explanation, contains('outside'));
  });
}
