import 'availability.dart';
import 'demo_forecast.dart';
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
        AICopilotRepository,
        ObservationForecastRepository {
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
    ObservationWindow? sampleWindow,
  }) {
    final requirements = mission.requirements;
    final canShift =
        requirements.availability == AvailabilityMode.flexible ||
        requirements.availability == AvailabilityMode.allNight;
    final proposedStart = sampleWindow?.start;
    final length = Duration(minutes: requirements.minutes);
    final fitsPreferredSlot =
        proposedStart != null &&
        proposedStart.isAfter(requirements.readyAt) &&
        !proposedStart.add(length).isAfter(requirements.hardEnd);
    final start = canShift && fitsPreferredSlot
        ? proposedStart
        : requirements.readyAt;
    final requestedEnd = start.add(length);
    final end = requestedEnd.isBefore(requirements.hardEnd)
        ? requestedEnd
        : requirements.hardEnd;
    final fixtureOrder = partial ? demoCatalog.reversed : demoCatalog;
    final equipment =
        mission.equipment?.items
            .where((item) => !item.optional)
            .map((item) => item.name)
            .toList() ??
        <String>[];
    var slotStart = start;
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
            start: start,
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
        _candidate(mission, site, index: index, unavailable: unavailable),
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

  CandidateLocation _candidate(
    ObservationMission mission,
    ObservationLocation site, {
    required int index,
    required bool unavailable,
  }) {
    final requirements = mission.requirements;
    final evaluation = _evaluation(site);
    final forecast = demoForecast(
      site.coordinates,
      requirements.start,
      tonight,
    );
    final schedule = unavailable
        ? PreliminaryObservationSchedule(requestedCount: mission.targets.length)
        : _schedule(
            mission,
            partial: index > 0 || scenario == DemoScenario.partialVisibility,
            sampleWindow: forecast.recommended,
          );
    final included = schedule.targets.map((slot) => slot.targetId).toSet();
    final missing = mission.targets
        .where((target) => !included.contains(target.targetId))
        .toList();
    final missingMustSee = missing.any((target) => target.mustSee);
    final weather = scenario == DemoScenario.unfavorableWeather;
    final status = switch ((
      weather,
      schedule.targets.isEmpty || missingMustSee,
      forecast.overall == null,
    )) {
      (true, _, _) => AssessmentStatus.poorConditions,
      (_, true, _) => AssessmentStatus.infeasible,
      (_, _, true) => AssessmentStatus.insufficientData,
      _ => AssessmentStatus.suitable,
    };
    final demoScore = switch (status) {
      AssessmentStatus.suitable => index == 0 ? 88 : 73,
      AssessmentStatus.poorConditions => forecast.overall,
      _ => null,
    };
    final known = site.name != null;
    final equipment = mission.equipment;
    final assessment = SuitabilityAssessment(
      status: status,
      overall: demoScore,
      summary: switch (status) {
        AssessmentStatus.suitable =>
          missing.isEmpty
              ? 'The fixture schedule fits all requested targets.'
              : 'The fixture schedule fits only part of your target list.',
        AssessmentStatus.poorConditions =>
          known
              ? 'The overcast fixture closes this observation window.'
              : 'The scenario simulates an overcast window. Forecast coverage at these coordinates is unavailable.',
        AssessmentStatus.infeasible =>
          missingMustSee
              ? 'At least one must-see target is missing from the preliminary schedule.'
              : 'The fixture has no usable slots in the requested window.',
        AssessmentStatus.insufficientData =>
          'Local atmosphere and darkness data are unavailable. You can still use the illustrative schedule.',
      },
      canUseSchedule: schedule.targets.isNotEmpty && !missingMustSee,
      affectedTargetIds: missing.map((target) => target.targetId).toList(),
      affectedWindow: ObservationWindow(
        start: requirements.readyAt,
        end: requirements.hardEnd,
      ),
      hours: forecast.hours,
      factors: [
        SuitabilityFactor(
          label: 'Atmospheric quality',
          score: forecast.atmosphere,
          evidence: known
              ? '${evaluation.atmosphere.cloudPercent ?? 'Unknown'}% cloud cover in the fixture.'
              : 'Local readings unavailable.',
        ),
        SuitabilityFactor(
          label: 'Sky darkness',
          score: known ? 79 : null,
          evidence: known
              ? 'Illustrative Bortle ${evaluation.darkness.bortle}.'
              : 'No local darkness measurement or estimate.',
        ),
        SuitabilityFactor(
          label: 'Target observability',
          score: known ? (missing.isEmpty ? 87 : 57) : null,
          evidence:
              '${schedule.targets.length} of ${schedule.requestedCount} targets fit the illustrative schedule.',
        ),
        SuitabilityFactor(
          label: 'Equipment compatibility',
          evidence: equipment == null || equipment.items.isEmpty
              ? 'No equipment setup is selected. Review the target requirements.'
              : 'Setup: ${equipment.name}. Optical compatibility has not been evaluated.',
        ),
        SuitabilityFactor(
          label: 'Geographical suitability',
          evidence:
              '${site.terrain ?? 'Terrain unavailable'}. Routing, site access and horizon clearance are unverified.',
        ),
      ],
      alternatives: [
        if (weather || !known)
          'Compare another location or choose a different observing night.',
        if (missing.isNotEmpty)
          'Extend availability, shorten individual target durations or revise the target list.',
        if (missingMustSee || equipment == null)
          'Review target equipment and select a suitable setup before confirming.',
        if (requirements.returnDeadline != null)
          'Verify a route and allow time to return before your deadline.',
      ],
    );
    return CandidateLocation(
      evaluation: evaluation,
      schedule: schedule,
      score: demoScore,
      assessment: assessment,
      advantages: [
        if (requirements.locationMode == LocationMode.exact)
          'Uses your exact selection'
        else
          'Included in the Algiers-area demo',
      ],
      drawbacks: const ['Road access and travel time unavailable'],
    );
  }

  @override
  Future<ObservationForecast> forecast(
    Coordinates point,
    DateTime night,
  ) async {
    await _request();
    return demoForecast(point, night, tonight);
  }

  @override
  Future<List<TargetOutlook>> outlook(Coordinates point, DateTime night) async {
    final sample = await forecast(point, night);
    final window = sample.recommended;
    if (window == null) return [];
    return [
      TargetOutlook(targetId: 'M31', observability: 88, window: window),
      TargetOutlook(targetId: 'M42', observability: 81, window: window),
      TargetOutlook(targetId: 'JUP', observability: 76, window: window),
      const TargetOutlook(targetId: 'M45', observability: 72),
    ];
  }

  @override
  Future<List<ObservationLocation>> nearby(Coordinates origin) async {
    await _request();
    if (scenario == DemoScenario.noLocations ||
        scenario == DemoScenario.unfavorableWeather) {
      return [];
    }
    if (origin != homeOrigin && origin != demoLocations[1].coordinates) {
      return [];
    }
    return demoLocations
        .skip(1)
        .take(2)
        .where((site) => site.coordinates != origin)
        .toList();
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
