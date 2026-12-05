import 'dart:async';

import 'package:astrogaze/core/api_client.dart';
import 'package:astrogaze/features/staging/live_account_security.dart';
import 'package:astrogaze/features/staging/live_auth_flows.dart';
import 'package:astrogaze/features/staging/staging_app.dart';
import 'package:astrogaze/features/staging/staging_auth.dart';
import 'package:astrogaze/features/staging/staging_configuration.dart';
import 'package:astrogaze/features/staging/staging_sign_in.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class _FakeAuth implements StagingAuth {
  final changes = StreamController<String?>.broadcast();
  final authEvents = StreamController<StagingAuthEvent>.broadcast();
  @override
  AccessSession? currentSession;
  String? registeredEmail;
  int confirmationsResent = 0;
  int recoveryRequests = 0;
  int passwordUpdates = 0;
  int emailUpdates = 0;
  int globalSignOuts = 0;
  int mfaVerifications = 0;
  bool mfaRequired = false;
  bool autoConfirm = false;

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
    final id = email.split('@').first;
    currentSession = (observerId: id, token: id);
    changes.add(id);
  }

  @override
  Future<RegistrationResult> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    registeredEmail = email;
    if (autoConfirm) {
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
  }

  @override
  Future<void> updateEmail(String email) async {
    emailUpdates++;
  }

  @override
  bool get mfaChallengeRequired => mfaRequired;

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
  Future<void> verifyMfaChallenge(String code) async {
    mfaVerifications++;
  }

  @override
  Future<void> unenrollMfa(String factorId) async {}

  @override
  Future<void> signOut() async {
    currentSession = null;
    changes.add(null);
    authEvents.add((
      type: StagingAuthEventType.signedOut,
      observerId: null,
      error: null,
    ));
  }

  @override
  Future<void> signOutEverywhere() async {
    globalSignOuts++;
    await signOut();
  }

  @override
  Future<AccessSession?> renew(AccessSession rejected) async {
    return currentSession = (observerId: rejected.observerId, token: 'renewed');
  }

  @override
  Future<void> discard(AccessSession rejected) async {
    if (currentSession == rejected) await signOut();
  }
}

Future<void> _pumpPage(WidgetTester tester, Widget page, _FakeAuth auth) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [stagingAuthProvider.overrideWithValue(auth)],
      child: MaterialApp(home: page),
    ),
  );
  await tester.pumpAndSettle();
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

  test('password validators enforce length and confirmation', () {
    expect(validateEmailAddress('not-an-email'), isNotNull);
    expect(validateEmailAddress('observer@example.test'), isNull);
    expect(validateNewPassword('short'), 'Use at least 8 characters.');
    expect(validateNewPassword('long-enough'), isNull);
    expect(
      validatePasswordConfirmation('different', 'long-enough'),
      'Passwords do not match.',
    );
    expect(validatePasswordConfirmation('long-enough', 'long-enough'), isNull);
  });

  test('staging configuration validates the auth callback URL', () {
    const valid = StagingConfiguration(
      supabaseUrl: 'https://example.supabase.co',
      publishableKey: 'sb_publishable_test',
      apiBaseUrl: 'https://api.example.test/api/v1',
    );
    expect(valid.validate, returnsNormally);

    const invalid = StagingConfiguration(
      supabaseUrl: 'https://example.supabase.co',
      publishableKey: 'sb_publishable_test',
      apiBaseUrl: 'https://api.example.test/api/v1',
      authRedirectUrl: 'not a callback',
    );
    expect(invalid.validate, throwsA(isA<Exception>()));
  });

  testWidgets('registration validates fields and opens confirmation pending', (
    tester,
  ) async {
    await _pumpPage(tester, const RegistrationPage(), auth);

    final submit = find.widgetWithText(FilledButton, 'Create account');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('Enter your name.'), findsOneWidget);
    expect(find.text('Enter your email.'), findsOneWidget);
    expect(find.text('Enter a password.'), findsOneWidget);
    expect(find.text('Confirm your password.'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Full name'),
      'Ada',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'ada@example.test',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'long-enough',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Confirm password'),
      'different',
    );
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('Passwords do not match.'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Confirm password'),
      'long-enough',
    );
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(auth.registeredEmail, 'ada@example.test');
    expect(find.text('Check your inbox'), findsOneWidget);
    expect(find.textContaining('ada@example.test'), findsOneWidget);
    expect(
      find.widgetWithText(FilledButton, 'Resend confirmation email'),
      findsOneWidget,
    );
  });

  testWidgets('forgot password sends a recovery request', (tester) async {
    await _pumpPage(tester, const ForgotPasswordPage(), auth);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'observer@example.test',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Send recovery email'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(auth.recoveryRequests, 1);
    expect(find.textContaining('recovery email has been sent'), findsOneWidget);
    expect(find.textContaining('Resend in'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('reset password validates confirmation and completes', (
    tester,
  ) async {
    var completed = false;
    await _pumpPage(
      tester,
      ResetPasswordPage(
        onCompleted: () => completed = true,
        onCancel: () async {},
      ),
      auth,
    );

    await tester.enterText(
      find.widgetWithText(TextFormField, 'New password'),
      'long-enough',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Confirm new password'),
      'different',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Update password'));
    await tester.pumpAndSettle();
    expect(find.text('Passwords do not match.'), findsOneWidget);
    expect(auth.passwordUpdates, 0);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Confirm new password'),
      'long-enough',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Update password'));
    await tester.pumpAndSettle();

    expect(auth.passwordUpdates, 1);
    expect(find.text('Password updated'), findsOneWidget);
    await tester.tap(
      find.widgetWithText(FilledButton, 'Continue to AstroGaze'),
    );
    expect(completed, isTrue);
  });

  testWidgets('a password-recovery event opens the reset screen', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [stagingAuthProvider.overrideWithValue(auth)],
        child: const StagingEntry(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Sign in'), findsWidgets);

    auth.authEvents.add((
      type: StagingAuthEventType.passwordRecovery,
      observerId: 'observer',
      error: null,
    ));
    await tester.pumpAndSettle();

    expect(find.text('Choose a new password'), findsOneWidget);
    expect(find.text('Set a new password'), findsOneWidget);
  });

  testWidgets('a session that needs MFA opens the challenge before the app', (
    tester,
  ) async {
    auth.mfaRequired = true;
    await auth.signIn('observer@example.test', 'password');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [stagingAuthProvider.overrideWithValue(auth)],
        child: const StagingEntry(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Two-factor verification'), findsOneWidget);
    expect(find.text('Enter your authenticator code'), findsOneWidget);
  });

  testWidgets('MFA challenge verifies the authenticator code', (tester) async {
    var completed = false;
    await _pumpPage(
      tester,
      MfaChallengePage(onCompleted: () => completed = true),
      auth,
    );

    await tester.enterText(
      find.widgetWithText(TextField, '6-digit code'),
      '123456',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Verify code'));
    await tester.pumpAndSettle();

    expect(auth.mfaVerifications, 1);
    expect(completed, isTrue);
  });

  testWidgets('sign-in exposes registration and recovery entry points', (
    tester,
  ) async {
    await _pumpPage(tester, const ObserverSignIn(accountEnabled: true), auth);

    expect(find.text('Create an account'), findsOneWidget);
    expect(find.text('Forgot password?'), findsOneWidget);

    await tester.tap(find.text('Create an account'));
    await tester.pumpAndSettle();
    expect(find.text('Join AstroGaze'), findsOneWidget);
  });

  testWidgets('account security shows identity and signs out everywhere', (
    tester,
  ) async {
    await auth.signIn('observer@example.test', 'password');
    await _pumpPage(
      tester,
      const LiveAccountSecurityPage(observerId: 'observer'),
      auth,
    );

    expect(find.text('observer@example.test'), findsOneWidget);
    expect(find.text('Email verified'), findsOneWidget);
    expect(find.text('Sign out everywhere'), findsOneWidget);
    expect(find.text('Delete account'), findsOneWidget);

    final everywhere = find.text('Sign out everywhere');
    await tester.ensureVisible(everywhere);
    await tester.pumpAndSettle();
    await tester.tap(everywhere);
    await tester.pumpAndSettle();
    expect(find.text('Sign out everywhere?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Sign out everywhere'));
    await tester.pumpAndSettle();

    expect(auth.globalSignOuts, 1);
  });
}
