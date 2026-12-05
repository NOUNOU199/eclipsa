"""Compare whole per-site drafts; no repeated raw darkness, Moon or weather penalties."""
from datetime import timedelta
import hashlib
import logging
from ..contracts import *
from ..astronomy import AstronomyEngine
from ..astronomy.engine import solar_safe
from ..geography import GeographyEngine
from ..observation_planning import ObservationPlanningEngine
from ..adapters import Model1Darkness
from ..adapters.providers.local import SuppliedWeather, SuppliedDarkness
from ..observation_planning.constraints import RELIABILITY

log=logging.getLogger(__name__)


def component_scores(schedule,geography,policy):
    route=geography.site.route
    route_minutes=route.outbound_minutes+route.return_minutes
    walk_km=route.walking_distance_m/1000
    travel_burden=1/(1+route_minutes/60+2*walk_km)
    access=1. if geography.site.access_status=="OPEN" and not geography.provisional else 0.
    travel=.7*travel_burden+.3*access
    horizon=geography.site.horizon
    horizon_reliability=(RELIABILITY[horizon.provenance.quality]*
        {"VERIFIED":1.,"REPORTED":.5,"UNKNOWN":0.}[horizon.confidence]) if horizon and horizon.points else 0.
    geographic_evidence=(RELIABILITY[route.provenance.quality]+RELIABILITY[geography.site.provenance.quality]+
        horizon_reliability+(1. if geography.site.elevation_m is not None else 0.))/4
    evidence=.6*schedule.evidence_quality+.4*geographic_evidence
    components={"must_see_completed":float(schedule.must_see_completed),"priority_coverage":schedule.priority_coverage,
        "schedule_quality":schedule.schedule_quality,"on_target_minutes":sum(s.on_target_minutes for s in schedule.slots),
        "travel_accessibility":travel,"evidence_quality":evidence}
    score=policy.quality_weight*schedule.schedule_quality+policy.travel_weight*travel+policy.evidence_weight*evidence
    return components,score


def ranking_key(plan):
    c=plan.component_scores
    return (-c["must_see_completed"],-c["priority_coverage"],-c["schedule_quality"],-c["on_target_minutes"],
            -c["travel_accessibility"],-c["evidence_quality"],plan.geography.site.id,plan.geography.available_windows[0].start_utc)


class SiteSelectionEngine:
    version="site-selection-0.1"

    def __init__(self,geography=None,astronomy=None,planner=None,weather=None,darkness=None):
        self.geography=geography or GeographyEngine()
        self.astronomy=astronomy or AstronomyEngine()
        self.planner=planner or ObservationPlanningEngine(self.astronomy)
        self.weather=weather or SuppliedWeather()
        self.darkness=darkness or Model1Darkness()

    def recommend(self,request):
        if not isinstance(request,PlanRequest): request=PlanRequest.model_validate(request)
        candidates=self.geography.candidates(request)
        plans=[]
        for geo in candidates.sites:
            site=geo.site
            hard=list(geo.hard_failures)
            explanations=[]
            log.info("candidate_evaluation",extra={"site_id":site.id,"geographically_feasible":geo.feasible})
            if not geo.feasible:
                plans.append(RankedSitePlan(geography=geo,eligible=False,hard_failures=hard,
                    explanations=[f"Rejected before astronomy: {', '.join(hard)}","No high score can override a hard travel/access constraint"]))
                continue
            results=[self.astronomy.calculate(site,t.target,w,request.equipment,request.created_at_utc,
                request.step_minutes,request.boundary_check_seconds) for w in geo.available_windows for t in request.targets]
            interval=TimeWindow(start_utc=geo.available_windows[0].start_utc,end_utc=geo.available_windows[-1].end_utc)
            try: weather=self.weather.snapshots(site,interval)
            except (OSError,RuntimeError,ValueError): weather=[]; explanations.append("Weather provider unavailable; provisional astronomy-only calculation")
            try: darkness=self.darkness.estimate(site,interval,request.created_at_utc)
            except (OSError,RuntimeError,ValueError):
                darkness=SuppliedDarkness().estimate(site,interval,request.created_at_utc)
                explanations.append("Darkness provider unavailable; no darkness value invented")
            draft=self.planner.build(site,request.targets,request.equipment,request.observer,geo.available_windows,
                results,weather,darkness,request.created_at_utc,request.step_minutes,request.boundary_check_seconds,
                conditions_policy=request.conditions_policy)
            expected={s.target_id for s in draft.slots}
            missing_must=[t.target.id for t in request.targets if t.must_see and t.target.id not in expected]
            if request.must_see_policy=="REQUIRE_ALL" and missing_must: hard.append("MUST_SEE_NOT_COMPLETED:"+",".join(missing_must))
            if any(not solar_safe(t.target,request.equipment) for t in request.targets): hard.append("SOLAR_PROTECTION_REQUIRED")
            if not draft.slots: hard.append("NO_FEASIBLE_TARGET")
            return_home=draft.slots[-1].end_utc+timedelta(minutes=geo.return_duration_minutes) if draft.slots else None
            if return_home and request.travel.return_by_utc and return_home>request.travel.return_by_utc: hard.append("RETURN_DEADLINE")
            explanations += [f"Expected targets: {', '.join(sorted(expected)) or 'none'}",
                f"Omitted targets and reasons: {draft.missed_targets or 'none'}",
                f"Baseline darkness: {darkness.brightness_mag_arcsec2} mag/arcsec²; reliability {darkness.provenance.quality}; method {darkness.provenance.method}",
                f"Travel: {site.route.outbound_minutes:g} min / {site.route.outbound_distance_km:g} km outbound; "
                f"{site.route.return_minutes:g} min / {site.route.return_distance_km:g} km return; final walk {site.route.walking_distance_m:g} m each way",
                f"Departure {geo.departure_utc.isoformat()}; arrival {geo.arrival_utc.isoformat()}; ready {geo.ready_utc.isoformat()}",
                f"Observation {draft.slots[0].start_utc.isoformat() if draft.slots else 'none'} through {draft.slots[-1].end_utc.isoformat() if draft.slots else 'none'}; return {return_home.isoformat() if return_home else 'not scheduled'}",
                f"Weather limitations: {', '.join(flag for flag in draft.quality_flags if any(k in flag for k in ['WEATHER','SEEING','TRANSPARENCY','AEROSOL','GUST','DEW'])) or 'see supplied weather provenance'}",
                f"Astronomy/skyline limitations: {', '.join(draft.quality_flags)}",
                "Alternative action: adjust date/start, shorten a requested block only with a revised request, or supply missing evidence"]
            if geo.provisional: explanations.append("PROVISIONAL: access or opening hours not verified; this is not a verified travel-ready destination")
            if not weather: explanations.append("Weather unavailable for this date; astronomy-only preliminary plan")
            if hard: explanations.append("Rejected by hard constraints: "+", ".join(hard))
            components,score=component_scores(draft,geo,request.policy)
            plans.append(RankedSitePlan(geography=geo,schedule=draft,eligible=not hard,hard_failures=hard,
                component_scores=components,overall_score=score,explanations=explanations,return_home_utc=return_home))
        eligible=sorted([p for p in plans if p.eligible],key=ranking_key)
        selected=eligible[0] if eligible else None
        alternatives=([*eligible[1:],*[p for p in plans if not p.eligible]]) if selected else plans
        if selected:
            selected.explanations.insert(0,"Won lexicographic comparison: must-see completion, priority coverage, duration-weighted schedule quality, useful duration, travel/access, evidence; deterministic ID/time tie-break")
            for alternative in eligible[1:]:
                alternative.explanations.insert(0,"Ranked lower by the documented lexicographic component comparison; no raw Moon/weather factors were added again")
        sources=sorted({p.geography.site.provenance.source for p in plans} |
            {p.schedule.darkness.provenance.source for p in plans if p.schedule} |
            {a.source for p in plans if p.schedule for a in p.schedule.astronomy_provenance} |
            {p.geography.site.route.provenance.source for p in plans if p.geography.site.route} |
            {w.source for p in plans if p.schedule for w in p.schedule.weather_provenance})
        digest=hashlib.sha256(request.model_dump_json().encode()+str([(p.geography.site.id,p.component_scores,p.hard_failures) for p in plans]).encode()).hexdigest()[:20]
        return BestObservationPlan(recommendation_id=digest,selected=selected,alternatives=alternatives,
            explanations=["Best feasible single-session plan among supplied dates/sites" if selected else "No site satisfies the hard constraints; inspect alternatives for blockers",
                          "Numeric score is an engineering summary, not calibrated accuracy or a substitute for the lexicographic hierarchy"],
            data_sources=sources,quality_flags=[*candidates.quality_flags,*(["SYNTHETIC_DEMO_DATA"] if request.synthetic_demo else []),
                *(selected.schedule.quality_flags if selected and selected.schedule else []),
                *(["PROVISIONAL_ACCESS_OR_HOURS"] if selected and selected.geography.provisional else [])],
            confidence_limitations=["No scientific confidence probability assigned", "No live weather, traffic or verified-site catalogue is bundled",
                "Skyline/equipment/weather evidence may be incomplete; inspect schedule quality flags", "Greedy schedule is feasible at documented sampled resolution, not globally optimal"],
            policy_version=request.policy.version,engine_versions={"astronomy":self.astronomy.version,"geography":self.geography.version,
                "observation_planning":self.planner.version,"site_selection":self.version},created_at_utc=request.created_at_utc,synthetic_demo=request.synthetic_demo)
