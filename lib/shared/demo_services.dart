import 'demo_catalog.dart';
import 'models.dart';
import 'repositories.dart';

class DemoServices
    implements
        LocationRepository,
        AstronomyRepository,
        RecommendationRepository,
        ObservationPlanRepository,
        FlightDeckRepository,
        AICopilotRepository {
  DemoServices(this.scenario);
  final DemoScenario scenario;

  Future<void> _request() async {
    await Future<void>.delayed(const Duration(milliseconds: 320));
    switch (scenario) {
      case DemoScenario.offline:
        throw const FeatureException(
          'You are offline in this demo scenario. Your saved missions remain available.',
          offline: true,
        );
      case DemoScenario.failedRequest:
        throw const FeatureException(
          'The demo service returned an error. Change the scenario or retry.',
        );
      default:
        break;
    }
  }

  @override
  List<CelestialTarget> get catalog => demoCatalog;

  @override
  AtmosphericConditions get tonight {
    final clouds =
        scenario == DemoScenario.unfavorableWeather ||
        scenario == DemoScenario.changedConditions;
    if (scenario == DemoScenario.offline ||
        scenario == DemoScenario.failedRequest) {
      return const AtmosphericConditions(source: DataSource.unavailable);
    }
    return AtmosphericConditions(
      summary: clouds ? 'Overcast' : 'Mostly clear',
      cloudPercent: clouds ? 89 : 14,
      humidityPercent: 46,
      seeing: clouds ? 'Poor' : 'Steady',
      transparency: clouds ? 'Low' : 'Good',
      windKmh: 9,
      temperatureC: 12,
      moonPercent: 22,
    );
  }

  @override
  SkyDarkness get tonightDarkness =>
      tonight.source == DataSource.unavailable ? noDarkness : demoDarkness;

  @override
  Future<List<ObservationLocation>> search(String query) async {
    await _request();
    final term = query.trim().toLowerCase();
    return demoLocations
        .where((site) => site.name!.toLowerCase().contains(term))
        .toList();
  }

  LocationEvaluation _evaluation(ObservationLocation site) =>
      LocationEvaluation(
        location: site,
        atmosphere: site.name == null
            ? const AtmosphericConditions(source: DataSource.unavailable)
            : tonight,
        darkness: site.name == null ? noDarkness : tonightDarkness,
      );

  ObservationLocation _site(Coordinates point) =>
      demoLocations.where((site) => site.coordinates == point).firstOrNull ??
      ObservationLocation(coordinates: point);

  @override
  Future<LocationEvaluation> evaluate(Coordinates coordinates) async {
    await _request();
    return _evaluation(_site(coordinates));
  }

  // The fixture uses a fixed catalog order and arbitrary time slots. It does
  // not infer visibility, darkness, weather or routing from a coordinate.
  PreliminaryObservationSchedule _schedule(
    ObservationMission mission, {
    required bool partial,
  }) {
    final requirements = mission.requirements;
    final allowedEnd = requirements.start.add(
      Duration(minutes: requirements.minutes),
    );
    final end = allowedEnd.isBefore(requirements.end)
        ? allowedEnd
        : requirements.end;
    final fixtureOrder = partial ? demoCatalog.reversed : demoCatalog;
    final equipment =
        mission.equipment?.items
            .where((item) => !item.optional)
            .map((item) => item.name)
            .toList() ??
        <String>[];
    var slotStart = requirements.start;
    final slots = <ScheduledTarget>[];
    for (final target in fixtureOrder) {
      final request = mission.targets
          .where((item) => item.targetId == target.id)
          .firstOrNull;
      if (request == null) continue;
      final slotEnd = slotStart.add(Duration(minutes: request.minutes));
      if (slotEnd.isAfter(end)) continue;
      slots.add(
        ScheduledTarget(
          targetId: target.id,
          start: slotStart,
          end: slotEnd,
          priority: request.priority,
          visibility: AstronomicalVisibility(
            label: 'Illustrative window',
            start: requirements.start,
            end: end,
          ),
          equipment: equipment,
          advice: request.preferences.isEmpty
              ? 'Start with a wide field, then adjust your framing.'
              : request.preferences,
        ),
      );
      if (partial && slots.length >= (mission.targets.length + 1) ~/ 2) break;
      slotStart = slotEnd.add(const Duration(minutes: 5));
    }
    return PreliminaryObservationSchedule(
      targets: slots,
      requestedCount: mission.targets.length,
    );
  }

  @override
  Future<LocationRecommendation> recommend(ObservationMission mission) async {
    await _request();
    final requirements = mission.requirements;
    final origin = requirements.origin;
    if (origin == null) {
      throw const FeatureException('Choose observation coordinates first.');
    }
    final mode = requirements.locationMode;
    final unavailable =
        scenario == DemoScenario.noLocations ||
        scenario == DemoScenario.unfavorableWeather;
    // Alternatives are an explicit demonstration set anchored in Algiers.
    // Arbitrary origins always support exact-coordinate evaluation.
    final demoAlternatives =
        origin == homeOrigin || origin == demoLocations[1].coordinates;
    final sites = switch (mode) {
      LocationMode.exact => [_site(origin)],
      LocationMode.alternatives when !unavailable && demoAlternatives => [
        ...demoLocations
            .skip(1)
            .take(2)
            .where((site) => site.coordinates != origin),
      ],
      LocationMode.alternatives => <ObservationLocation>[],
    };
    final candidates = [
      for (final (index, site) in sites.indexed)
        CandidateLocation(
          evaluation: _evaluation(site),
          schedule: unavailable
              ? PreliminaryObservationSchedule(
                  requestedCount: mission.targets.length,
                )
              : _schedule(
                  mission,
                  partial:
                      index > 0 || scenario == DemoScenario.partialVisibility,
                ),
          score: mode == LocationMode.alternatives
              ? (index == 0 ? 88 : 73)
              : null,
          advantages: [
            if (mode == LocationMode.exact)
              'Uses your exact selection'
            else
              'Included in the Algiers-area demo',
          ],
          drawbacks: [
            'Road access and travel time unavailable',
            if (unavailable) 'Demo scenario has no usable observing window',
          ],
        ),
    ];
    // Ranking consumes the candidates only after each carries its own fixture schedule.
    if (mode == LocationMode.alternatives) {
      candidates.sort((a, b) => (b.score ?? 0).compareTo(a.score ?? 0));
    }
    return LocationRecommendation(
      origin: origin,
      mode: mode,
      candidates: candidates,
    );
  }

  @override
  Future<ObservationPlan> create(CandidateLocation location) async {
    await _request();
    return ObservationPlan(
      versions: [
        ScheduleVersion(
          number: 1,
          createdAt: DateTime.now(),
          reason: 'Original demo schedule',
          targets: location.schedule.targets,
        ),
      ],
    );
  }

  @override
  Future<AtmosphericConditions> conditions(ObservationMission mission) async {
    await _request();
    return tonight;
  }

  @override
  Future<ScheduleVersion> propose(ObservationMission mission) async {
    await _request();
    final current = mission.plan!.current;
    final handled = mission.results.map((result) => result.targetId).toSet();
    final remaining = current.targets
        .where((slot) => !handled.contains(slot.targetId))
        .toList();
    if (remaining.isEmpty) {
      throw const FeatureException('There are no remaining targets to replan.');
    }
    final deferred = remaining.last;
    final updated = current.targets
        .where((slot) => slot.targetId != deferred.targetId)
        .toList();
    return ScheduleVersion(
      number: current.number + 1,
      createdAt: DateTime.now(),
      reason:
          'The demo scenario simulates increased cloud cover during the final window. The last pending target is deferred.',
      targets: updated,
      affectedTargetIds: [deferred.targetId],
    );
  }

  @override
  Future<AIMessage> reply(
    List<AIMessage> history,
    CopilotContext context,
  ) async {
    await _request();
    final question = history.last.text.toLowerCase();
    final deck = context.section == 'Flight Deck';
    final proposal = switch (question) {
      _
          when deck &&
              (question.contains('replan') ||
                  question.contains('unavailable')) =>
        AIActionProposal(
          action: AssistantAction.replan,
          label: 'Open replanning',
          missionId: context.missionId,
        ),
      _
          when question.contains('priority') &&
              context.targetId != null &&
              context.missionId != null =>
        AIActionProposal(
          action: AssistantAction.changePriority,
          label: 'Set current target to high priority',
          missionId: context.missionId,
          targetId: context.targetId,
          priority: Priority.high,
        ),
      _ when question.contains('add') && context.targetId != null =>
        AIActionProposal(
          action: AssistantAction.addTarget,
          label: 'Add target to a mission',
          targetId: context.targetId,
        ),
      _
          when question.contains('compare') ||
              question.contains('location recommended') =>
        AIActionProposal(
          action: AssistantAction.compareLocations,
          label: 'Open location comparison',
          missionId: context.missionId,
        ),
      _ when question.contains('plan') && !deck && context.missionId == null =>
        const AIActionProposal(
          action: AssistantAction.createMission,
          label: 'Open mission planner',
        ),
      _ => null,
    };
    final detail = switch (context.section) {
      'Explore' =>
        'The coordinate selection is ${context.coordinates?.label ?? 'still open'}. The darkness view includes the data source beside each value.',
      'Missions' =>
        'For ${context.missionName ?? 'a mission'}, compare each candidate’s preliminary schedule and how many of your targets fit the window.',
      'Flight Deck' =>
        'Check the conditions panel and the current schedule. You can review a demo change before accepting it.',
      'Equipment' =>
        'Compare your equipment profile with the equipment listed on each catalog target and check off what you pack.',
      'Community' =>
        'Shared sessions show an observer’s targets, equipment and the region they chose to publish.',
      'Profile' =>
        'Review your completed missions, reusable equipment and sharing preferences in your profile.',
      _ =>
        'The demo catalog includes Andromeda, Orion and Jupiter. Open a target to review the sample visibility and equipment suggestions.',
    };
    return AIMessage(
      text: 'Demo response · $detail',
      fromUser: false,
      sentAt: DateTime.now(),
      proposal: proposal,
    );
  }
}
