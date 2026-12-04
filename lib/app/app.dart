import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/widgets.dart';
import '../shared/providers.dart';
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
      title: 'AstroGaze',
      theme: astroTheme(),
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: SafeArea(
          child: PageBody(
            children: [
              const SizedBox(height: 70),
              workspace.when(
                data: (_) => const _DemoSignIn(),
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

class _DemoSignIn extends ConsumerStatefulWidget {
  const _DemoSignIn();
  @override
  ConsumerState<_DemoSignIn> createState() => _DemoSignInState();
}

class _DemoSignInState extends ConsumerState<_DemoSignIn> {
  bool busy = false;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Icon(Icons.blur_circular, size: 44),
      const SizedBox(height: 14),
      Text('AstroGaze', style: Theme.of(context).textTheme.headlineLarge),
      const SizedBox(height: 8),
      const Text('Open your local observer workspace.'),
      const SizedBox(height: 15),
      FilledButton(
        onPressed: busy
            ? null
            : () async {
                setState(() => busy = true);
                try {
                  await ref
                      .read(workspaceProvider.notifier)
                      .apply(ref.read(authRepositoryProvider).signIn());
                } catch (_) {
                  if (context.mounted) {
                    showMessage(
                      context,
                      'Could not open your demo workspace. Try again.',
                    );
                  }
                } finally {
                  if (mounted) setState(() => busy = false);
                }
              },
        child: const Text('Continue in demo mode'),
      ),
    ],
  );
}
