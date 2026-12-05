import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets.dart';
import '../../shared/repositories.dart';
import 'event_queue.dart';
import 'live_auth_flows.dart';
import 'live_widgets.dart';
import 'staging_auth.dart';

class LiveAccountSecurityPage extends ConsumerStatefulWidget {
  const LiveAccountSecurityPage({super.key, required this.observerId});

  final String observerId;

  @override
  ConsumerState<LiveAccountSecurityPage> createState() =>
      _LiveAccountSecurityPageState();
}

class _LiveAccountSecurityPageState
    extends ConsumerState<LiveAccountSecurityPage> {
  late Future<List<MfaFactorInfo>> _mfa = _loadMfa();
  bool _signingOut = false;

  Future<List<MfaFactorInfo>> _loadMfa() =>
      ref.read(stagingAuthProvider).mfaFactors();

  Future<void> _signOut({required bool everywhere}) async {
    if (_signingOut) return;
    final confirmed = await confirmAction(
      context,
      title: everywhere ? 'Sign out everywhere?' : 'Sign out?',
      description: everywhere
          ? 'This revokes refresh sessions for this account on all devices. '
                'Existing access tokens may remain valid until they expire. '
                'Pending trip events on this device are cleared.'
          : 'Private caches and pending trip events for this account are cleared.',
      action: everywhere ? 'Sign out everywhere' : 'Sign out',
    );
    if (!confirmed || !mounted) return;
    setState(() => _signingOut = true);
    try {
      await ref.read(tripEventQueueProvider).clear(widget.observerId);
      final auth = ref.read(stagingAuthProvider);
      if (everywhere) {
        await auth.signOutEverywhere();
      } else {
        await auth.signOut();
      }
    } on FeatureException catch (error) {
      if (mounted) showMessage(context, error.message);
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }

  void _deleteUnavailable() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Account deletion'),
        content: const Text(
          'Deleting an account requires a privileged server-side operation. '
          'AstroGaze does not store a service-role key in the mobile app, and '
          'the current backend has no approved deletion endpoint. Contact the '
          'AstroGaze team to request deletion.',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _enrollMfa() async {
    final auth = ref.read(stagingAuthProvider);
    MfaEnrollmentInfo enrollment;
    try {
      enrollment = await auth.enrollMfa();
    } on FeatureException catch (error) {
      if (mounted) showMessage(context, error.message);
      return;
    }
    if (!mounted) return;
    final verified = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _MfaEnrollmentDialog(
        enrollment: enrollment,
        onVerify: (code) => auth.verifyMfaEnrollment(enrollment.factorId, code),
      ),
    );
    if (verified == true) {
      if (!mounted) return;
      setState(() => _mfa = _loadMfa());
      showMessage(context, 'Authenticator factor verified.');
    } else {
      try {
        await auth.unenrollMfa(enrollment.factorId);
      } on FeatureException {
        // A cancelled, unverified factor is harmless; keep the screen usable.
      }
    }
  }

  Future<void> _unenroll(MfaFactorInfo factor) async {
    final confirmed = await confirmAction(
      context,
      title: 'Remove authenticator?',
      description:
          'You will no longer be asked for a code from this authenticator.',
      action: 'Remove',
    );
    if (!confirmed || !mounted) return;
    try {
      await ref.read(stagingAuthProvider).unenrollMfa(factor.id);
      if (!mounted) return;
      setState(() => _mfa = _loadMfa());
      showMessage(context, 'Authenticator removed.');
    } on FeatureException catch (error) {
      if (mounted) showMessage(context, error.message);
    }
  }

  String _expiryLabel(DateTime? value) {
    if (value == null) return 'Unavailable';
    final local = value.toLocal();
    return '${local.year.toString().padLeft(4, '0')}-'
        '${local.month.toString().padLeft(2, '0')}-'
        '${local.day.toString().padLeft(2, '0')} '
        '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(stagingAuthProvider);
    final email = auth.email;
    final verified = auth.emailVerified;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Account security'),
        actions: [
          IconButton(
            tooltip: 'Refresh MFA status',
            onPressed: () => setState(() => _mfa = _loadMfa()),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: LivePage(
          children: [
            const SectionHeading('Account'),
            Panel(
              child: Column(
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.alternate_email),
                    title: Text(email ?? 'No email on this session'),
                    subtitle: Text(
                      verified ? 'Email verified' : 'Email not verified',
                    ),
                    trailing: verified
                        ? const Icon(Icons.verified_outlined)
                        : const Icon(Icons.error_outline),
                  ),
                  const Divider(),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.badge_outlined),
                    title: const Text('Observer ID'),
                    subtitle: SelectableText(widget.observerId),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.schedule),
                    title: const Text('Session refresh expires'),
                    subtitle: Text(_expiryLabel(auth.sessionExpiresAt)),
                  ),
                ],
              ),
            ),
            const SectionHeading('Credentials'),
            Panel(
              child: Column(
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.password),
                    title: const Text('Change password'),
                    subtitle: const Text(
                      'Update the password used for this account.',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ChangePasswordPage(),
                      ),
                    ),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.mark_email_read_outlined),
                    title: const Text('Change email'),
                    subtitle: const Text(
                      'Supabase sends confirmation messages before the change completes.',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ChangeEmailPage(currentEmail: email),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SectionHeading('Multi-factor authentication'),
            Panel(
              child: FutureBuilder<List<MfaFactorInfo>>(
                future: _mfa,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.lock_clock_outlined),
                      title: Text('Checking MFA status…'),
                    );
                  }
                  if (snapshot.hasError) {
                    return const ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.lock_outline),
                      title: Text('MFA status unavailable'),
                      subtitle: Text(
                        'The Supabase project or this session did not return MFA factors.',
                      ),
                    );
                  }
                  final factors = snapshot.data ?? const <MfaFactorInfo>[];
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.lock_outline),
                        title: Text(
                          factors.isEmpty
                              ? 'No authenticator factors enrolled'
                              : '${factors.length} authenticator factor(s)',
                        ),
                        subtitle: const Text(
                          'Enrollment protects the Supabase session. Backend '
                          'operations do not yet enforce an AAL2 claim, so MFA is '
                          'not a complete guarantee for every API request.',
                        ),
                      ),
                      for (final factor in factors)
                        ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            factor.verified
                                ? Icons.check_circle_outline
                                : Icons.pending_outlined,
                          ),
                          title: Text(
                            factor.friendlyName ?? 'Authenticator factor',
                          ),
                          subtitle: Text(
                            factor.verified ? 'Verified' : 'Unverified',
                          ),
                          trailing: IconButton(
                            tooltip: 'Remove authenticator',
                            onPressed: () => _unenroll(factor),
                            icon: const Icon(Icons.delete_outline),
                          ),
                        ),
                      if (factors.isEmpty)
                        OutlinedButton.icon(
                          onPressed: _enrollMfa,
                          icon: const Icon(Icons.qr_code_2),
                          label: const Text('Set up authenticator'),
                        ),
                    ],
                  );
                },
              ),
            ),
            const SectionHeading('Sessions'),
            Panel(
              child: Column(
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.logout),
                    title: const Text('Sign out on this device'),
                    subtitle: const Text(
                      'Clear this session and pending trip events on this device.',
                    ),
                    onTap: _signingOut
                        ? null
                        : () => _signOut(everywhere: false),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.devices_outlined),
                    title: const Text('Sign out everywhere'),
                    subtitle: const Text(
                      'Revoke refresh sessions for this account on all devices.',
                    ),
                    onTap: _signingOut
                        ? null
                        : () => _signOut(everywhere: true),
                  ),
                ],
              ),
            ),
            const SectionHeading('Danger zone'),
            Panel(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.delete_forever_outlined),
                title: const Text('Delete account'),
                subtitle: const Text(
                  'Unavailable: requires an approved server-side deletion workflow.',
                ),
                trailing: const Icon(Icons.info_outline),
                onTap: _deleteUnavailable,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MfaEnrollmentDialog extends ConsumerStatefulWidget {
  const _MfaEnrollmentDialog({
    required this.enrollment,
    required this.onVerify,
  });

  final MfaEnrollmentInfo enrollment;
  final Future<void> Function(String code) onVerify;

  @override
  ConsumerState<_MfaEnrollmentDialog> createState() =>
      _MfaEnrollmentDialogState();
}

class _MfaEnrollmentDialogState extends ConsumerState<_MfaEnrollmentDialog> {
  final _code = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (_submitting) return;
    final code = _code.text.trim();
    if (code.length < 6) {
      setState(() => _error = 'Enter the 6-digit code from your app.');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await widget.onVerify(code);
      if (mounted) Navigator.of(context).pop(true);
    } on FeatureException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Set up authenticator'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Add this secret to your authenticator app, then enter its current 6-digit code.',
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(8),
            ),
            child: SelectableText(
              widget.enrollment.secret,
              style: const TextStyle(fontFamily: 'monospace'),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Or use this setup URI: ${widget.enrollment.uri}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _code,
            keyboardType: TextInputType.number,
            maxLength: 6,
            decoration: const InputDecoration(
              labelText: '6-digit code',
              counterText: '',
            ),
            onSubmitted: (_) => _verify(),
          ),
          if (_error case final error?)
            Text(
              error,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: _submitting ? null : () => Navigator.of(context).pop(false),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: _submitting ? null : _verify,
        child: Text(_submitting ? 'Verifying…' : 'Verify'),
      ),
    ],
  );
}
