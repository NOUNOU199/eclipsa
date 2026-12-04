import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets.dart';
import '../../shared/providers.dart';

void openObserverEntry(BuildContext context, Widget page) {
  final reduced =
      MediaQuery.disableAnimationsOf(context) ||
      MediaQuery.accessibleNavigationOf(context);
  final duration = reduced ? Duration.zero : const Duration(milliseconds: 250);
  Navigator.of(context).push(
    PageRouteBuilder<void>(
      transitionDuration: duration,
      reverseTransitionDuration: duration,
      pageBuilder: (_, _, _) => page,
      transitionsBuilder: (_, animation, _, child) =>
          FadeTransition(opacity: animation, child: child),
    ),
  );
}

class ObserverOnboarding extends ConsumerStatefulWidget {
  const ObserverOnboarding({super.key});

  @override
  ConsumerState<ObserverOnboarding> createState() => _ObserverOnboardingState();
}

class _ObserverOnboardingState extends ConsumerState<ObserverOnboarding> {
  bool busy = false;
  Future<void> _continue() async {
    setState(() => busy = true);
    try {
      final saved = await ref.read(authRepositoryProvider).hasLocalObserver();
      if (mounted) openObserverEntry(context, ObserverAccess(register: !saved));
    } catch (_) {
      if (mounted) {
        showMessage(context, 'Could not read your workspace. Try again.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Getting started')),
    body: SafeArea(
      child: PageBody(
        children: [
          Text(
            'Your first night out',
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          const SizedBox(height: 12),
          const Text(
            'Choose a place in Explore, pick a celestial target, then save your observing plan as a mission. Your demo workspace stays on this device.',
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: busy ? null : _continue,
            child: const Text('Continue'),
          ),
        ],
      ),
    ),
  );
}

class ObserverAccess extends ConsumerStatefulWidget {
  const ObserverAccess({super.key, this.register = false});
  final bool register;

  @override
  ConsumerState<ObserverAccess> createState() => _ObserverAccessState();
}

class _ObserverAccessState extends ConsumerState<ObserverAccess> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  bool busy = false;

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  Future<void> _enter() async {
    if (busy || !form.currentState!.validate()) return;
    setState(() => busy = true);
    try {
      final auth = ref.read(authRepositoryProvider);
      await ref
          .read(workspaceProvider.notifier)
          .apply(
            widget.register
                ? auth.createLocalObserver(name.text.trim())
                : auth.signIn(),
          );
    } catch (_) {
      if (mounted) {
        showMessage(context, 'Could not open your demo workspace. Try again.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.register ? 'Observer profile' : 'Sign in'),
    ),
    body: SafeArea(
      child: Form(
        key: form,
        child: PageBody(
          children: [
            Text(
              widget.register ? 'What should we call you?' : 'Welcome back.',
              style: Theme.of(context).textTheme.headlineLarge,
            ),
            const SizedBox(height: 12),
            Text(
              widget.register
                  ? 'Choose a display name for your local observer profile.'
                  : 'Open your local observer workspace. Your missions and equipment are saved on this device.',
            ),
            if (widget.register) ...[
              const SizedBox(height: 18),
              TextFormField(
                controller: name,
                enabled: !busy,
                maxLength: 60,
                decoration: const InputDecoration(labelText: 'Display name'),
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _enter(),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter a display name.'
                    : null,
              ),
            ],
            const SizedBox(height: 18),
            FilledButton(
              onPressed: busy ? null : _enter,
              child: Text(
                widget.register
                    ? 'Create local profile'
                    : 'Continue in demo mode',
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
