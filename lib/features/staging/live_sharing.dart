import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets.dart';
import '../../shared/providers.dart';
import '../../shared/repositories.dart';
import 'api_models.dart';
import 'live_api.dart';
import 'live_widgets.dart';

typedef ShareKey = ({String observerId, String sessionId});

final sharePreviewProvider = FutureProvider.autoDispose
    .family<SharePreviewDto, ShareKey>((ref, key) {
      final token = CancelToken();
      ref.onDispose(token.cancel);
      return ref
          .watch(liveApiProvider)
          .sharePreview(key.observerId, key.sessionId);
    }, retry: serviceRetry);

final publicationProvider = FutureProvider.autoDispose
    .family<PublicationDto?, ShareKey>((ref, key) {
      final token = CancelToken();
      ref.onDispose(token.cancel);
      return ref
          .watch(liveApiProvider)
          .publication(key.observerId, key.sessionId);
    }, retry: serviceRetry);

const _regions = <String>[
  'Algeria',
  'Algiers',
  'Blida',
  'Bouira',
  'Laghouat',
  "M'Sila",
  'Tamanrasset',
];

class LiveSessionSharePage extends ConsumerStatefulWidget {
  const LiveSessionSharePage({
    super.key,
    required this.observerId,
    required this.sessionId,
  });

  final String observerId;
  final String sessionId;

  @override
  ConsumerState<LiveSessionSharePage> createState() =>
      _LiveSessionSharePageState();
}

class _LiveSessionSharePageState extends ConsumerState<LiveSessionSharePage> {
  final _title = TextEditingController();
  final _caption = TextEditingController();
  bool _includeGear = true;
  String? _region;
  bool _initialized = false;
  bool _busy = false;
  String? _error;

  ShareKey get _key =>
      (observerId: widget.observerId, sessionId: widget.sessionId);

  @override
  void dispose() {
    _title.dispose();
    _caption.dispose();
    super.dispose();
  }

  void _seed(SharePreviewDto preview) {
    if (_initialized) return;
    _initialized = true;
    _title.text = preview.card.title;
    _caption.text = preview.card.caption ?? '';
    final region = preview.card.broadRegion;
    _region = region != null && _regions.contains(region) ? region : null;
  }

  Json _optionsBody() => {
    'title': _title.text.trim(),
    'caption': _caption.text.trim().isEmpty ? null : _caption.text.trim(),
    'includeGear': _includeGear,
    'broadRegion': _region,
  };

  String? _validateOptions() {
    final title = _title.text.trim();
    if (title.isEmpty) return 'Enter a title before publishing.';
    if (title.length > 120) return 'Titles are limited to 120 characters.';
    if (_caption.text.trim().length > 500) {
      return 'Captions are limited to 500 characters.';
    }
    return null;
  }

  Future<void> _update() async {
    if (_busy) return;
    final validation = _validateOptions();
    if (validation != null) {
      setState(() => _error = validation);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(liveApiProvider)
          .createSharePreview(
            widget.observerId,
            widget.sessionId,
            _optionsBody(),
          );
      ref.invalidate(sharePreviewProvider(_key));
      if (mounted) showMessage(context, 'Preview updated for review.');
    } on FeatureException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _publish(SharePreviewDto preview) async {
    final validation = _validateOptions();
    if (validation != null) {
      setState(() => _error = validation);
      return;
    }
    final confirmed = await confirmAction(
      context,
      title: 'Publish this session?',
      description:
          'The reviewed card becomes visible to other signed-in observers. '
          'Private notes, exact locations, routes, and skipped targets are never included.',
      action: 'Publish',
    );
    if (!confirmed || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final latest = await ref
          .read(liveApiProvider)
          .createSharePreview(
            widget.observerId,
            widget.sessionId,
            _optionsBody(),
          );
      await ref.read(liveApiProvider).publish(
        widget.observerId,
        widget.sessionId,
        {'previewId': latest.previewId, 'confirmed': true},
      );
      ref.invalidate(sharePreviewProvider(_key));
      ref.invalidate(publicationProvider(_key));
      if (mounted) showMessage(context, 'Session published.');
    } on FeatureException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _revoke() async {
    final confirmed = await confirmAction(
      context,
      title: 'Revoke publication?',
      description:
          'The session card disappears from feeds, profiles, and direct links.',
      action: 'Revoke',
    );
    if (!confirmed || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(liveApiProvider)
          .revokePublication(widget.observerId, widget.sessionId);
      ref.invalidate(publicationProvider(_key));
      if (mounted) showMessage(context, 'Publication revoked.');
    } on FeatureException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final preview = ref.watch(sharePreviewProvider(_key));
    final publication = ref.watch(publicationProvider(_key));
    return Scaffold(
      appBar: AppBar(title: const Text('Share session')),
      body: SafeArea(
        child: LiveAsync(
          value: preview,
          retry: () => ref.invalidate(sharePreviewProvider(_key)),
          loadingLabel: 'Preparing the private preview…',
          builder: (preview) {
            _seed(preview);
            final published = publication.asData?.value;
            return LivePage(
              children: [
                if (published != null)
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Published',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text('Since ${liveDate(published.publishedAt)}'),
                        const SizedBox(height: 8),
                        OutlinedButton(
                          onPressed: _busy ? null : _revoke,
                          child: const Text('Revoke publication'),
                        ),
                      ],
                    ),
                  ),
                const SectionHeading('Reviewed card'),
                Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        preview.card.title,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      Text(
                        'Observed ${liveDate(preview.card.observingDate, time: false)}',
                      ),
                      Text(
                        '${(preview.card.activeSeconds / 60).floor()} active minutes',
                      ),
                      if (preview.card.observedTargets.isNotEmpty)
                        Text(
                          'Targets: ${preview.card.observedTargets.map((item) => item.name).join(', ')}',
                        ),
                      if (preview.card.gear != null)
                        Text('Gear: ${preview.card.gear}'),
                      if (preview.card.broadRegion != null)
                        Text('Region: ${preview.card.broadRegion}'),
                      if (preview.card.caption != null)
                        Text('Caption: ${preview.card.caption}'),
                      if (preview.audience != null)
                        Text('Audience: ${preview.audience}'),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _title,
                  decoration: const InputDecoration(labelText: 'Title'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _caption,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Caption (plain text)',
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Include gear'),
                  value: _includeGear,
                  onChanged: _busy
                      ? null
                      : (value) => setState(() => _includeGear = value),
                ),
                DropdownButtonFormField<String>(
                  initialValue: _region,
                  decoration: const InputDecoration(labelText: 'Broad region'),
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text('Not specified'),
                    ),
                    for (final region in _regions)
                      DropdownMenuItem(value: region, child: Text(region)),
                  ],
                  onChanged: _busy
                      ? null
                      : (value) => setState(() => _region = value),
                ),
                if (_error case final error?) ...[
                  const SizedBox(height: 8),
                  Text(
                    error,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton(
                      onPressed: _busy ? null : _update,
                      child: const Text('Update preview'),
                    ),
                    FilledButton(
                      onPressed: _busy ? null : () => _publish(preview),
                      child: const Text('Review confirmed · publish'),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
