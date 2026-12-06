import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/photo_library.dart';
import '../../core/widgets.dart';
import '../../integration/contracts.dart';
import '../../shared/models.dart';
import '../../shared/providers.dart';
import '../flight_deck/flight_deck.dart' show editNotes;
import 'missions_page.dart';

class SessionPage extends ConsumerStatefulWidget {
  const SessionPage(this.id, {super.key});
  final String id;
  @override
  ConsumerState<SessionPage> createState() => _SessionPageState();
}

class _SessionPageState extends ConsumerState<SessionPage> {
  bool busy = false;

  Future<void> _run(Future<void> Function() action) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await action();
    } catch (error) {
      if (mounted) {
        showMessage(context, error.toString());
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _publish(ObservationMission mission) async {
    final hosted = ref.read(hostedWorkspaceProvider);
    if (hosted != null) {
      await _run(() async {
        final preview = await hosted.sharePreview(mission.id, {
          'includeGear': true,
        });
        if (!mounted) return;
        final card = object(preview['card']);
        final publish = await confirmAction(
          context,
          title: card['title'] as String? ?? 'Observing session',
          description: [
            'Visible to signed-in observers.',
            'Date: ${card['observingDate']}',
            'Observing minutes: ${((card['activeSeconds'] as num?) ?? 0) ~/ 60}',
            ...rows(
              card['observedTargets'],
            ).map((target) => target['name'] as String),
            if (card['gear'] != null) 'Gear: ${card['gear']}',
          ].join('\n'),
          action: 'Publish reviewed card',
        );
        if (!publish || !mounted) return;
        await ref
            .read(workspaceProvider.notifier)
            .apply(
              hosted.confirmPublication(
                mission.id,
                preview['previewId'] as String,
              ),
            );
        if (mounted) showMessage(context, 'Session published.');
      });
      return;
    }
    final workspace = ref.read(workspaceProvider).requireValue;
    final session = mission.session!;
    final coords = mission.selectedLocation?.evaluation.location.coordinates;
    final publication = await showDialog<_Publication>(
      context: context,
      builder: (_) => _ShareDialog(
        coordinates: coords,
        allowCoordinates: workspace.settings.shareCoordinates,
        hasPhotos: session.photoPaths.isNotEmpty,
        hasNotes: session.notes.isNotEmpty,
      ),
    );
    if (!mounted || publication == null) return;
    final catalog = ref.read(catalogProvider);
    await _run(() async {
      await ref
          .read(workspaceProvider.notifier)
          .apply(
            ref
                .read(communityRepositoryProvider)
                .publish(
                  CommunityPost(
                    id: mission.id,
                    observer: workspace.profile,
                    date: session.endedAt,
                    region: publication.region,
                    targets: session.results
                        .where(
                          (result) => result.outcome == TargetOutcome.observed,
                        )
                        .map(
                          (item) =>
                              catalog
                                  .where((target) => target.id == item.targetId)
                                  .firstOrNull
                                  ?.name ??
                              item.targetId,
                        )
                        .toList(),
                    equipment:
                        mission.equipment?.items
                            .map((item) => item.name)
                            .toList() ??
                        [],
                    minutes: Duration(
                      seconds: session.elapsedSeconds,
                    ).inMinutes,
                    description: publication.includeNotes
                        ? session.notes
                        : 'A completed observing session.',
                    photos: publication.includePhotos ? session.photoPaths : [],
                    publicCoordinates: publication.coordinates ? coords : null,
                  ),
                ),
          );
      if (mounted) showMessage(context, 'Published to the demo feed.');
    });
  }

  @override
  Widget build(BuildContext context) {
    final mission = ref.watch(missionProvider(widget.id));
    final session = mission?.session;
    if (mission == null || session == null) return const MissionUnavailable();
    final published = ref
        .watch(workspaceProvider)
        .requireValue
        .posts
        .any((post) => post.id == mission.id);
    final observed = session.results
        .where((result) => result.outcome == TargetOutcome.observed)
        .length;
    final total = session.results.length;
    final elapsed = Duration(seconds: session.elapsedSeconds);
    final duration = elapsed.inMinutes == 0
        ? '${elapsed.inSeconds} sec'
        : '${elapsed.inMinutes} min';
    return Scaffold(
      appBar: AppBar(title: const Text('Session summary')),
      body: PageBody(
        children: [
          const StatusLabel('Completed', icon: Icons.check_circle_outline),
          const SizedBox(height: 8),
          Text(
            missionName(mission),
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          Text(
            '${locationName(mission)} · ${dateLabel(context, session.endedAt)}',
          ),
          const SizedBox(height: 15),
          Panel(
            child: Wrap(
              spacing: 18,
              runSpacing: 12,
              children: [
                Metric('Time observing', duration),
                Metric('Observed', '$observed'),
                Metric('Skipped', '${total - observed}'),
                Metric(
                  'Original schedule',
                  total == 0
                      ? '—'
                      : '${(observed * 100 / total).round()}% observed',
                ),
              ],
            ),
          ),
          const SectionHeading('Target log'),
          if (session.results.isEmpty) const Text('No results were recorded.'),
          for (final result in session.results)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                result.outcome == TargetOutcome.observed
                    ? Icons.check_circle_outline
                    : Icons.skip_next_outlined,
              ),
              title: Text(
                ref.watch(targetProvider(result.targetId))?.name ??
                    result.targetId,
              ),
              subtitle: Text(namedEnum(result.outcome)),
            ),
          const SectionHeading('Equipment used'),
          Text(
            mission.equipment?.items.map((item) => item.name).join(' · ') ??
                'No equipment profile',
          ),
          SectionHeading(
            'Observation notes',
            action: 'Edit',
            onAction: busy
                ? null
                : () async {
                    final value = await editNotes(context, session.notes);
                    if (value != null && mounted) {
                      await _run(
                        () => ref
                            .read(workspaceProvider.notifier)
                            .saveMission(
                              mission.copyWith(
                                notes: value,
                                session: session.copyWith(notes: value),
                              ),
                            ),
                      );
                    }
                  },
          ),
          Panel(
            child: Text(
              session.notes.isEmpty ? 'No notes added.' : session.notes,
            ),
          ),
          SectionHeading(
            'Session photos',
            action: 'Add photo',
            onAction: busy
                ? null
                : () => _run(() async {
                    final image = await ref.read(photoLibraryProvider).pick();
                    if (image != null && mounted) {
                      await ref
                          .read(workspaceProvider.notifier)
                          .saveMission(
                            mission.copyWith(
                              session: session.copyWith(
                                photoPaths: [...session.photoPaths, image],
                              ),
                            ),
                          );
                    }
                  }),
          ),
          if (session.photoPaths.isEmpty) const Text('No photographs added.'),
          for (final image in session.photoPaths)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: AspectRatio(aspectRatio: 1.7, child: AstroImage(image)),
              ),
            ),
          const SizedBox(height: 23),
          FilledButton.icon(
            onPressed: busy
                ? null
                : published
                ? () => context.push('/post/${mission.id}')
                : () => _publish(mission),
            icon: Icon(published ? Icons.public : Icons.ios_share),
            label: Text(
              published ? 'View published session' : 'Publish to community',
            ),
          ),
        ],
      ),
    );
  }
}

class _Publication {
  const _Publication(
    this.region,
    this.coordinates,
    this.includeNotes,
    this.includePhotos,
  );
  final String region;
  final bool coordinates;
  final bool includeNotes;
  final bool includePhotos;
}

class _ShareDialog extends StatefulWidget {
  const _ShareDialog({
    required this.coordinates,
    required this.allowCoordinates,
    required this.hasPhotos,
    required this.hasNotes,
  });
  final Coordinates? coordinates;
  final bool allowCoordinates;
  final bool hasPhotos;
  final bool hasNotes;
  @override
  State<_ShareDialog> createState() => _ShareDialogState();
}

class _ShareDialogState extends State<_ShareDialog> {
  bool includeCoordinates = false;
  bool includePhotos = false;
  bool includeNotes = false;
  String region = '';
  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: const Text('Publish session'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Choose what appears in the demo feed. Coordinates are private by default.',
        ),
        const SizedBox(height: 12),
        TextField(
          decoration: const InputDecoration(
            labelText: 'General region',
            hintText: 'e.g. Northern Algeria',
          ),
          onChanged: (value) => region = value.trim(),
        ),
        if (widget.hasNotes)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Include session notes'),
            value: includeNotes,
            onChanged: (value) => setState(() => includeNotes = value ?? false),
          ),
        if (widget.hasPhotos)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Include session photos'),
            value: includePhotos,
            onChanged: (value) =>
                setState(() => includePhotos = value ?? false),
          ),
        if (widget.allowCoordinates && widget.coordinates != null)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Publish exact coordinates'),
            subtitle: Text(widget.coordinates!.label),
            value: includeCoordinates,
            onChanged: (value) =>
                setState(() => includeCoordinates = value ?? false),
          ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(
          context,
          _Publication(
            region.isEmpty ? 'Region withheld' : region,
            includeCoordinates,
            includeNotes,
            includePhotos,
          ),
        ),
        child: const Text('Publish'),
      ),
    ],
  );
}
