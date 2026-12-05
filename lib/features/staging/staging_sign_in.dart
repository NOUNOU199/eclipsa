import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/widgets.dart';
import '../../shared/repositories.dart';
import '../../shared/providers.dart';
import 'live_auth_flows.dart';
import 'staging_auth.dart';

class ObserverSignIn extends ConsumerStatefulWidget {
  const ObserverSignIn({super.key, required this.accountEnabled});

  final bool accountEnabled;

  @override
  ConsumerState<ObserverSignIn> createState() => _ObserverSignInState();
}

class _ObserverSignInState extends ConsumerState<ObserverSignIn> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _submitting = false;
  bool _showPassword = false;
  String? _message;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (!widget.accountEnabled ||
        _submitting ||
        !_form.currentState!.validate()) {
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _message = null;
    });
    final auth = ref.read(stagingAuthProvider);
    final api = ref.read(apiClientProvider);
    try {
      await api.request<void>('/health', (body) {
        if ((body as Map<String, dynamic>)['status'] != 'ok') {
          throw const FeatureException('The staging API is unavailable.');
        }
      });
      if (!mounted) return;
      await auth.signIn(_email.text.trim(), _password.text);
    } catch (error) {
      if (mounted) {
        setState(
          () => _message = error is FeatureException
              ? error.message
              : 'Could not sign in. Try again in a moment.',
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _openDemo() async {
    if (_submitting) return;
    setState(() => _submitting = true);
    try {
      await ref
          .read(workspaceProvider.notifier)
          .apply(ref.read(authRepositoryProvider).signIn());
    } catch (_) {
      if (mounted) {
        setState(() => _message = 'Could not open the demo workspace.');
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Row(
        children: [
          Image(
            image: AssetImage('assets/brand/astrogaze-mark.png'),
            width: 26,
            height: 26,
            excludeFromSemantics: true,
          ),
          SizedBox(width: 8),
          Text('AstroGaze'),
        ],
      ),
    ),
    body: SafeArea(
      child: AutofillGroup(
        child: Form(
          key: _form,
          child: PageBody(
            children: [
              Text('Sign in', style: Theme.of(context).textTheme.headlineLarge),
              const SizedBox(height: 12),
              Text(
                widget.accountEnabled
                    ? 'Use the same account you use on the web.'
                    : 'Account sign-in is unavailable in this demo build.',
              ),
              const SizedBox(height: 24),
              TextFormField(
                controller: _email,
                enabled: widget.accountEnabled && !_submitting,
                autofillHints: const [AutofillHints.username],
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'Email'),
                validator: (value) {
                  final email = value?.trim() ?? '';
                  if (email.isEmpty) return 'Enter your email.';
                  return RegExp(r'^[^@\s]+@[^@\s]+$').hasMatch(email)
                      ? null
                      : 'Enter a valid email address.';
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _password,
                enabled: widget.accountEnabled && !_submitting,
                autofillHints: const [AutofillHints.password],
                obscureText: !_showPassword,
                autocorrect: false,
                enableSuggestions: false,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  labelText: 'Password',
                  suffixIcon: IconButton(
                    tooltip: _showPassword ? 'Hide password' : 'Show password',
                    onPressed: widget.accountEnabled && !_submitting
                        ? () => setState(() => _showPassword = !_showPassword)
                        : null,
                    icon: Icon(
                      _showPassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                    ),
                  ),
                ),
                onFieldSubmitted: (_) => _signIn(),
                validator: (value) => value == null || value.isEmpty
                    ? 'Enter your password.'
                    : null,
              ),
              if (_message case final message?) ...[
                const SizedBox(height: 16),
                Semantics(liveRegion: true, child: Text(message)),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: widget.accountEnabled && !_submitting
                    ? _signIn
                    : null,
                child: Text(
                  widget.accountEnabled && _submitting
                      ? 'Signing in…'
                      : 'Sign in',
                ),
              ),
              if (widget.accountEnabled) ...[
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _submitting
                      ? null
                      : () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const RegistrationPage(),
                          ),
                        ),
                  child: const Text('Create an account'),
                ),
                TextButton(
                  onPressed: _submitting
                      ? null
                      : () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ForgotPasswordPage(
                              initialEmail: _email.text.trim(),
                            ),
                          ),
                        ),
                  child: const Text('Forgot password?'),
                ),
              ],
              if (!widget.accountEnabled)
                TextButton(
                  onPressed: _submitting ? null : _openDemo,
                  child: const Text('Continue in demo mode'),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
