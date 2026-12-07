import 'dart:convert';

import 'package:astrogaze/app/sign_in.dart';
import 'package:astrogaze/core/api_client.dart';
import 'package:astrogaze/features/explore/field_report.dart';
import 'package:astrogaze/integration/hosted_workspace.dart';
import 'package:astrogaze/shared/models.dart';
import 'package:astrogaze/shared/providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

const _user = {
  'id': 'observer',
  'app_metadata': <String, dynamic>{},
  'user_metadata': <String, dynamic>{},
  'aud': 'authenticated',
  'created_at': '2026-12-01T00:00:00Z',
};

/// An Auth client that records each request and answers like local Supabase.
sb.GoTrueClient _auth(List<http.Request> calls) => sb.GoTrueClient(
  url: 'https://example.invalid/auth/v1',
  autoRefreshToken: false,
  flowType: sb.AuthFlowType.implicit,
  httpClient: MockClient((request) async {
    calls.add(request);
    final body = switch (request.url.pathSegments.last) {
      'recover' || 'logout' => <String, dynamic>{},
      'user' => _user,
      'verify' => {
        'access_token': 'placeholder',
        'refresh_token': 'placeholder',
        'token_type': 'bearer',
        'expires_in': 3600,
        'user': _user,
      },
      _ => throw StateError('Unexpected ${request.url}'),
    };
    return http.Response(jsonEncode(body), 200, request: request);
  }),
);

void _useMemoryPreferences() {
  final previous = SharedPreferencesAsyncPlatform.instance;
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  addTearDown(() => SharedPreferencesAsyncPlatform.instance = previous);
}

Widget _screen(Widget child) => MaterialApp(
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

Finder _field(String key) => find.byKey(ValueKey(key));

Future<void> _tap(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label).last);
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('creating an account checks the fields like the web', (
    tester,
  ) async {
    _useMemoryPreferences();
    final calls = <http.Request>[];
    final auth = _auth(calls);
    addTearDown(auth.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [hostedAuthProvider.overrideWithValue(auth)],
        child: _screen(const SignInPanel()),
      ),
    );

    await _tap(tester, 'Create an account');
    await tester.enterText(_field('email'), 'not-an-email');
    await tester.enterText(_field('password'), 'short');
    await _tap(tester, 'Create account');

    expect(find.text('Enter at least 2 characters.'), findsOneWidget);
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(find.text('Use at least 8 characters.'), findsOneWidget);
    expect(calls, isEmpty);
  });

  testWidgets('a password is reset with the emailed code', (tester) async {
    _useMemoryPreferences();
    final appCalls = <http.Request>[];
    final recoveryCalls = <http.Request>[];
    final auth = _auth(appCalls);
    addTearDown(auth.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          hostedAuthProvider.overrideWithValue(auth),
          recoveryAuthProvider.overrideWithValue(() => _auth(recoveryCalls)),
        ],
        child: _screen(const SignInPanel()),
      ),
    );

    await _tap(tester, 'Forgot password?');
    await tester.enterText(_field('email'), 'observer@example.com');
    await _tap(tester, 'Send code');
    await tester.enterText(_field('code'), '123456');
    await tester.enterText(_field('password'), 'new-password-1');
    await _tap(tester, 'Update password');

    expect(find.text('Password updated. Log in with it.'), findsOneWidget);
    expect(recoveryCalls.map((call) => call.url.pathSegments.last), [
      'recover',
      'verify',
      'user',
      'logout',
    ]);
    // The recovery session never reaches the app's own Auth client.
    expect(appCalls, isEmpty);
    expect(auth.currentSession, isNull);
  });

  testWidgets('a field report sends every answer for the chosen spot', (
    tester,
  ) async {
    _useMemoryPreferences();
    final auth = _auth([]);
    addTearDown(auth.dispose);
    final sent = <Object?>[];
    final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid/api/v1'));
    addTearDown(dio.close);
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          final Object data = switch (request.path) {
            '/darkness/quiz' => {
              'version': 'v1',
              'questions': [
                for (final id in ['Q1', 'Q2'])
                  {
                    'q_id': id,
                    'question': 'Question $id',
                    'options': [
                      {'text': '$id dark', 'bortle_score': 2},
                      {'text': '$id bright', 'bortle_score': 8},
                    ],
                  },
              ],
            },
            '/darkness/reports' => {'id': 'report', 'low': 2, 'high': 8},
            _ => throw StateError('Unexpected ${request.path}'),
          };
          if (request.method == 'POST') sent.add(request.data);
          handler.resolve(
            Response(requestOptions: request, data: data, statusCode: 200),
          );
        },
      ),
    );
    final workspace = HostedWorkspace(
      ApiClient(dio, const NoAccessToken()),
      auth,
      SharedPreferencesAsync(),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [hostedWorkspaceProvider.overrideWithValue(workspace)],
        child: _screen(const FieldReportSection(Coordinates(36.4, 2.9))),
      ),
    );
    await tester.pumpAndSettle();

    await _tap(tester, 'Q1 dark');
    await _tap(tester, 'Save field report');
    expect(find.text('Answer every question before saving.'), findsOneWidget);
    expect(sent, isEmpty);

    await _tap(tester, 'Q2 bright');
    await _tap(tester, 'Save field report');
    expect(find.text('Report saved · Estimated Bortle 2–8'), findsOneWidget);
    final body = sent.single! as Map;
    expect(body['answers'], {'Q1': 0, 'Q2': 1});
    expect([body['lat'], body['lon'], body['version']], [36.4, 2.9, 'v1']);
  });
}
