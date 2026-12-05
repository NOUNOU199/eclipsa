import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets.dart';
import '../../shared/providers.dart';
import '../../shared/repositories.dart';
import 'api_models.dart';
import 'event_queue.dart';
import 'live_account_security.dart';
import 'live_api.dart';
import 'live_equipment.dart';
import 'live_sharing.dart';
import 'live_widgets.dart';
import 'staging_auth.dart';

typedef SessionKey = ({String observerId, String sessionId});

final mySessionsProvider = FutureProvider.autoDispose
    .family<List<TripDto>, String>((ref, observerId) {
      final token = CancelToken();
      ref.onDispose(token.cancel);
      return ref.watch(liveApiProvider).sessions(observerId);
    }, retry: serviceRetry);

final sessionSummaryProvider = FutureProvider.autoDispose
    .family<SummaryDto, SessionKey>((ref, key) {
      final token = CancelToken();
      ref.onDispose(token.cancel);
      return ref
          .watch(liveApiProvider)
          .sessionSummary(key.observerId, key.sessionId);
    }, retry: serviceRetry);

class LiveProfilePage extends ConsumerWidget {
  const LiveProfilePage({super.key, required this.observerId});
  final String observerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(liveProfileProvider(observerId));
    final sessions = ref.watch(mySessionsProvider(observerId));
    return LivePage(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Profile',
                style: Theme.of(context).textTheme.headlineLarge,
              ),
            ),
            IconButton(
              tooltip: 'Refresh profile',
              onPressed: () => ref.invalidate(liveProfileProvider(observerId)),
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        LiveAsync(
          value: profile,
          retry: () => ref.invalidate(liveProfileProvider(observerId)),
          loadingLabel: 'Opening your profile…',
          builder: (profile) =>
              _ProfileView(observerId: observerId, profile: profile),
        ),
        const SizedBox(height: 20),
        Panel(
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.security_outlined),
            title: const Text('Account security'),
            subtitle: const Text(
              'Email, password, sessions, MFA status, and sign-out controls.',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => LiveAccountSecurityPage(observerId: observerId),
              ),
            ),
          ),
        ),
        Panel(
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.build_outlined),
            title: const Text('Equipment profiles'),
            subtitle: const Text(
              'Private gear saved by the backend and selectable in plans.',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => LiveEquipmentPage(observerId: observerId),
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        const SectionHeading('Completed sessions'),
        LiveAsync(
          value: sessions,
          retry: () => ref.invalidate(mySessionsProvider(observerId)),
          loadingLabel: 'Loading sessions…',
          builder: (items) => items.isEmpty
              ? const Text(
                  'Finish a trip to create a session that can be reviewed and shared.',
                )
              : Column(
                  children: [
                    for (final session in items)
                      if (session.session?.id case final sessionId?)
                        Panel(
                          child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              'Session ${liveDate(session.session!.startedAt, time: false)}',
                            ),
                            subtitle: Text(
                              '${(session.session!.recordedActiveSeconds / 60).floor()} active minutes · '
                              '${titleCase(session.phase ?? 'finished')}',
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => LiveSessionPage(
                                  observerId: observerId,
                                  sessionId: sessionId,
                                ),
                              ),
                            ),
                          ),
                        ),
                  ],
                ),
        ),
        const SizedBox(height: 24),
        OutlinedButton.icon(
          onPressed: () async {
            final confirmed = await confirmAction(
              context,
              title: 'Sign out?',
              description:
                  'Private caches and pending trip events for this account are cleared.',
              action: 'Sign out',
            );
            if (!confirmed || !context.mounted) return;
            await ref.read(tripEventQueueProvider).clear(observerId);
            await ref.read(stagingAuthProvider).signOut();
          },
          icon: const Icon(Icons.logout),
          label: const Text('Sign out'),
        ),
        const SizedBox(height: 10),
        Text(
          'AI Copilot is unavailable in the live app because the backend contract does not expose a Copilot endpoint.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _ProfileView extends ConsumerStatefulWidget {
  const _ProfileView({required this.observerId, required this.profile});
  final String observerId;
  final MyProfileDto profile;

  @override
  ConsumerState<_ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends ConsumerState<_ProfileView> {
  late final TextEditingController _handle;
  late final TextEditingController _name;
  late final TextEditingController _bio;
  late bool _discoverable;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _handle = TextEditingController(text: widget.profile.handle ?? '');
    _name = TextEditingController(text: widget.profile.displayName ?? '');
    _bio = TextEditingController(text: widget.profile.bio ?? '');
    _discoverable = widget.profile.discoverable;
  }

  @override
  void dispose() {
    _handle.dispose();
    _name.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await ref.read(liveApiProvider).patchProfile(widget.observerId, {
        if (_handle.text.trim().isNotEmpty) 'handle': _handle.text.trim(),
        if (_name.text.trim().isNotEmpty) 'displayName': _name.text.trim(),
        'bio': _bio.text.trim().isEmpty ? null : _bio.text.trim(),
        'discoverable': _discoverable,
      });
      ref.invalidate(liveProfileProvider(widget.observerId));
      if (mounted) showMessage(context, 'Profile saved.');
    } on FeatureException catch (error) {
      if (mounted) {
        showMessage(
          context,
          error.statusCode == 409 || error.statusCode == 422
              ? 'That handle is invalid or already taken.'
              : error.message,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.profile;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
              radius: 26,
              child: Text(
                (profile.displayName?.isNotEmpty ?? false)
                    ? profile.displayName![0].toUpperCase()
                    : '?',
              ),
            ),
            title: Text(profile.displayName ?? 'New observer'),
            subtitle: Text(
              profile.handle == null ? 'No handle yet' : '@${profile.handle}',
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _handle,
            decoration: const InputDecoration(labelText: 'Handle (unique)'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Display name'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _bio,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Bio (plain text)'),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Discoverable'),
            subtitle: const Text(
              'Profiles are private until discovery is enabled. Disabling it revokes publications.',
            ),
            value: _discoverable,
            onChanged: _busy
                ? null
                : (value) => setState(() => _discoverable = value),
          ),
          FilledButton(
            onPressed: _busy ? null : _save,
            child: Text(_busy ? 'Saving…' : 'Save profile'),
          ),
        ],
      ),
    );
  }
}

class LiveSessionPage extends ConsumerWidget {
  const LiveSessionPage({
    super.key,
    required this.observerId,
    required this.sessionId,
  });

  final String observerId;
  final String sessionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = (observerId: observerId, sessionId: sessionId);
    final summary = ref.watch(sessionSummaryProvider(key));
    return Scaffold(
      appBar: AppBar(
        title: const Text('Session'),
        actions: [
          IconButton(
            tooltip: 'Refresh session',
            onPressed: () => ref.invalidate(sessionSummaryProvider(key)),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: LiveAsync(
          value: summary,
          retry: () => ref.invalidate(sessionSummaryProvider(key)),
          loadingLabel: 'Opening the private session…',
          builder: (summary) {
            final session = summary.trip.session;
            final timeZone = summary.trip.timeZone;
            return LivePage(
              children: [
                Text(
                  '${titleCase(summary.trip.phase ?? 'finished')} session',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 4),
                Text('Site: ${summary.accepted.site.name}'),
                if (session != null) ...[
                  Text(
                    'Started ${liveDate(session.startedAt, timeZone: timeZone)}',
                  ),
                  if (session.endedAt != null)
                    Text(
                      'Ended ${liveDate(session.endedAt, timeZone: timeZone)}',
                    ),
                  Text(
                    '${(session.recordedActiveSeconds / 60).floor()} recorded active minutes',
                  ),
                ],
                const SizedBox(height: 14),
                const SectionHeading('Targets'),
                if (summary.targets.isEmpty)
                  const Text('No plan targets recorded.'),
                for (final target in summary.targets)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(target.name ?? shortId(target.targetId)),
                    subtitle: Text(
                      '${target.requiredMinutes ?? 0} min · priority ${target.priority ?? 3}',
                    ),
                  ),
                const SectionHeading('Accepted schedule'),
                if (summary.accepted.slots.isEmpty)
                  const Text('No accepted slots.'),
                for (final slot in summary.accepted.slots)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: Text(
                      '${liveDate(slot.startsAt, timeZone: timeZone)} – ${liveDate(slot.endsAt, timeZone: timeZone)}',
                    ),
                    subtitle: Text(titleCase(slot.kind)),
                  ),
                const SectionHeading('Original schedule'),
                if (summary.original.slots.isEmpty)
                  const Text('No original comparator schedule.')
                else
                  for (final slot in summary.original.slots)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      title: Text(
                        '${liveDate(slot.startsAt, timeZone: timeZone)} – '
                        '${liveDate(slot.endsAt, timeZone: timeZone)}',
                      ),
                      subtitle: Text(titleCase(slot.kind)),
                    ),
                if (summary.trip.completed.isNotEmpty ||
                    summary.trip.skipped.isNotEmpty) ...[
                  const SectionHeading('Target outcomes'),
                  for (final id in summary.trip.completed)
                    Text('Completed · ${shortId(id)}'),
                  for (final id in summary.trip.skipped)
                    Text('Skipped · ${shortId(id)}'),
                ],
                const SectionHeading('Recorded events'),
                if (summary.events.isEmpty) const Text('No events recorded.'),
                for (final event in summary.events)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: Text(titleCase(event.kind)),
                    subtitle: Text(
                      liveDate(event.occurredAt, timeZone: timeZone),
                    ),
                  ),
                if (summary.revisions.isNotEmpty) ...[
                  const SectionHeading('Revisions'),
                  for (final revision in summary.revisions)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        'Revision ${revision.version} · ${revision.status}',
                      ),
                      subtitle: Text(revision.reason),
                    ),
                ],
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => LiveSessionSharePage(
                        observerId: observerId,
                        sessionId: sessionId,
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.share_outlined),
                  label: const Text('Review and share this session'),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
