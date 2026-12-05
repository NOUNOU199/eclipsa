import '../../shared/repositories.dart';

class StagingConfiguration {
  const StagingConfiguration({
    required this.supabaseUrl,
    required this.publishableKey,
    required this.apiBaseUrl,
  });

  static StagingConfiguration? fromEnvironment() {
    const url = String.fromEnvironment('SUPABASE_URL');
    const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
    if (url.isEmpty && key.isEmpty) return null;

    return const StagingConfiguration(
      supabaseUrl: url,
      publishableKey: key,
      apiBaseUrl: String.fromEnvironment('ASTROGAZE_API_BASE_URL'),
    );
  }

  final String supabaseUrl;
  final String publishableKey;
  final String apiBaseUrl;

  void validate() {
    if (!_validServiceUrl(supabaseUrl) ||
        !publishableKey.startsWith('sb_publishable_') ||
        publishableKey == 'sb_publishable_') {
      throw const FeatureException(
        'Set SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY to open staging.',
      );
    }
    if (!_validServiceUrl(apiBaseUrl) ||
        !Uri.parse(apiBaseUrl).path.endsWith('/api/v1')) {
      throw const FeatureException(
        'Set ASTROGAZE_API_BASE_URL to a staging API URL ending in /api/v1.',
      );
    }
  }

  static bool _validServiceUrl(String value) {
    final url = Uri.tryParse(value);
    if (url == null ||
        url.host.isEmpty ||
        url.userInfo.isNotEmpty ||
        url.hasQuery ||
        url.hasFragment) {
      return false;
    }
    const localHosts = {'localhost', '127.0.0.1', '::1', '10.0.2.2'};
    return url.scheme == 'https' ||
        (url.scheme == 'http' && localHosts.contains(url.host));
  }
}
