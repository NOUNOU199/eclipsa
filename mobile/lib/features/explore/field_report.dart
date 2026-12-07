import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets.dart';
import '../../integration/contracts.dart';
import '../../shared/models.dart';
import '../../shared/providers.dart';
import '../../shared/repositories.dart';

final darknessQuizProvider = FutureProvider.autoDispose<Json>(
  (ref) => ref.watch(hostedWorkspaceProvider)!.get('/darkness/quiz'),
  retry: (_, _) => null,
);
final darknessReportsProvider = FutureProvider.autoDispose<List<Json>>(
  (ref) => ref.watch(hostedWorkspaceProvider)!.listRows('/me/darkness-reports'),
  retry: (_, _) => null,
);

String _when(BuildContext context, String instant) {
  final local = DateTime.parse(instant).toLocal();
  final words = MaterialLocalizations.of(context);
  return '${words.formatMediumDate(local)} · '
      '${words.formatTimeOfDay(TimeOfDay.fromDateTime(local))}';
}

/// The observer's own sky reading at [point], like the web's field report.
class FieldReportSection extends ConsumerStatefulWidget {
  const FieldReportSection(this.point, {super.key});
  final Coordinates point;
  @override
  ConsumerState<FieldReportSection> createState() => _FieldReportSectionState();
}

class _FieldReportSectionState extends ConsumerState<FieldReportSection> {
  final answers = <String, int>{};
  Json? saved;
  String? failure;
  bool busy = false;
  bool showHistory = false;

  Future<void> _save(Json quiz) async {
    if (answers.length != rows(quiz['questions']).length) {
      setState(() => failure = 'Answer every question before saving.');
      return;
    }
    setState(() {
      busy = true;
      failure = null;
    });
    try {
      final report = await ref
          .read(hostedWorkspaceProvider)!
          .write('POST', '/darkness/reports', {
            'lat': widget.point.latitude,
            'lon': widget.point.longitude,
            'version': quiz['version'],
            'observedAt': DateTime.now().toUtc().toIso8601String(),
            'answers': Map.of(answers),
          });
      if (!mounted) return;
      ref.invalidate(darknessReportsProvider);
      setState(() {
        saved = report;
        answers.clear();
      });
    } on FeatureException catch (error) {
      if (mounted) setState(() => failure = error.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final quiz = ref.watch(darknessQuizProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeading('Darkness field report'),
        const Text('Record what you can see from this spot. Only you see it.'),
        const SizedBox(height: 12),
        quiz.when(
          loading: () => const LoadingPanel(label: 'Loading questions…'),
          error: (error, _) => ErrorPanel(
            error,
            retry: () => ref.invalidate(darknessQuizProvider),
          ),
          data: (value) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final question in rows(value['questions'])) ...[
                Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        question['question'] as String,
                        style: theme.textTheme.titleMedium,
                      ),
                      RadioGroup<int>(
                        groupValue: answers[question['q_id']],
                        onChanged: (choice) => setState(() {
                          answers[question['q_id'] as String] = choice!;
                          saved = null;
                          failure = null;
                        }),
                        child: Column(
                          children: [
                            for (final (index, option) in rows(
                              question['options'],
                            ).indexed)
                              RadioListTile<int>(
                                contentPadding: EdgeInsets.zero,
                                value: index,
                                enabled: !busy,
                                title: Text(option['text'] as String),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
              if (failure != null)
                Text(
                  failure!,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              if (saved != null)
                Semantics(
                  liveRegion: true,
                  child: Text(
                    'Report saved · Estimated Bortle '
                    '${saved!['low']}–${saved!['high']}',
                  ),
                ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: busy ? null : () => _save(value),
                child: Text(busy ? 'Saving…' : 'Save field report'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (!showHistory)
          TextButton(
            onPressed: () => setState(() => showHistory = true),
            child: const Text('Show previous reports'),
          )
        else
          ref
              .watch(darknessReportsProvider)
              .when(
                loading: () => const LoadingPanel(label: 'Loading reports…'),
                error: (error, _) => ErrorPanel(
                  error,
                  retry: () => ref.invalidate(darknessReportsProvider),
                ),
                data: (reports) => reports.isEmpty
                    ? const Text('No field reports recorded yet.')
                    : Column(
                        children: [
                          for (final report in reports)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                'Estimated Bortle '
                                '${report['low']}–${report['high']}',
                              ),
                              subtitle: Text(
                                _when(context, report['observedAt'] as String),
                              ),
                            ),
                        ],
                      ),
              ),
      ],
    );
  }
}
