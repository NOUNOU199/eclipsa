import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/api_client.dart';
import '../shared/repositories.dart';

const demoMode = bool.fromEnvironment('ASTROGAZE_DEMO');
const hostedApi = String.fromEnvironment(
  'ASTROGAZE_API_BASE_URL',
  defaultValue: 'http://127.0.0.1:8000/api/v1',
);
const hostedSupabase = String.fromEnvironment(
  'SUPABASE_URL',
  defaultValue: 'http://127.0.0.1:55441',
);
const publishableKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
const webApp = String.fromEnvironment(
  'ASTROGAZE_WEB_URL',
  defaultValue: 'http://127.0.0.1:5174',
);
const observingZone = String.fromEnvironment(
  'ASTROGAZE_TIME_ZONE',
  defaultValue: 'Africa/Algiers',
);

class SupabaseTokens implements AccessTokenSource {
  SupabaseTokens(this.auth);
  final GoTrueClient auth;
  Future<Session?>? _renewal;

  @override
  Future<String?> currentToken({bool refresh = false}) async {
    final session = auth.currentSession;
    if (session == null) return null;
    final expiration = session.expiresAt;
    final nearExpiry =
        expiration != null &&
        expiration * 1000 <= DateTime.now().millisecondsSinceEpoch + 30000;
    if (!nearExpiry && !refresh) return session.accessToken;
    _renewal ??= auth
        .refreshSession()
        .then((value) => value.session)
        .whenComplete(() => _renewal = null);
    try {
      return (await _renewal)?.accessToken;
    } on AuthException {
      throw const FeatureException('Sign in again to continue.');
    }
  }
}
