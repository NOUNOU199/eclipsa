import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/widgets.dart';
import '../shared/providers.dart';
import '../features/landing/landing_page.dart';
import 'router.dart';
import 'theme.dart';

class AstroGazeApp extends ConsumerWidget {
  const AstroGazeApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workspace = ref.watch(workspaceProvider);
    if (workspace.asData?.value.signedIn == true) {
      return MaterialApp.router(
        title: 'AstroGaze',
        theme: astroTheme(),
        debugShowCheckedModeBanner: false,
        routerConfig: ref.watch(routerProvider),
      );
    }
    return MaterialApp(
      key: const ValueKey('observer-entry'),
      title: 'AstroGaze',
      theme: astroTheme(),
      debugShowCheckedModeBanner: false,
      home: workspace.when(
        data: (_) => const LandingPage(),
        loading: () => const Scaffold(
          body: SafeArea(
            child: Center(
              child: LoadingPanel(label: 'Opening your observer workspace…'),
            ),
          ),
        ),
        error: (error, _) => Scaffold(
          body: SafeArea(
            child: PageBody(
              children: [
                ErrorPanel(
                  error,
                  retry: () => ref.invalidate(workspaceProvider),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
