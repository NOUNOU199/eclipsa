import 'dart:convert';

import 'package:astrogaze/core/api_client.dart';
import 'package:astrogaze/integration/contracts.dart';
import 'package:astrogaze/integration/hosted_workspace.dart';
import 'package:astrogaze/shared/models.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('uses backend option and plan version when saving a trip', () async {
    final previous = SharedPreferencesAsyncPlatform.instance;
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = previous);
    final auth = sb.GoTrueClient(
      url: 'https://example.invalid/auth/v1',
      autoRefreshToken: false,
    );
    addTearDown(auth.dispose);
    await auth.setInitialSession(
      jsonEncode({
        'access_token': 'placeholder',
        'refresh_token': 'placeholder',
        'token_type': 'bearer',
        'expires_in': 3600,
        'user': {
          'id': 'observer',
          'app_metadata': {},
          'user_metadata': {},
          'aud': 'authenticated',
          'created_at': '2026-12-01T00:00:00Z',
        },
      }),
    );
    final calls = <RequestOptions>[];
    final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid/api/v1'));
    addTearDown(dio.close);
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          calls.add(request);
          final result = switch (request.path) {
            '/plans' => {'id': 'plan', 'inputVersion': 3},
            '/plans/plan/recommendations' => {
              'id': 'comparison',
              'plan': {
                'targets': [
                  {'id': 'request-id', 'targetId': 'catalogue-id'},
                ],
              },
              'options': [
                {
                  'id': 'option',
                  'site': {'name': 'Ridge', 'lat': 36, 'lon': 3},
                  'slots': [
                    {
                      'kind': 'observe',
                      'planTargetId': 'request-id',
                      'startsAt': '2026-12-05T22:00:00Z',
                      'endsAt': '2026-12-05T22:20:00Z',
                    },
                  ],
                },
              ],
            },
            '/plans/plan/trips' => {'id': 'trip', 'phase': 'saved'},
            _ => throw StateError('Unexpected ${request.path}'),
          };
          handler.resolve(
            Response(requestOptions: request, data: result, statusCode: 201),
          );
        },
      ),
    );
    final workspace = HostedWorkspace(
      ApiClient(dio, const NoAccessToken()),
      auth,
      SharedPreferencesAsync(),
    );
    final requirements = ObservationRequirements(
      name: 'Ridge observing',
      origin: const Coordinates(36, 3),
      start: DateTime.utc(2026, 12, 5, 20),
      end: DateTime.utc(2026, 12, 5, 23),
    );
    final mission = ObservationMission(
      id: 'plan',
      requirements: requirements,
      targets: const [TargetRequest(targetId: 'catalogue-id')],
    );
    final run = await HostedRecommendation(workspace).recommend(mission);
    final option = run.candidates.single;
    final plan = await HostedPlanPreview().create(option);
    expect(plan.current.targets.single.targetId, 'catalogue-id');
    await workspace.save(
      mission.copyWith(
        plan: plan,
        selectedLocation: option,
        status: MissionStatus.upcoming,
      ),
    );
    expect(calls.map((call) => call.path), [
      '/plans',
      '/plans/plan/recommendations',
      '/plans/plan/trips',
    ]);
    expect(calls.last.uri.path, '/api/v1/plans/plan/trips');
    expect(calls.last.data, {
      'comparisonId': 'comparison',
      'optionId': 'option',
      'expectedVersion': 3,
    });
  });

  test('keeps unavailable measurements blank and maps known hourly values', () {
    expect(weatherFrom({}).source, DataSource.unavailable);
    final available = weatherFrom({
      'status': 'available',
      'measurements': {'cloudCoverPct': 44.8, 'humidityPct': 65},
    });
    expect(available.source, DataSource.backend);
    expect(available.cloudPercent, 45);
    expect(available.humidityPercent, 65);
    expect(available.temperatureC, isNull);
  });
}
