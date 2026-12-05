import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app/theme.dart';
import '../../core/api_client.dart';
import '../../core/widgets.dart';
import '../../shared/repositories.dart';
import 'live_auth_flows.dart';
import 'live_shell.dart';
import 'staging_auth.dart';
import 'staging_configuration.dart';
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
    final redirect = Uri.parse(configuration.authRedirectUrl);
    final supabase = await Supabase.initialize(
      url: configuration.supabaseUrl,
      publishableKey: configuration.publishableKey,
      authOptions: FlutterAuthClientOptions(
        detectSessionInUri: true,
        detectSessionInUriPredicate: (uri) =>
            uri.scheme == redirect.scheme && uri.host == redirect.host,
      ),
      debug: false,
    );
    return SupabaseStagingAuth(
      supabase.client.auth,
      authRedirectUrl: configuration.authRedirectUrl,
    );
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

MaterialApp _app(
  Widget home, {
  Key? key,
  GlobalKey<ScaffoldMessengerState>? messengerKey,
}) => MaterialApp(
  key: key,
  scaffoldMessengerKey: messengerKey,
  title: 'AstroGaze',
  theme: astroTheme(),
  debugShowCheckedModeBanner: false,
  home: home,
);

class StagingEntry extends ConsumerStatefulWidget {
  const StagingEntry({super.key});

  @override
  ConsumerState<StagingEntry> createState() => _StagingEntryState();
}

class _StagingEntryState extends ConsumerState<StagingEntry> {
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  StreamSubscription<StagingAuthEvent>? _events;
  bool _recovering = false;

  @override
  void initState() {
    super.initState();
    _events = ref.read(stagingAuthProvider).events.listen(_onAuthEvent);
  }

  @override
  void dispose() {
    _events?.cancel();
    super.dispose();
  }

  void _onAuthEvent(StagingAuthEvent event) {
    if (!mounted) return;
    switch (event.type) {
      case StagingAuthEventType.passwordRecovery:
        setState(() => _recovering = true);
      case StagingAuthEventType.signedOut:
        if (_recovering) setState(() => _recovering = false);
      case StagingAuthEventType.error:
        _showLinkError(event.error);
      case StagingAuthEventType.mfaChallengeVerified:
        setState(() {});
      case StagingAuthEventType.initialSession:
      case StagingAuthEventType.signedIn:
      case StagingAuthEventType.userUpdated:
        break;
    }
  }

  void _showLinkError(Object? error) {
    final code = error is AuthException
        ? (error.code ?? error.statusCode)
        : null;
    final linkFailure = {
      'otp_expired',
      'flow_state_expired',
      'flow_state_not_found',
      'bad_code_verifier',
      'invalid_grant',
      'access_denied',
    }.contains(code);
    if (!linkFailure) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _messengerKey.currentState?.showSnackBar(
        const SnackBar(
          content: Text(
            'That sign-in link is invalid or has expired. Request a new email.',
          ),
        ),
      );
    });
  }

  Future<void> _cancelRecovery() async {
    setState(() => _recovering = false);
    try {
      await ref.read(stagingAuthProvider).signOut();
    } on FeatureException catch (_) {
      // The local session state is already reflected by the auth stream.
    }
  }

  @override
  Widget build(BuildContext context) {
    final observer = ref.watch(stagingObserverProvider);
    final auth = ref.watch(stagingAuthProvider);
    return _app(
      observer.when(
        data: (id) {
          if (_recovering) {
            return ResetPasswordPage(
              onCompleted: () {
                if (mounted) setState(() => _recovering = false);
              },
              onCancel: _cancelRecovery,
            );
          }
          if (id == null) return const LandingPage(accountEnabled: true);
          if (auth.mfaChallengeRequired) {
            return MfaChallengePage(
              onCompleted: () {
                if (mounted) setState(() {});
              },
            );
          }
          return LiveShell(key: ValueKey(id), observerId: id);
        },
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
      key: ValueKey((
        observer.asData?.value,
        _recovering,
        auth.mfaChallengeRequired,
      )),
      messengerKey: _messengerKey,
    );
  }
}
