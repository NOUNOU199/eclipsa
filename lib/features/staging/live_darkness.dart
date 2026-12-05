import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets.dart';
import '../../shared/providers.dart';
import '../../shared/repositories.dart';
import 'api_models.dart';
import 'live_api.dart';
import 'live_explore.dart' show PointKey;
import 'live_widgets.dart';

final darknessQuizProvider = FutureProvider.autoDispose<QuizDto>(
  (ref) => ref.watch(liveApiProvider).darknessQuiz(),
  retry: serviceRetry,
);

final darknessReportsProvider = FutureProvider.autoDispose
    .family<List<DarknessReportDto>, String>((ref, observerId) {
      final token = CancelToken();
      ref.onDispose(token.cancel);
      return ref.watch(liveApiProvider).myDarknessReports(observerId);
    }, retry: serviceRetry);

class LiveDarknessQuizPage extends ConsumerStatefulWidget {
  const LiveDarknessQuizPage({
    super.key,
    required this.observerId,
    required this.point,
  });

  final String observerId;
  final PointKey point;

  @override
  ConsumerState<LiveDarknessQuizPage> createState() =>
      _LiveDarknessQuizPageState();
}

class _LiveDarknessQuizPageState extends ConsumerState<LiveDarknessQuizPage> {
  final Map<String, int> _answers = {};
  bool _submitting = false;
  DarknessReportDto? _result;
  String? _error;

  Future<void> _submit(QuizDto quiz) async {
    if (_submitting) return;
    if (_answers.length != quiz.questions.length) {
      setState(() => _error = 'Answer every question before submitting.');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final report = await ref
          .read(liveApiProvider)
          .submitDarknessReport(widget.observerId, {
            'lat': widget.point.lat,
            'lon': widget.point.lon,
            'version': quiz.version,
            'observedAt': DateTime.now().toUtc().toIso8601String(),
            'answers': _answers,
          });
      if (mounted) setState(() => _result = report);
      ref.invalidate(darknessReportsProvider(widget.observerId));
    } on FeatureException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final quiz = ref.watch(darknessQuizProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Darkness quiz')),
      body: SafeArea(
        child: LiveAsync(
          value: quiz,
          retry: () => ref.invalidate(darknessQuizProvider),
          loadingLabel: 'Fetching the fixed quiz…',
          builder: (quiz) => LivePage(
            children: [
              Text(
                'Record the sky you actually see at your location.',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              Text(
                'Quiz version ${quiz.version}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              for (final question in quiz.questions) ...[
                Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        question.question,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 6),
                      RadioGroup<int>(
                        groupValue: _answers[question.id],
                        onChanged: (value) =>
                            setState(() => _answers[question.id] = value!),
                        child: Column(
                          children: [
                            for (
                              var index = 0;
                              index < question.options.length;
                              index++
                            )
                              RadioListTile<int>(
                                contentPadding: EdgeInsets.zero,
                                dense: true,
                                value: index,
                                enabled: _result == null && !_submitting,
                                title: Text(question.options[index].text),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
              if (_error case final error?) ...[
                Text(
                  error,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                const SizedBox(height: 8),
              ],
              if (_result case final result?) ...[
                Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Report recorded',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Estimated Bortle class ${result.low}–${result.high}',
                      ),
                      if (result.sourceKind != null)
                        Text('Source kind: ${result.sourceKind}'),
                      Text('Observed ${liveDate(result.observedAt)}'),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              FilledButton(
                onPressed: _submitting || _result != null
                    ? null
                    : () => _submit(quiz),
                child: Text(_submitting ? 'Submitting…' : 'Submit report'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class LiveDarknessReportsPage extends ConsumerWidget {
  const LiveDarknessReportsPage({super.key, required this.observerId});
  final String observerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reports = ref.watch(darknessReportsProvider(observerId));
    return Scaffold(
      appBar: AppBar(title: const Text('My darkness reports')),
      body: SafeArea(
        child: LiveAsync(
          value: reports,
          retry: () => ref.invalidate(darknessReportsProvider(observerId)),
          loadingLabel: 'Loading private reports…',
          builder: (items) => items.isEmpty
              ? const LivePage(
                  children: [
                    EmptyPanel(
                      title: 'No reports yet',
                      description:
                          'Reports you submit from the quiz appear here.',
                    ),
                  ],
                )
              : LivePage(
                  children: [
                    for (final report in items)
                      Panel(
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text('Bortle ${report.low}–${report.high}'),
                          subtitle: Text(
                            '${liveDate(report.observedAt)} · '
                            '${report.sourceKind ?? 'field report'}',
                          ),
                        ),
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}
