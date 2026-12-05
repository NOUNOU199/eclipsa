import 'package:astrogaze/core/api_client.dart';
import 'package:astrogaze/features/staging/api_models.dart';
import 'package:astrogaze/features/staging/live_api.dart';
import 'package:astrogaze/features/staging/live_plans.dart';
import 'package:astrogaze/shared/repositories.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

SavedPlanDto _plan(int version) => decodeSavedPlan({
  'id': 'plan-1',
  'createdAt': '2026-12-05T19:00:00Z',
  'inputVersion': version,
  'timeZone': 'Africa/Algiers',
  'targets': <Object?>[],
  'gearSnapshots': <Object?>[],
});

class _ConflictLiveApi extends LiveApi {
  _ConflictLiveApi() : super(ApiClient(Dio(), const NoAccessToken()));

  int reads = 0;
  int patches = 0;

  @override
  Future<SavedPlanDto> plan(String observerId, String planId) async {
    reads++;
    return _plan(reads);
  }

  @override
  Future<SavedPlanDto> patchPlan(
    String observerId,
    String planId,
    Json body,
  ) async {
    patches++;
    throw const FeatureException(
      'Plan version changed. Retrieve the plan before retrying.',
      statusCode: 409,
    );
  }
}

void main() {
  testWidgets('a stale plan patch reloads the latest version', (tester) async {
    final api = _ConflictLiveApi();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [liveApiProvider.overrideWithValue(api)],
        child: const MaterialApp(
          home: LivePlanPage(observerId: 'observer-1', planId: 'plan-1'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Version 1'), findsOneWidget);
    expect(find.byType(FilledButton), findsWidgets);

    final save = find.widgetWithText(FilledButton, 'Save plan inputs');
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(api.patches, 1);
    expect(api.reads, 2);
    expect(find.text('Version 2'), findsOneWidget);
    expect(find.textContaining('changed on another device'), findsOneWidget);
  });
}
