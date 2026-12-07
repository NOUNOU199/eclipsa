import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/brand.dart';
import '../core/night_vision.dart';
import '../integration/accounts.dart';
import '../shared/providers.dart';

enum _Step { signIn, create, forgot, code }

/// Signed-out screen. Field rules and wording follow the web's auth forms.
class SignInPanel extends ConsumerStatefulWidget {
  const SignInPanel({super.key});
  @override
  ConsumerState<SignInPanel> createState() => _SignInPanelState();
}

class _SignInPanelState extends ConsumerState<SignInPanel> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final code = TextEditingController();
  _Step step = _Step.signIn;
  PasswordRecovery? recovery;
  String? notice;
  String? failure;
  bool busy = false;

  @override
  void dispose() {
    recovery?.dispose();
    name.dispose();
    email.dispose();
    password.dispose();
    code.dispose();
    super.dispose();
  }

  void _go(_Step next, {String? message}) {
    if (next == _Step.signIn) {
      recovery?.dispose();
      recovery = null;
    }
    password.clear();
    code.clear();
    form.currentState?.reset();
    setState(() {
      step = next;
      notice = message;
      failure = null;
    });
  }

  Future<void> _submit(bool hosted) async {
    if (hosted && !form.currentState!.validate()) return;
    setState(() {
      busy = true;
      failure = null;
    });
    final workspace = ref.read(workspaceProvider.notifier);
    try {
      switch (step) {
        case _Step.signIn:
          await workspace.apply(
            ref
                .read(authRepositoryProvider)
                .signIn(
                  email: hosted ? email.text : null,
                  password: hosted ? password.text : null,
                ),
          );
        case _Step.create:
          final signedIn = await ref
              .read(hostedWorkspaceProvider)!
              .signUp(
                name: name.text,
                email: email.text,
                password: password.text,
              );
          if (signedIn) {
            await workspace.reload();
          } else if (mounted) {
            _go(
              _Step.signIn,
              message: 'Check your email to confirm your account, then log in.',
            );
          }
        case _Step.forgot:
          recovery ??= PasswordRecovery(ref.read(recoveryAuthProvider)());
          await recovery!.send(email.text);
          if (mounted) {
            _go(
              _Step.code,
              message:
                  'If that address has an account, a 6-digit code is on its way.',
            );
          }
        case _Step.code:
          await recovery!.finish(
            email: email.text,
            code: code.text,
            password: password.text,
          );
          if (mounted) {
            _go(_Step.signIn, message: 'Password updated. Log in with it.');
          }
      }
    } catch (error) {
      if (mounted) {
        setState(
          () => failure = hosted
              ? error.toString()
              : 'Could not open your demo workspace. Try again.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  String? _checkEmail(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Enter your email address.';
    return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(text)
        ? null
        : 'Enter a valid email address.';
  }

  String? _checkPassword(String? value) {
    if (value == null || value.isEmpty) return 'Enter your password.';
    return step != _Step.signIn && value.length < 8
        ? 'Use at least 8 characters.'
        : null;
  }

  Widget _link(String label, _Step next) =>
      TextButton(onPressed: busy ? null : () => _go(next), child: Text(label));

  @override
  Widget build(BuildContext context) {
    final hosted = ref.watch(hostedWorkspaceProvider) != null;
    final theme = Theme.of(context);
    final (title, intro, action) = !hosted
        ? (
            'Open AstroGaze',
            'Open your local observer workspace.',
            'Continue in demo mode',
          )
        : switch (step) {
            _Step.signIn => (
              'Log in to AstroGaze',
              'Sign in with your AstroGaze account.',
              'Log in',
            ),
            _Step.create => (
              'Join AstroGaze',
              'The same account works on the web.',
              'Create account',
            ),
            _Step.forgot => (
              'Reset password',
              'We will email you a code.',
              'Send code',
            ),
            _Step.code => (
              'Choose a new password',
              'Enter the code from the email sent to ${email.text.trim()}.',
              'Update password',
            ),
          };
    return Form(
      key: form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [BrandLockup(height: 26), Spacer(), NightVisionToggle()],
          ),
          const SizedBox(height: 40),
          Text(title, style: theme.textTheme.headlineLarge),
          const SizedBox(height: 10),
          Text(intro),
          if (notice != null) ...[
            const SizedBox(height: 12),
            Semantics(liveRegion: true, child: Text(notice!)),
          ],
          if (hosted) ...[
            const SizedBox(height: 16),
            if (step == _Step.create) ...[
              TextFormField(
                key: const ValueKey('name'),
                controller: name,
                textCapitalization: TextCapitalization.words,
                autofillHints: const [AutofillHints.name],
                decoration: const InputDecoration(labelText: 'Full name'),
                validator: (value) => (value?.trim().length ?? 0) < 2
                    ? 'Enter at least 2 characters.'
                    : null,
              ),
              const SizedBox(height: 10),
            ],
            if (step != _Step.code)
              TextFormField(
                key: const ValueKey('email'),
                controller: email,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(labelText: 'Email'),
                validator: _checkEmail,
              ),
            if (step == _Step.code)
              TextFormField(
                key: const ValueKey('code'),
                controller: code,
                keyboardType: TextInputType.number,
                autofillHints: const [AutofillHints.oneTimeCode],
                decoration: const InputDecoration(labelText: '6-digit code'),
                validator: (value) =>
                    RegExp(r'^\d{6}$').hasMatch(value?.trim() ?? '')
                    ? null
                    : 'Enter the 6-digit code.',
              ),
            if (step != _Step.forgot) ...[
              const SizedBox(height: 10),
              TextFormField(
                key: const ValueKey('password'),
                controller: password,
                obscureText: true,
                autofillHints: [
                  step == _Step.signIn
                      ? AutofillHints.password
                      : AutofillHints.newPassword,
                ],
                decoration: InputDecoration(
                  labelText: step == _Step.code ? 'New password' : 'Password',
                ),
                validator: _checkPassword,
              ),
            ],
          ],
          if (failure != null) ...[
            const SizedBox(height: 12),
            Semantics(
              liveRegion: true,
              child: Text(
                failure!,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: busy ? null : () => _submit(hosted),
            child: Text(action),
          ),
          if (hosted) ...[
            const SizedBox(height: 8),
            ...switch (step) {
              _Step.signIn => [
                _link('Forgot password?', _Step.forgot),
                _link('Create an account', _Step.create),
              ],
              _Step.create => [
                _link('Already have an account? Log in', _Step.signIn),
              ],
              _Step.forgot => [_link('Back to log in', _Step.signIn)],
              _Step.code => [
                _link('Send a new code', _Step.forgot),
                _link('Back to log in', _Step.signIn),
              ],
            },
          ],
        ],
      ),
    );
  }
}
