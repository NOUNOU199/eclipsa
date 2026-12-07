import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../shared/repositories.dart';
import 'connection.dart';

/// Turns an Auth failure into a sentence the sign-in screen can show.
FeatureException authFailure(sb.AuthException error) {
  if (error is sb.AuthRetryableFetchException) {
    return const FeatureException(
      'Could not reach the sign-in service.',
      offline: true,
    );
  }
  return FeatureException(switch (error.code) {
    'invalid_credentials' => 'Check your email and password, then try again.',
    'email_not_confirmed' => 'Confirm your email before signing in.',
    'user_already_exists' || 'email_exists' =>
      'An account with this email already exists. Log in or reset your password.',
    'weak_password' => 'Choose a stronger password.',
    'same_password' => 'Choose a password different from your current one.',
    'otp_expired' => 'That code is wrong or has expired. Request a new one.',
    'over_email_send_rate_limit' || 'over_request_rate_limit' =>
      'Too many requests. Wait a moment before trying again.',
    'signup_disabled' => 'New accounts are unavailable right now.',
    _ => 'Something went wrong. Please try again.',
  });
}

/// Resets a password with the code from the recovery email. The same email
/// carries a link that finishes the reset in the web app instead.
class PasswordRecovery {
  PasswordRecovery(this._auth);
  final sb.GoTrueClient _auth;
  bool _verified = false;

  Future<void> send(String email) async {
    try {
      await _auth.resetPasswordForEmail(
        email.trim(),
        redirectTo: '$webApp/auth/callback',
      );
      _verified = false;
    } on sb.AuthException catch (error) {
      throw authFailure(error);
    }
  }

  Future<void> finish({
    required String email,
    required String code,
    required String password,
  }) async {
    try {
      // A code works once. Keep the session if only the password is rejected.
      if (!_verified) {
        await _auth.verifyOTP(
          email: email.trim(),
          token: code.trim(),
          type: sb.OtpType.recovery,
        );
        _verified = true;
      }
      await _auth.updateUser(sb.UserAttributes(password: password));
    } on sb.AuthException catch (error) {
      throw authFailure(error);
    }
    try {
      await _auth.signOut(scope: sb.SignOutScope.local);
    } on sb.AuthException {
      // The password is already changed.
    }
  }

  void dispose() => _auth.dispose();
}
