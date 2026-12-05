import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets.dart';
import '../../shared/repositories.dart';
import 'staging_auth.dart';

String? validateEmailAddress(String? value) {
  final email = value?.trim() ?? '';
  if (email.isEmpty) return 'Enter your email.';
  return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)
      ? null
      : 'Enter a valid email address.';
}

String? validateNewPassword(String? value) {
  final password = value ?? '';
  if (password.isEmpty) return 'Enter a password.';
  if (password.length < 8) return 'Use at least 8 characters.';
  return null;
}

String? validatePasswordConfirmation(String? value, String password) {
  if (value == null || value.isEmpty) return 'Confirm your password.';
  if (value != password) return 'Passwords do not match.';
  return null;
}

class RegistrationPage extends ConsumerStatefulWidget {
  const RegistrationPage({super.key});

  @override
  ConsumerState<RegistrationPage> createState() => _RegistrationPageState();
}

class _RegistrationPageState extends ConsumerState<RegistrationPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _showPassword = false;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final result = await ref
          .read(stagingAuthProvider)
          .register(
            fullName: _name.text.trim(),
            email: _email.text.trim(),
            password: _password.text,
          );
      if (!mounted) return;
      if (result.needsConfirmation) {
        await Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => ConfirmationPendingPage(email: result.email),
          ),
        );
      } else {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } on FeatureException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Create account')),
    body: SafeArea(
      child: AutofillGroup(
        child: Form(
          key: _form,
          child: PageBody(
            children: [
              Text(
                'Join AstroGaze',
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              const SizedBox(height: 8),
              const Text(
                'Use the same account email and password on the web and mobile apps.',
              ),
              const SizedBox(height: 22),
              TextFormField(
                controller: _name,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.name],
                decoration: const InputDecoration(labelText: 'Full name'),
                validator: (value) =>
                    (value?.trim().isEmpty ?? true) ? 'Enter your name.' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(labelText: 'Email'),
                validator: validateEmailAddress,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _password,
                obscureText: !_showPassword,
                autocorrect: false,
                enableSuggestions: false,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.newPassword],
                decoration: InputDecoration(
                  labelText: 'Password',
                  helperText: 'At least 8 characters',
                  suffixIcon: IconButton(
                    tooltip: _showPassword ? 'Hide password' : 'Show password',
                    onPressed: () =>
                        setState(() => _showPassword = !_showPassword),
                    icon: Icon(
                      _showPassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                    ),
                  ),
                ),
                validator: validateNewPassword,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _confirm,
                obscureText: !_showPassword,
                autocorrect: false,
                enableSuggestions: false,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.newPassword],
                decoration: const InputDecoration(
                  labelText: 'Confirm password',
                ),
                validator: (value) =>
                    validatePasswordConfirmation(value, _password.text),
                onFieldSubmitted: (_) => _submit(),
              ),
              if (_error case final error?) ...[
                const SizedBox(height: 14),
                Semantics(liveRegion: true, child: Text(error)),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _submitting ? null : _submit,
                child: Text(
                  _submitting ? 'Creating account…' : 'Create account',
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _submitting
                    ? null
                    : () => Navigator.of(context).pop(),
                child: const Text('Back to sign in'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class ConfirmationPendingPage extends ConsumerStatefulWidget {
  const ConfirmationPendingPage({super.key, required this.email});

  final String email;

  @override
  ConsumerState<ConfirmationPendingPage> createState() =>
      _ConfirmationPendingPageState();
}

class _ConfirmationPendingPageState
    extends ConsumerState<ConfirmationPendingPage> {
  Timer? _timer;
  int _cooldown = 0;
  bool _sending = false;
  String? _message;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startCooldown() {
    setState(() => _cooldown = 60);
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return timer.cancel();
      if (_cooldown <= 1) {
        timer.cancel();
        setState(() => _cooldown = 0);
      } else {
        setState(() => _cooldown--);
      }
    });
  }

  Future<void> _resend() async {
    if (_sending || _cooldown > 0) return;
    setState(() {
      _sending = true;
      _message = null;
    });
    try {
      await ref.read(stagingAuthProvider).resendConfirmation(widget.email);
      if (!mounted) return;
      setState(() => _message = 'Confirmation email sent again.');
      _startCooldown();
    } on FeatureException catch (error) {
      if (mounted) setState(() => _message = error.message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Confirm your email')),
    body: SafeArea(
      child: PageBody(
        children: [
          Text(
            'Check your inbox',
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          const SizedBox(height: 12),
          Text(
            'We sent a confirmation link to ${widget.email}. Open it on this device to finish creating your account.',
          ),
          const SizedBox(height: 12),
          const Text(
            'If the link expires, request another one. You can close this screen and sign in after confirming.',
          ),
          if (_message case final message?) ...[
            const SizedBox(height: 14),
            Semantics(liveRegion: true, child: Text(message)),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _sending || _cooldown > 0 ? null : _resend,
            child: Text(
              _cooldown > 0
                  ? 'Resend in ${_cooldown}s'
                  : _sending
                  ? 'Sending…'
                  : 'Resend confirmation email',
            ),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => Navigator.of(context).maybePop(),
            child: const Text('Back to sign in'),
          ),
        ],
      ),
    ),
  );
}

class ForgotPasswordPage extends ConsumerStatefulWidget {
  const ForgotPasswordPage({super.key, this.initialEmail});

  final String? initialEmail;

  @override
  ConsumerState<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends ConsumerState<ForgotPasswordPage> {
  final _form = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail ?? '');
  Timer? _timer;
  int _cooldown = 0;
  bool _submitting = false;
  bool _sent = false;
  String? _error;

  @override
  void dispose() {
    _timer?.cancel();
    _email.dispose();
    super.dispose();
  }

  void _startCooldown() {
    setState(() => _cooldown = 60);
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return timer.cancel();
      if (_cooldown <= 1) {
        timer.cancel();
        setState(() => _cooldown = 0);
      } else {
        setState(() => _cooldown--);
      }
    });
  }

  Future<void> _submit() async {
    if (_submitting || !_form.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref
          .read(stagingAuthProvider)
          .requestPasswordReset(_email.text.trim());
      if (!mounted) return;
      setState(() => _sent = true);
      _startCooldown();
    } on FeatureException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Reset password')),
    body: SafeArea(
      child: Form(
        key: _form,
        child: PageBody(
          children: [
            Text(
              'Forgot your password?',
              style: Theme.of(context).textTheme.headlineLarge,
            ),
            const SizedBox(height: 10),
            Text(
              _sent
                  ? 'If an account exists for this address, a recovery email has been sent. Open the link on this device to choose a new password.'
                  : 'Enter the email address for your AstroGaze account. We will send a recovery link if the address is registered.',
            ),
            const SizedBox(height: 18),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              enabled: !_sent,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(labelText: 'Email'),
              validator: validateEmailAddress,
              onFieldSubmitted: (_) => _submit(),
            ),
            if (_error case final error?) ...[
              const SizedBox(height: 12),
              Semantics(liveRegion: true, child: Text(error)),
            ],
            const SizedBox(height: 20),
            if (!_sent)
              FilledButton(
                onPressed: _submitting ? null : _submit,
                child: Text(_submitting ? 'Sending…' : 'Send recovery email'),
              )
            else
              FilledButton(
                onPressed: _submitting || _cooldown > 0 ? null : _submit,
                child: Text(
                  _cooldown > 0
                      ? 'Resend in ${_cooldown}s'
                      : _submitting
                      ? 'Sending…'
                      : 'Resend recovery email',
                ),
              ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Back to sign in'),
            ),
          ],
        ),
      ),
    ),
  );
}

class ResetPasswordPage extends ConsumerStatefulWidget {
  const ResetPasswordPage({
    super.key,
    required this.onCompleted,
    required this.onCancel,
  });

  final VoidCallback onCompleted;
  final Future<void> Function() onCancel;

  @override
  ConsumerState<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends ConsumerState<ResetPasswordPage> {
  final _form = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _showPassword = false;
  bool _submitting = false;
  bool _done = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !_form.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref.read(stagingAuthProvider).updatePassword(_password.text);
      if (!mounted) return;
      setState(() => _done = true);
    } on FeatureException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Choose a new password')),
    body: SafeArea(
      child: Form(
        key: _form,
        child: PageBody(
          children: [
            Text(
              _done ? 'Password updated' : 'Set a new password',
              style: Theme.of(context).textTheme.headlineLarge,
            ),
            const SizedBox(height: 10),
            if (_done)
              const Text(
                'Your password has been changed. Continue to AstroGaze with this session.',
              )
            else
              const Text(
                'Your recovery link was accepted. Choose a new password for this account.',
              ),
            if (!_done) ...[
              const SizedBox(height: 18),
              TextFormField(
                controller: _password,
                obscureText: !_showPassword,
                autocorrect: false,
                enableSuggestions: false,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.newPassword],
                decoration: InputDecoration(
                  labelText: 'New password',
                  helperText: 'At least 8 characters',
                  suffixIcon: IconButton(
                    tooltip: _showPassword ? 'Hide password' : 'Show password',
                    onPressed: () =>
                        setState(() => _showPassword = !_showPassword),
                    icon: Icon(
                      _showPassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                    ),
                  ),
                ),
                validator: validateNewPassword,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _confirm,
                obscureText: !_showPassword,
                autocorrect: false,
                enableSuggestions: false,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.newPassword],
                decoration: const InputDecoration(
                  labelText: 'Confirm new password',
                ),
                validator: (value) =>
                    validatePasswordConfirmation(value, _password.text),
                onFieldSubmitted: (_) => _submit(),
              ),
            ],
            if (_error case final error?) ...[
              const SizedBox(height: 14),
              Semantics(liveRegion: true, child: Text(error)),
            ],
            const SizedBox(height: 20),
            if (_done)
              FilledButton(
                onPressed: widget.onCompleted,
                child: const Text('Continue to AstroGaze'),
              )
            else
              FilledButton(
                onPressed: _submitting ? null : _submit,
                child: Text(_submitting ? 'Updating…' : 'Update password'),
              ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _submitting ? null : widget.onCancel,
              child: const Text('Cancel and sign in again'),
            ),
          ],
        ),
      ),
    ),
  );
}

class ChangePasswordPage extends ConsumerStatefulWidget {
  const ChangePasswordPage({super.key});

  @override
  ConsumerState<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends ConsumerState<ChangePasswordPage> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _show = false;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !_form.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref
          .read(stagingAuthProvider)
          .updatePassword(
            _password.text,
            currentPassword: _current.text.isEmpty ? null : _current.text,
          );
      if (!mounted) return;
      showMessage(context, 'Password updated.');
      Navigator.of(context).pop();
    } on FeatureException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Change password')),
    body: SafeArea(
      child: Form(
        key: _form,
        child: PageBody(
          children: [
            const Text(
              'Enter your current password when required, then choose a new one.',
            ),
            const SizedBox(height: 18),
            TextFormField(
              controller: _current,
              obscureText: !_show,
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.password],
              decoration: const InputDecoration(
                labelText: 'Current password (if required)',
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _password,
              obscureText: !_show,
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.newPassword],
              decoration: InputDecoration(
                labelText: 'New password',
                helperText: 'At least 8 characters',
                suffixIcon: IconButton(
                  tooltip: _show ? 'Hide password' : 'Show password',
                  onPressed: () => setState(() => _show = !_show),
                  icon: Icon(
                    _show
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                ),
              ),
              validator: validateNewPassword,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _confirm,
              obscureText: !_show,
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.newPassword],
              decoration: const InputDecoration(
                labelText: 'Confirm new password',
              ),
              validator: (value) =>
                  validatePasswordConfirmation(value, _password.text),
              onFieldSubmitted: (_) => _submit(),
            ),
            if (_error case final error?) ...[
              const SizedBox(height: 14),
              Semantics(liveRegion: true, child: Text(error)),
            ],
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _submitting ? null : _submit,
              child: Text(_submitting ? 'Updating…' : 'Update password'),
            ),
          ],
        ),
      ),
    ),
  );
}

class MfaChallengePage extends ConsumerStatefulWidget {
  const MfaChallengePage({super.key, required this.onCompleted});

  final VoidCallback onCompleted;

  @override
  ConsumerState<MfaChallengePage> createState() => _MfaChallengePageState();
}

class _MfaChallengePageState extends ConsumerState<MfaChallengePage> {
  final _code = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final code = _code.text.trim();
    if (code.length < 6) {
      setState(() => _error = 'Enter the 6-digit authenticator code.');
      return;
    }
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref.read(stagingAuthProvider).verifyMfaChallenge(code);
      if (mounted) widget.onCompleted();
    } on FeatureException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _signOut() => ref.read(stagingAuthProvider).signOut();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      automaticallyImplyLeading: false,
      title: const Text('Two-factor verification'),
    ),
    body: SafeArea(
      child: PageBody(
        children: [
          Text(
            'Enter your authenticator code',
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          const SizedBox(height: 10),
          const Text(
            'This account has a verified authenticator factor. Enter the current code to finish signing in.',
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _code,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.oneTimeCode],
            decoration: const InputDecoration(
              labelText: '6-digit code',
              counterText: '',
            ),
            maxLength: 6,
            onSubmitted: (_) => _submit(),
          ),
          if (_error case final error?) ...[
            const SizedBox(height: 12),
            Semantics(liveRegion: true, child: Text(error)),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _submitting ? null : _submit,
            child: Text(_submitting ? 'Verifying…' : 'Verify code'),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: _submitting ? null : _signOut,
            child: const Text('Sign out'),
          ),
        ],
      ),
    ),
  );
}

class ChangeEmailPage extends ConsumerStatefulWidget {
  const ChangeEmailPage({super.key, required this.currentEmail});

  final String? currentEmail;

  @override
  ConsumerState<ChangeEmailPage> createState() => _ChangeEmailPageState();
}

class _ChangeEmailPageState extends ConsumerState<ChangeEmailPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _submitting = false;
  String? _error;
  bool _sent = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !_form.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref.read(stagingAuthProvider).updateEmail(_email.text.trim());
      if (!mounted) return;
      setState(() => _sent = true);
    } on FeatureException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Change email')),
    body: SafeArea(
      child: Form(
        key: _form,
        child: PageBody(
          children: [
            Text(
              widget.currentEmail == null
                  ? 'Add an email address to this account.'
                  : 'Current email: ${widget.currentEmail}',
            ),
            const SizedBox(height: 12),
            if (_sent) ...[
              const Text(
                'Check the confirmation messages sent by Supabase. The change is complete only after the required email links are confirmed.',
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Back to account security'),
              ),
            ] else ...[
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(labelText: 'New email'),
                validator: validateEmailAddress,
                onFieldSubmitted: (_) => _submit(),
              ),
              if (_error case final error?) ...[
                const SizedBox(height: 12),
                Semantics(liveRegion: true, child: Text(error)),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _submitting ? null : _submit,
                child: Text(_submitting ? 'Sending…' : 'Request email change'),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}
