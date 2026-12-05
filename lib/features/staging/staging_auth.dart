import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/api_client.dart';
import '../../shared/repositories.dart';

enum StagingAuthEventType {
  initialSession,
  signedIn,
  signedOut,
  passwordRecovery,
  userUpdated,
  mfaChallengeVerified,
  error,
}

typedef StagingAuthEvent = ({
  StagingAuthEventType type,
  String? observerId,
  Object? error,
});

typedef RegistrationResult = ({bool needsConfirmation, String email});

typedef MfaFactorInfo = ({
  String id,
  String? friendlyName,
  bool verified,
  DateTime? createdAt,
});

typedef MfaEnrollmentInfo = ({
  String factorId,
  String secret,
  String uri,
  String qrCode,
});

abstract interface class StagingAuth implements AccessTokenSource {
  Stream<String?> get observerChanges;

  /// Lifecycle events used for deep-link recovery and link-error handling.
  Stream<StagingAuthEvent> get events;

  String? get email;
  bool get emailVerified;
  DateTime? get sessionExpiresAt;

  /// True when the account has a verified factor but this session is only AAL1.
  bool get mfaChallengeRequired;

  Future<void> signIn(String email, String password);
  Future<RegistrationResult> register({
    required String fullName,
    required String email,
    required String password,
  });
  Future<void> resendConfirmation(String email);
  Future<void> requestPasswordReset(String email);
  Future<void> updatePassword(String password, {String? currentPassword});
  Future<void> updateEmail(String email);
  Future<void> signOut();
  Future<void> signOutEverywhere();
  Future<List<MfaFactorInfo>> mfaFactors();
  Future<MfaEnrollmentInfo> enrollMfa();
  Future<void> verifyMfaEnrollment(String factorId, String code);
  Future<void> verifyMfaChallenge(String code);
  Future<void> unenrollMfa(String factorId);
}

final stagingAuthProvider = Provider<StagingAuth>(
  (ref) => throw StateError('Staging Auth has not been initialized.'),
);

final stagingObserverProvider = StreamProvider<String?>((ref) {
  final auth = ref.watch(stagingAuthProvider);
  return auth.observerChanges.distinct();
});

class SupabaseStagingAuth implements StagingAuth {
  const SupabaseStagingAuth(this._auth, {this.authRedirectUrl = ''});

  final GoTrueClient _auth;
  final String authRedirectUrl;

  String? get _redirectTo => authRedirectUrl.isEmpty ? null : authRedirectUrl;

  @override
  AccessSession? get currentSession {
    final session = _auth.currentSession;
    if (session == null) return null;
    return (observerId: session.user.id, token: session.accessToken);
  }

  @override
  String? get email => _auth.currentUser?.email;

  @override
  bool get emailVerified => _auth.currentUser?.emailConfirmedAt != null;

  @override
  DateTime? get sessionExpiresAt {
    final expiresAt = _auth.currentSession?.expiresAt;
    return expiresAt == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(expiresAt * 1000);
  }

  @override
  bool get mfaChallengeRequired {
    final level = _auth.mfa.getAuthenticatorAssuranceLevel();
    return level.currentLevel == AuthenticatorAssuranceLevels.aal1 &&
        level.nextLevel == AuthenticatorAssuranceLevels.aal2;
  }

  @override
  Stream<String?> get observerChanges => Stream.multi((events) {
    final subscription = _auth.onAuthStateChange.listen(
      (_) => events.add(currentSession?.observerId),
      // Invalid/expired links are surfaced on [events]; they must not tear
      // down the session observer and replace the app with an error panel.
      onError: (_, _) => events.add(currentSession?.observerId),
    );
    events.onCancel = subscription.cancel;
    events.add(currentSession?.observerId);
  });

  @override
  Stream<StagingAuthEvent> get events => Stream.multi((controller) {
    final subscription = _auth.onAuthStateChange.listen(
      (state) {
        controller.add((
          type: switch (state.event) {
            AuthChangeEvent.initialSession =>
              StagingAuthEventType.initialSession,
            AuthChangeEvent.signedIn => StagingAuthEventType.signedIn,
            AuthChangeEvent.signedOut => StagingAuthEventType.signedOut,
            AuthChangeEvent.passwordRecovery =>
              StagingAuthEventType.passwordRecovery,
            AuthChangeEvent.userUpdated => StagingAuthEventType.userUpdated,
            AuthChangeEvent.mfaChallengeVerified =>
              StagingAuthEventType.mfaChallengeVerified,
            AuthChangeEvent.tokenRefreshed => StagingAuthEventType.userUpdated,
            _ => StagingAuthEventType.userUpdated,
          },
          observerId: state.session?.user.id,
          error: null,
        ));
      },
      onError: (Object error, StackTrace _) {
        controller.add((
          type: StagingAuthEventType.error,
          observerId: currentSession?.observerId,
          error: error,
        ));
      },
      onDone: controller.close,
    );
    controller.onCancel = subscription.cancel;
  });

  @override
  Future<void> signIn(String email, String password) async {
    try {
      await _auth.signInWithPassword(email: email, password: password);
    } on AuthException catch (error) {
      throw _mapAuthError(error);
    }
  }

  @override
  Future<RegistrationResult> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    try {
      final response = await _auth.signUp(
        email: email,
        password: password,
        data: {'full_name': fullName.trim()},
        emailRedirectTo: _redirectTo,
      );
      return (needsConfirmation: response.session == null, email: email);
    } on AuthException catch (error) {
      throw _mapAuthError(error);
    }
  }

  @override
  Future<void> resendConfirmation(String email) async {
    try {
      await _auth.resend(
        email: email,
        type: OtpType.signup,
        emailRedirectTo: _redirectTo,
      );
    } on AuthException catch (error) {
      throw _mapAuthError(error);
    }
  }

  @override
  Future<void> requestPasswordReset(String email) async {
    try {
      await _auth.resetPasswordForEmail(email, redirectTo: _redirectTo);
    } on AuthException catch (error) {
      throw _mapAuthError(error);
    }
  }

  @override
  Future<void> updatePassword(
    String password, {
    String? currentPassword,
  }) async {
    try {
      await _auth.updateUser(
        UserAttributes(password: password, currentPassword: currentPassword),
      );
    } on AuthException catch (error) {
      throw _mapAuthError(error);
    }
  }

  @override
  Future<void> updateEmail(String email) async {
    try {
      await _auth.updateUser(
        UserAttributes(email: email),
        emailRedirectTo: _redirectTo,
      );
    } on AuthException catch (error) {
      throw _mapAuthError(error);
    }
  }

  @override
  Future<void> signOut() => _signOut(SignOutScope.local);

  @override
  Future<void> signOutEverywhere() => _signOut(SignOutScope.global);

  Future<void> _signOut(SignOutScope scope) async {
    try {
      await _auth.signOut(scope: scope);
    } on AuthException {
      if (currentSession != null) {
        throw const FeatureException('Could not sign out. Try again.');
      }
    } catch (_) {
      if (currentSession != null) {
        throw const FeatureException('Could not sign out. Try again.');
      }
    }
  }

  @override
  Future<List<MfaFactorInfo>> mfaFactors() async {
    try {
      final result = await _auth.mfa.listFactors();
      return [
        for (final factor in result.all)
          (
            id: factor.id,
            friendlyName: factor.friendlyName,
            verified: factor.status == FactorStatus.verified,
            createdAt: factor.createdAt,
          ),
      ];
    } on AuthException catch (error) {
      throw _mapAuthError(error);
    } catch (_) {
      throw const FeatureException(
        'MFA status is unavailable for this account.',
      );
    }
  }

  @override
  Future<MfaEnrollmentInfo> enrollMfa() async {
    try {
      final factor = await _auth.mfa.enroll(
        factorType: FactorType.totp,
        friendlyName: 'AstroGaze authenticator',
      );
      final totp = factor.totp;
      if (totp == null) {
        throw const FeatureException(
          'The authenticator setup response was incomplete.',
        );
      }
      return (
        factorId: factor.id,
        secret: totp.secret,
        uri: totp.uri,
        qrCode: totp.qrCode,
      );
    } on AuthException catch (error) {
      throw _mapAuthError(error);
    }
  }

  @override
  Future<void> verifyMfaEnrollment(String factorId, String code) async {
    try {
      await _auth.mfa.challengeAndVerify(factorId: factorId, code: code);
    } on AuthException catch (error) {
      throw _mapAuthError(error);
    }
  }

  @override
  Future<void> verifyMfaChallenge(String code) async {
    final factors = _auth.currentUser?.factors ?? const [];
    final factor = factors
        .where(
          (item) =>
              item.factorType == FactorType.totp &&
              item.status == FactorStatus.verified,
        )
        .firstOrNull;
    if (factor == null) {
      throw const FeatureException('No verified authenticator is enrolled.');
    }
    try {
      await _auth.mfa.challengeAndVerify(factorId: factor.id, code: code);
    } on AuthException catch (error) {
      throw _mapAuthError(error);
    }
  }

  @override
  Future<void> unenrollMfa(String factorId) async {
    try {
      await _auth.mfa.unenroll(factorId);
    } on AuthException catch (error) {
      throw _mapAuthError(error);
    }
  }

  @override
  Future<AccessSession?> renew(AccessSession rejected) async {
    final session = currentSession;
    if (session?.observerId != rejected.observerId) return null;
    if (session != rejected) return session;
    try {
      await _auth.refreshSession();
    } on AuthRetryableFetchException {
      throw const FeatureException('Could not renew your session. Try again.');
    } on AuthException {
      await discard(rejected);
      return null;
    }
    final refreshed = currentSession;
    return refreshed?.observerId == rejected.observerId ? refreshed : null;
  }

  @override
  Future<void> discard(AccessSession rejected) async {
    if (currentSession == rejected) await signOut();
  }

  FeatureException _mapAuthError(AuthException error) => switch (error.code) {
    'invalid_credentials' => const FeatureException(
      'Check your email and password, then try again.',
    ),
    'email_not_confirmed' => const FeatureException(
      'Confirm your email before signing in.',
    ),
    'user_already_exists' || 'email_exists' => const FeatureException(
      'An account with this email already exists. Sign in or reset your password.',
    ),
    'weak_password' => const FeatureException(
      'Choose a stronger password with at least 8 characters.',
    ),
    'same_password' => const FeatureException(
      'Choose a password different from your current password.',
    ),
    'email_address_invalid' || 'validation_failed' => const FeatureException(
      'Check the email address and password, then try again.',
    ),
    'over_email_send_rate_limit' ||
    'over_request_rate_limit' => const FeatureException(
      'Too many requests. Wait a moment before trying again.',
    ),
    'signup_disabled' => const FeatureException(
      'New account registration is unavailable right now.',
    ),
    'session_not_found' || 'refresh_token_not_found' => const FeatureException(
      'Your session has expired. Sign in again.',
    ),
    _ => const FeatureException(
      'Authentication could not be completed. Try again.',
    ),
  };
}
