import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/api_client.dart';
import '../../shared/repositories.dart';

abstract interface class StagingAuth implements AccessTokenSource {
  Stream<String?> get observerChanges;
  Future<void> signIn(String email, String password);
  Future<void> signOut();
}

final stagingAuthProvider = Provider<StagingAuth>(
  (ref) => throw StateError('Staging Auth has not been initialized.'),
);

final stagingObserverProvider = StreamProvider<String?>((ref) {
  final auth = ref.watch(stagingAuthProvider);
  return auth.observerChanges.distinct();
});

class SupabaseStagingAuth implements StagingAuth {
  const SupabaseStagingAuth(this._auth);

  final GoTrueClient _auth;

  @override
  AccessSession? get currentSession {
    final session = _auth.currentSession;
    if (session == null) return null;
    return (observerId: session.user.id, token: session.accessToken);
  }

  @override
  Stream<String?> get observerChanges => Stream.multi((events) {
    final subscription = _auth.onAuthStateChange.listen(
      (_) => events.add(currentSession?.observerId),
      onError: events.addError,
    );
    events.onCancel = subscription.cancel;
    events.add(currentSession?.observerId);
  });

  @override
  Future<void> signIn(String email, String password) async {
    try {
      await _auth.signInWithPassword(email: email, password: password);
    } on AuthException catch (error) {
      throw switch (error.code) {
        'invalid_credentials' => const FeatureException(
          'Check your email and password, then try again.',
        ),
        'email_not_confirmed' => const FeatureException(
          'Confirm your email before signing in.',
        ),
        _ => const FeatureException(
          'Could not sign in. Try again in a moment.',
        ),
      };
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _auth.signOut(scope: SignOutScope.local);
    } on AuthException {
      if (currentSession != null) {
        throw const FeatureException('Could not sign out. Try again.');
      }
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
}
