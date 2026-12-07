import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets.dart';
import '../../shared/models.dart';
import '../../shared/providers.dart';
import '../../shared/repositories.dart';
import '../explore/catalog_page.dart';
import '../explore/map_services.dart';

export '../../shared/repositories.dart' show CopilotContext;

final _copilotHistoryProvider =
    NotifierProvider<_CopilotHistory, Map<String, List<AIMessage>>>(
      _CopilotHistory.new,
    );

class _CopilotHistory extends Notifier<Map<String, List<AIMessage>>> {
  @override
  Map<String, List<AIMessage>> build() => {};
  void add(String key, AIMessage message) {
    state = {
      ...state,
      key: [...?state[key], message],
    };
  }
}

Future<void> openCopilot(
  BuildContext context,
  CopilotContext scope, {
  VoidCallback? replan,
  ValueChanged<AIActionProposal>? onPlannerAction,
}) async {
  final proposal = await showModalBottomSheet<AIActionProposal>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => Consumer(
      builder: (context, ref, _) {
        if (ref.watch(hostedWorkspaceProvider) != null) {
          return const SafeArea(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Copilot is available in the offline demo. Use the planner for live recommendations.',
              ),
            ),
          );
        }
        return _CopilotSheet(scope);
      },
    ),
  );
  if (proposal == null || !context.mounted) return;
  if (proposal.action == AssistantAction.replan && replan != null) {
    replan();
    return;
  }
  if (onPlannerAction != null &&
      (proposal.action == AssistantAction.changePriority ||
          proposal.action == AssistantAction.compareLocations)) {
    onPlannerAction(proposal);
    return;
  }
  switch (proposal.action) {
    case AssistantAction.createMission:
      final coordinates = scope.coordinates;
      context.push(
        coordinates == null
            ? '/planner'
            : coordinateRoute('/planner', coordinates),
      );
    case AssistantAction.addTarget:
      if (proposal.targetId != null) {
        await addTargetToMission(context, proposal.targetId!);
      }
    case AssistantAction.changePriority:
      final missionId = proposal.missionId;
      final targetId = proposal.targetId;
      final priority = proposal.priority;
      if (missionId != null && targetId != null && priority != null) {
        context.push(
          '/planner/$missionId?step=1&target=$targetId&priority=${priority.name}',
        );
      }
    case AssistantAction.compareLocations:
      if (proposal.missionId != null) {
        context.push('/planner/${proposal.missionId}?step=4');
      } else {
        final point = scope.coordinates;
        context.push(
          point == null ? '/planner' : coordinateRoute('/planner', point),
        );
      }
    case AssistantAction.replan:
      if (proposal.missionId != null) {
        context.push('/flight/${proposal.missionId}?replan=1');
      }
  }
}

class _CopilotSheet extends ConsumerStatefulWidget {
  const _CopilotSheet(this.scope);
  final CopilotContext scope;
  @override
  ConsumerState<_CopilotSheet> createState() => _CopilotSheetState();
}

class _CopilotSheetState extends ConsumerState<_CopilotSheet> {
  final input = TextEditingController();
  final scroll = ScrollController();
  bool pending = false;
  Object? error;

  String get key => [
    widget.scope.section,
    widget.scope.missionId,
    widget.scope.targetId,
    widget.scope.coordinates?.latitude,
    widget.scope.coordinates?.longitude,
  ].join('|');

  @override
  void dispose() {
    input.dispose();
    scroll.dispose();
    super.dispose();
  }

  Future<void> send(String value, {bool retry = false}) async {
    final question = value.trim();
    if (pending || question.isEmpty) return;
    final history = ref.read(_copilotHistoryProvider.notifier);
    if (!retry) {
      history.add(
        key,
        AIMessage(text: question, fromUser: true, sentAt: DateTime.now()),
      );
    }
    if (!retry) input.clear();
    setState(() {
      pending = true;
      error = null;
    });
    _scrollToLatest();
    try {
      final messages = ref.read(_copilotHistoryProvider)[key]!;
      final response = await ref
          .read(copilotRepositoryProvider)
          .reply(messages, widget.scope);
      if (mounted) history.add(key, response);
    } catch (failure) {
      if (mounted) setState(() => error = failure);
    } finally {
      if (mounted) setState(() => pending = false);
      _scrollToLatest();
    }
  }

  void _scrollToLatest() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted && scroll.hasClients) {
      scroll.animateTo(
        scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    }
  });

  List<String> get suggestions => switch (widget.scope.section) {
    'Explore' => [
      'Explain the sky darkness here',
      if (widget.scope.targetId != null)
        'Add this target to a mission'
      else
        'Compare locations',
    ],
    'Missions' => [
      'Why was this location recommended?',
      'Explain my observation schedule',
      if (widget.scope.targetId != null) 'Change target priority',
    ],
    'Flight Deck' => [
      'Explain my observation conditions',
      'What if my target becomes unavailable?',
    ],
    'Equipment' => ['Is my equipment compatible with these targets?'],
    'Community' => ['What is shared in an observation session?'],
    'Profile' => ['Where is my observation history?'],
    _ => ['What can I observe tonight?', 'Help me plan an observation'],
  };

  @override
  Widget build(BuildContext context) {
    final messages = ref.watch(_copilotHistoryProvider)[key] ?? [];
    final theme = Theme.of(context);
    return AnimatedPadding(
      duration: const Duration(milliseconds: 170),
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height:
            (MediaQuery.sizeOf(context).height * .72 -
                    MediaQuery.viewInsetsOf(context).bottom)
                .clamp(230, 720)
                .toDouble(),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(Icons.auto_awesome_outlined, size: 24),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Observation Copilot',
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close Copilot',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                Text(
                  [
                    'Demo assistant',
                    widget.scope.section,
                    if (widget.scope.missionName != null)
                      widget.scope.missionName!,
                    if (widget.scope.coordinates != null)
                      widget.scope.coordinates!.label,
                  ].join(' · '),
                ),
                const Divider(height: 22),
                Expanded(
                  child: ListView(
                    controller: scroll,
                    children: [
                      if (messages.isEmpty) ...[
                        const Text('What would you like to explore?'),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final question in suggestions)
                              ActionChip(
                                label: Text(question),
                                onPressed: pending
                                    ? null
                                    : () => send(question),
                              ),
                          ],
                        ),
                      ],
                      for (final message in messages)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Align(
                            alignment: message.fromUser
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth:
                                    MediaQuery.sizeOf(context).width * .76,
                              ),
                              child: Panel(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      message.text,
                                      style: TextStyle(
                                        color: theme.colorScheme.onSurface,
                                      ),
                                    ),
                                    if (message.proposal
                                        case final AIActionProposal
                                            proposal) ...[
                                      const SizedBox(height: 9),
                                      OutlinedButton.icon(
                                        onPressed: pending
                                            ? null
                                            : () async {
                                                final approved =
                                                    await confirmAction(
                                                      context,
                                                      title: proposal.label,
                                                      description:
                                                          'Apply this suggestion in AstroGaze?',
                                                      action: 'Confirm action',
                                                    );
                                                if (approved &&
                                                    context.mounted) {
                                                  Navigator.pop(
                                                    context,
                                                    proposal,
                                                  );
                                                }
                                              },
                                        icon: const Icon(Icons.arrow_outward),
                                        label: Text(proposal.label),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (pending)
                        const LoadingPanel(label: 'Preparing a demo response…'),
                      if (error != null)
                        ErrorPanel(
                          error!,
                          retry: () => send(messages.last.text, retry: true),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: input,
                        textInputAction: TextInputAction.send,
                        onSubmitted: send,
                        decoration: const InputDecoration(
                          labelText: 'Ask Copilot',
                        ),
                      ),
                    ),
                    const SizedBox(width: 9),
                    IconButton.filled(
                      tooltip: 'Send message',
                      onPressed: pending ? null : () => send(input.text),
                      icon: const Icon(Icons.arrow_upward),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
