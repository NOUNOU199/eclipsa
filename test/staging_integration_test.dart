import 'dart:async';

import 'package:astrogaze/core/api_client.dart';
import 'package:astrogaze/features/staging/staging_app.dart';
import 'package:astrogaze/features/staging/staging_auth.dart';
import 'package:astrogaze/shared/repositories.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

const _empty = {
  'activePlan': null,
  'activeTrip': null,
  'savedPlans': [],
  'latestTrip': null,
  'latestSession': null,
  'followedActivity': {'items': [], 'nextCursor': null},
};

final _populated = {
  ..._empty,
  'savedPlans': [
    {
      'id': '157870a2-e304-45f2-ab0c-ab5afd0a7031',
      'createdAt': '2026-12-01T12:30:00Z',
      'inputVersion': 2,
    },
  ],
  'latestTrip': {
    'phase': 'cancelled',
    'createdAt': '2026-12-02T19:00:00Z',
    'finishedAt': '2026-12-02T19:15:00Z',
    'session': null,
  },
  'latestSession': {
    'session': {
      'startedAt': '2026-12-01T21:00:00Z',
      'recordedActiveSeconds': 2400.5,
    },
  },
};

class _FakeAuth implements StagingAuth {
  final changes = StreamController<String?>.broadcast();
  final authEvents = StreamController<StagingAuthEvent>.broadcast();
  @override
  AccessSession? currentSession;
  bool acceptRenewal = true;
  int renewals = 0;
  int discards = 0;
  int confirmationsResent = 0;
  int recoveryRequests = 0;
  int passwordUpdates = 0;
  int emailUpdates = 0;
  int globalSignOuts = 0;
  String? registeredEmail;
  bool autoConfirmRegistration = false;
  String? lastPassword;

  @override
  Stream<String?> get observerChanges => Stream.multi((events) {
    final subscription = changes.stream.listen(events.add);
    events.onCancel = subscription.cancel;
    events.add(currentSession?.observerId);
  });

  @override
  Stream<StagingAuthEvent> get events => authEvents.stream;

  @override
  String? get email => currentSession == null ? null : 'observer@example.test';

  @override
  bool get emailVerified => currentSession != null;

  @override
  DateTime? get sessionExpiresAt => currentSession == null
      ? null
      : DateTime.now().add(const Duration(hours: 1));

  @override
  Future<void> signIn(String email, String password) async {
    final observerId = email.split('@').first;
    currentSession = (observerId: observerId, token: observerId);
    changes.add(observerId);
  }

  @override
  Future<RegistrationResult> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    registeredEmail = email;
    if (autoConfirmRegistration) {
      await signIn(email, password);
      return (needsConfirmation: false, email: email);
    }
    return (needsConfirmation: true, email: email);
  }

  @override
  Future<void> resendConfirmation(String email) async {
    confirmationsResent++;
  }

  @override
  Future<void> requestPasswordReset(String email) async {
    recoveryRequests++;
  }

  @override
  Future<void> updatePassword(
    String password, {
    String? currentPassword,
  }) async {
    passwordUpdates++;
    lastPassword = password;
  }

  @override
  Future<void> updateEmail(String email) async {
    emailUpdates++;
  }

  @override
  bool get mfaChallengeRequired => false;

  @override
  Future<List<MfaFactorInfo>> mfaFactors() async => const [];

  @override
  Future<MfaEnrollmentInfo> enrollMfa() async => (
    factorId: 'factor-1',
    secret: 'secret',
    uri: 'otpauth://totp/test',
    qrCode: '',
  );

  @override
  Future<void> verifyMfaEnrollment(String factorId, String code) async {}

  @override
  Future<void> verifyMfaChallenge(String code) async {}

  @override
  Future<void> unenrollMfa(String factorId) async {}

  @override
  Future<void> signOut() async {
    currentSession = null;
    changes.add(null);
  }

  @override
  Future<void> signOutEverywhere() async {
    globalSignOuts++;
    await signOut();
  }

  @override
  Future<AccessSession?> renew(AccessSession rejected) async {
    renewals++;
    if (!acceptRenewal) {
      await discard(rejected);
      return null;
    }
    return currentSession = (observerId: rejected.observerId, token: 'renewed');
  }

  @override
  Future<void> discard(AccessSession rejected) async {
    if (currentSession != rejected) return;
    discards++;
    await signOut();
  }
}

Dio _dio((int, Object?) Function(RequestOptions) respond) {
  final dio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'));
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (request, handler) {
        final (status, data) = respond(request);
        final response = Response(
          requestOptions: request,
          statusCode: status,
          data: data,
        );
        if (status == 200) {
          handler.resolve(response);
        } else {
          handler.reject(
            DioException.badResponse(
              statusCode: status,
              requestOptions: request,
              response: response,
            ),
          );
        }
      },
    ),
  );
  addTearDown(dio.close);
  return dio;
}

void main() {
  late _FakeAuth auth;
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    auth = _FakeAuth();
    addTearDown(auth.changes.close);
    addTearDown(auth.authEvents.close);
  });

  test(
    'an authenticated read retries a 401 once with the renewed token',
    () async {
      await auth.signIn('observer@example.test', 'password');
      final headers = <Object?>[];
      final api = ApiClient(
        _dio((request) {
          final authorization = request.headers['Authorization'];
          headers.add(authorization);
          return authorization == 'Bearer observer' ? (401, null) : (200, 'ok');
        }),
        auth,
      );

      final result = await api.request(
        '/me/dashboard',
        (body) => body as String,
        observerId: 'observer',
      );

      expect(result, 'ok');
      expect(headers, ['Bearer observer', 'Bearer renewed']);
      expect(auth.renewals, 1);
    },
  );

  test('a request timeout is retryable by the offline event queue', () async {
    await auth.signIn('observer@example.test', 'password');
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) => handler.reject(
          DioException(
            requestOptions: request,
            type: DioExceptionType.receiveTimeout,
          ),
        ),
      ),
    );
    addTearDown(dio.close);
    final api = ApiClient(dio, auth);

    await expectLater(
      api.request('/me/dashboard', (body) => body, observerId: 'observer'),
      throwsA(
        isA<FeatureException>()
            .having((error) => error.transient, 'transient', isTrue)
            .having((error) => error.message, 'message', contains('timed out')),
      ),
    );
  });

  test('a second 401 clears the rejected session and stops retrying', () async {
    await auth.signIn('observer@example.test', 'password');
    var requests = 0;
    final api = ApiClient(
      _dio((_) {
        requests++;
        return (401, null);
      }),
      auth,
    );

    await expectLater(
      api.request('/me/dashboard', (body) => body, observerId: 'observer'),
      throwsA(isA<FeatureException>()),
    );
    expect(requests, 2);
    expect(auth.renewals, 1);
    expect(auth.discards, 1);
    expect(auth.currentSession, isNull);
  });

  test('failed renewal does not retry a rejected dashboard request', () async {
    await auth.signIn('observer@example.test', 'password');
    auth.acceptRenewal = false;
    var requests = 0;
    final api = ApiClient(
      _dio((_) {
        requests++;
        return (401, null);
      }),
      auth,
    );

    await expectLater(
      api.request('/me/dashboard', (body) => body, observerId: 'observer'),
      throwsA(isA<FeatureException>()),
    );
    expect(requests, 1);
    expect(auth.currentSession, isNull);
  });

  testWidgets(
    'staging opens the right dashboard after sign-in and account switch',
    (tester) async {
      final paths = <String>[];
      final api = ApiClient(
        _dio((request) {
          paths.add(request.uri.path);
          final token = request.headers['Authorization'];
          if (request.uri.path.endsWith('/health')) {
            expect(token, isNull);
            return (200, {'status': 'ok'});
          }
          if (request.uri.path.endsWith('/me/notifications')) {
            return (
              200,
              {
                'items': <Object?>[],
                'unreadCount': token == 'Bearer existing' ? 2 : 0,
              },
            );
          }
          if (request.uri.path.startsWith('/api/v1/plans/')) {
            expect(token, 'Bearer existing');
            return (
              200,
              {
                'id': '157870a2-e304-45f2-ab0c-ab5afd0a7031',
                'createdAt': '2026-12-01T12:30:00Z',
                'inputVersion': 3,
                'timeZone': 'Africa/Algiers',
                'targets': [{}],
                'siteSelection': {'mode': 'nearby'},
              },
            );
          }
          return (200, token == 'Bearer existing' ? _populated : _empty);
        }),
        auth,
      );

      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            stagingAuthProvider.overrideWithValue(auth),
            apiClientProvider.overrideWithValue(api),
          ],
          child: const StagingEntry(),
        ),
      );
      await tester.pumpAndSettle();

      Future<void> signIn(String email) async {
        final landingAction = find.widgetWithText(FilledButton, 'Sign in');
        await tester.ensureVisible(landingAction);
        await tester.tap(landingAction);
        await tester.pumpAndSettle();
        final inputs = find.byType(TextFormField);
        await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
        await tester.pumpAndSettle();
        expect(find.text('Enter your email.'), findsOneWidget);
        expect(find.text('Enter your password.'), findsOneWidget);
        await tester.tap(find.byTooltip('Show password'));
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<EditableText>(find.byType(EditableText).last)
              .obscureText,
          isFalse,
        );
        await tester.enterText(inputs.first, email);
        await tester.enterText(inputs.last, 'test-password');
        await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
        await tester.pumpAndSettle();
      }

      await signIn('existing@example.test');
      expect(find.text('Saved plans'), findsOneWidget);
      expect(find.text('Cancelled'), findsOneWidget);
      expect(find.text('40 min observing'), findsOneWidget);
      expect(
        find.descendant(of: find.byType(Badge), matching: find.text('2')),
        findsOneWidget,
      );
      expect(paths, [
        '/api/v1/health',
        '/api/v1/me/notifications',
        '/api/v1/me/dashboard',
      ]);

      await tester.tap(find.byType(ExpansionTile));
      await tester.pumpAndSettle();
      expect(find.text('Current version'), findsOneWidget);
      expect(find.text('Africa/Algiers'), findsOneWidget);
      expect(
        find.textContaining('157870a2', findRichText: true),
        findsOneWidget,
      );

      await tester.tap(find.text('Sign out'));
      await tester.pumpAndSettle();
      expect(find.text('Sign out?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Sign out'));
      await tester.pumpAndSettle();
      await signIn('new@example.test');
      expect(find.text('Your dashboard is empty'), findsOneWidget);
      expect(find.textContaining('157870a2', findRichText: true), findsNothing);
      expect(find.byType(Badge), findsNothing);
      expect(paths, [
        '/api/v1/health',
        '/api/v1/me/notifications',
        '/api/v1/me/dashboard',
        '/api/v1/plans/157870a2-e304-45f2-ab0c-ab5afd0a7031',
        '/api/v1/health',
        '/api/v1/me/notifications',
        '/api/v1/me/dashboard',
      ]);
    },
  );
}
