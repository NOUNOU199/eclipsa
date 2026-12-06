import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/brand.dart';
import '../core/widgets.dart';
import '../shared/providers.dart';
import 'router.dart';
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
                data: (_) => const _SignIn(),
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

class _SignIn extends ConsumerStatefulWidget {
  const _SignIn();
  @override
  ConsumerState<_SignIn> createState() => _SignInState();
}

class _SignInState extends ConsumerState<_SignIn> {
  bool busy = false;
  final email = TextEditingController();
  final password = TextEditingController();

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hosted = ref.watch(hostedWorkspaceProvider) != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [BrandLockup(height: 26), Spacer(), NightVisionToggle()],
        ),
        const SizedBox(height: 40),
        Text(
          hosted ? 'Log in to AstroGaze' : 'Open AstroGaze',
          style: Theme.of(context).textTheme.headlineLarge,
        ),
        const SizedBox(height: 10),
        Text(
          hosted
              ? 'Sign in with your AstroGaze account.'
              : 'Open your local observer workspace.',
        ),
        if (hosted) ...[
          const SizedBox(height: 16),
          TextField(
            controller: email,
            autofocus: false,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: const InputDecoration(labelText: 'Email'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: password,
            obscureText: true,
            autofillHints: const [AutofillHints.password],
            decoration: const InputDecoration(labelText: 'Password'),
          ),
        ],
        const SizedBox(height: 20),
        FilledButton(
          onPressed: busy
              ? null
              : () async {
                  setState(() => busy = true);
                  try {
                    await ref
                        .read(workspaceProvider.notifier)
                        .apply(
                          ref
                              .read(authRepositoryProvider)
                              .signIn(
                                email: hosted ? email.text : null,
                                password: hosted ? password.text : null,
                              ),
                        );
                  } catch (error) {
                    if (context.mounted) {
                      showMessage(
                        context,
                        hosted
                            ? error.toString()
                            : 'Could not open your demo workspace. Try again.',
                      );
                    }
                  } finally {
                    if (mounted) setState(() => busy = false);
                  }
                },
          child: Text(hosted ? 'Sign in' : 'Continue in demo mode'),
        ),
      ],
    );
  }
}
