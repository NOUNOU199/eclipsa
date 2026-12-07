import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/widgets.dart';
import '../shared/providers.dart';
import 'router.dart';
import 'sign_in.dart';
import '../core/night_vision.dart';
import 'theme.dart';

class AstroGazeApp extends ConsumerStatefulWidget {
  const AstroGazeApp({super.key});

  @override
  ConsumerState<AstroGazeApp> createState() => _AstroGazeAppState();
}

class _AstroGazeAppState extends ConsumerState<AstroGazeApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        ref.read(hostedWorkspaceProvider) != null &&
        ref.read(workspaceProvider).hasValue) {
      ref.read(workspaceProvider.notifier).reload().catchError((Object _) {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final workspace = ref.watch(workspaceProvider);
    if (workspace.asData?.value.signedIn == true) {
      return MaterialApp.router(
        title: 'AstroGaze',
        theme: astroTheme(),
        debugShowCheckedModeBanner: false,
        builder: (_, child) => NightVisionFilter(child: child!),
        routerConfig: ref.watch(routerProvider),
      );
    }
    return MaterialApp(
      title: 'AstroGaze',
      theme: astroTheme(),
      debugShowCheckedModeBanner: false,
      builder: (_, child) => NightVisionFilter(child: child!),
      home: Scaffold(
        body: SafeArea(
          child: PageBody(
            children: [
              const SizedBox(height: 70),
              workspace.when(
                data: (_) => const SignInPanel(),
                loading: () => const LoadingPanel(
                  label: 'Opening your observer workspace…',
                ),
                error: (error, _) => ErrorPanel(
                  error,
                  retry: () => ref.invalidate(workspaceProvider),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
