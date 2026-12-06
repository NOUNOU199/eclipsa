import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/api_client.dart';
import '../shared/repositories.dart';

const demoMode = bool.fromEnvironment('ASTROGAZE_DEMO');
const hostedApi = String.fromEnvironment(
  'ASTROGAZE_API_BASE_URL',
  defaultValue: 'https://astrogaze.169-58-65-198.sslip.io/api/v1',
);
const hostedSupabase = String.fromEnvironment(
  'SUPABASE_URL',
  defaultValue: 'https://dwzilrdnttspgknrsgyk.supabase.co',
);
const publishableKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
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
