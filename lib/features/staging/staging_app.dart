import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app/theme.dart';
import '../../core/api_client.dart';
import '../../core/widgets.dart';
import '../../shared/repositories.dart';
import 'staging_auth.dart';
import 'staging_configuration.dart';
import 'staging_dashboard.dart';
import '../landing/landing_page.dart';

class StagingApp extends StatefulWidget {
  const StagingApp({super.key, required this.configuration});

  final StagingConfiguration configuration;

  @override
  State<StagingApp> createState() => _StagingAppState();
}

class _StagingAppState extends State<StagingApp> {
  late Future<StagingAuth> _initialization = _initialize();

  Future<StagingAuth> _initialize() async {
    final configuration = widget.configuration;
    configuration.validate();
    final supabase = await Supabase.initialize(
      url: configuration.supabaseUrl,
      publishableKey: configuration.publishableKey,
      authOptions: const FlutterAuthClientOptions(detectSessionInUri: false),
      debug: false,
    );
    return SupabaseStagingAuth(supabase.client.auth);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<StagingAuth>(
    future: _initialization,
    builder: (context, snapshot) {
      if (snapshot.data case final auth?) {
        return ProviderScope(
          overrides: [
            stagingAuthProvider.overrideWithValue(auth),
            accessTokenProvider.overrideWithValue(auth),
            apiBaseUrlProvider.overrideWithValue(
              widget.configuration.apiBaseUrl,
            ),
          ],
          child: const StagingEntry(),
        );
      }
      return _app(
        Scaffold(
          appBar: AppBar(title: const Text('AstroGaze')),
          body: SafeArea(
            child: PageBody(
              children: [
                if (snapshot.hasError)
                  ErrorPanel(
                    snapshot.error is FeatureException
                        ? snapshot.error!
                        : const FeatureException('Could not open staging.'),
                    retry: () =>
                        setState(() => _initialization = _initialize()),
                  )
                else
                  const LoadingPanel(label: 'Opening staging…'),
              ],
            ),
          ),
        ),
      );
    },
  );
}

MaterialApp _app(Widget home, {Key? key}) => MaterialApp(
  key: key,
  title: 'AstroGaze',
  theme: astroTheme(),
  debugShowCheckedModeBanner: false,
  home: home,
);

class StagingEntry extends ConsumerWidget {
  const StagingEntry({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final observer = ref.watch(stagingObserverProvider);
    return _app(
      observer.when(
        data: (id) => id == null
            ? const LandingPage(accountEnabled: true)
            : StagingDashboard(key: ValueKey(id), observerId: id),
        loading: () => const Scaffold(
          body: SafeArea(
            child: Center(child: LoadingPanel(label: 'Opening your account…')),
          ),
        ),
        error: (_, _) => Scaffold(
          body: SafeArea(
            child: PageBody(
              children: [
                ErrorPanel(
                  const FeatureException('Could not open your session.'),
                  retry: () => ref.invalidate(stagingObserverProvider),
                ),
              ],
            ),
          ),
        ),
      ),
      key: ValueKey(observer.asData?.value),
    );
  }
}
