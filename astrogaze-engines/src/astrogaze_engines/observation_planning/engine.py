"""Deterministic greedy schedule for exactly one site; this engine never selects sites."""
from datetime import timedelta
import math
import numpy as np
from ..contracts import *
from ..astronomy.engine import AstronomyEngine, grid, DEEP
from ..adapters.model2_conditions import Model2Conditions
from .constraints import equipment_check, environment_at, darkness_component


def angular_distance(a,b):
    alt1,alt2=math.radians(a.altitude_deg),math.radians(b.altitude_deg)
    cos=math.sin(alt1)*math.sin(alt2)+math.cos(alt1)*math.cos(alt2)*math.cos(math.radians(a.azimuth_deg-b.azimuth_deg))
    return math.degrees(math.acos(max(-1,min(1,cos))))


def observation_segments(start,request,equipment,observer,transits):
    """Reserve whole exposures and a genuine equatorial flip; no exposure straddles a flip."""
    duration=request.duration_minutes*60
    photo=observer.technique==ObservingTechnique.ASTROPHOTOGRAPHY
    exposure=equipment.exposure_seconds if photo else duration
    if photo and exposure>duration: return None
    on_target=math.ceil(duration/exposure)*exposure if photo else duration
    end=start+timedelta(seconds=on_target)
    flip=next((t for t in transits if start<t<end),None) if equipment.mount_type=="equatorial" and equipment.meridian_flip_required is True else None
    if flip is None:
        return end,[TimeWindow(start_utc=start,end_utc=end)],None,on_target/60
    if equipment.meridian_flip_minutes<=0: return None
    before=(flip-start).total_seconds()
    before=(math.floor(before/exposure)*exposure) if photo else before
    # A single requested uninterrupted exposure cannot be split at transit.
    if photo and before==0: return None
    before_end=start+timedelta(seconds=before)
    resume=flip+timedelta(minutes=equipment.meridian_flip_minutes)
    end=resume+timedelta(seconds=on_target-before)
    segments=[]
    if before_end>start: segments.append(TimeWindow(start_utc=start,end_utc=before_end))
    if end>resume: segments.append(TimeWindow(start_utc=resume,end_utc=end))
    return end,segments,flip,on_target/60


class ObservationPlanningEngine:
    version="scheduler-0.1"

    def __init__(self,astronomy=None,conditions=None):
        self.astronomy=astronomy or AstronomyEngine()
        self.conditions=conditions or Model2Conditions()

    def build(self,site,targets,equipment,observer,available_windows,astronomy_results,weather,darkness,
              created_at_utc,step_minutes=5,boundary_check_seconds=30,actual_start_utc=None,conditions_policy=None):
        conditions_policy=conditions_policy or ConditionsPolicy()
        if any(r.site_id!=site.id for r in astronomy_results): raise ValueError("Astronomy/site alignment mismatch")
        if darkness.site_id!=site.id or any(w.site_id!=site.id for w in weather): raise ValueError("Environmental/site alignment mismatch")
        results={t.target.id:[r for r in astronomy_results if r.target_id==t.target.id] for t in targets}
        def closes(t):
            windows=[w for r in results[t.target.id] for w in r.visibility_windows]
            return min((w.end_utc for w in windows),default=created_at_utc+timedelta(days=36500))
        ordered=sorted(targets,key=lambda t:(not t.must_see,-t.priority,closes(t),t.target.id))
        cursor=max(available_windows[0].start_utc,actual_start_utc or available_windows[0].start_utc) if available_windows else created_at_utc
        slots=[]; missed={}; all_flags=set(); previous_point=None; evidence_values=[]
        for request in ordered:
            target=request.target
            incompatible,equipment_flags=equipment_check(target,observer,equipment)
            dark_score,dark_reliability,dark_reasons,dark_flags=darkness_component(target,darkness)
            reasons=set(incompatible+dark_reasons)
            all_flags.update(equipment_flags+dark_flags)
            usable=[w for result in results[target.id] if result.capability=="AVAILABLE" for w in result.visibility_windows]
            transits=[t for result in results[target.id] for t in result.transit_utc]
            for result in results[target.id]: all_flags.update(result.quality_flags)
            if not usable:
                for result in results[target.id]:
                    reasons.add(result.capability if result.capability!="AVAILABLE" else "NO_ASTRONOMICAL_WINDOW")
                    reasons.update(reason for p in result.points for reason in p.reasons)
                if not results[target.id]: reasons.add("ASTRONOMY_UNAVAILABLE")
            if incompatible or dark_reasons or not usable:
                missed[target.id]=sorted(reasons); continue
            chosen=None
            for available in sorted(available_windows,key=lambda w:w.start_utc):
                if available.end_utc<=cursor: continue
                for visibility in sorted(usable,key=lambda w:w.start_utc):
                    transition_start=max(cursor,available.start_utc,visibility.start_utc)
                    stop=min(available.end_utc,visibility.end_utc)
                    if transition_start>=stop: continue
                    while transition_start<stop:
                        preliminary=self.astronomy.evaluate_points(site,target,[transition_start],equipment)[0]
                        if equipment.instrument_type=="none": move=0.
                        elif equipment.slew_speed_deg_s:
                            distance=angular_distance(previous_point,preliminary) if previous_point else 180.
                            move=distance/equipment.slew_speed_deg_s/60
                        else: move=5.
                        transition=move+(equipment.settling_seconds/60 if equipment.instrument_type!="none" else 0)
                        # If crossing the meridian in the pointing phase, reserve flip there too.
                        initial_start=transition_start+timedelta(minutes=transition)
                        flip_during_transition=next((t for t in transits if transition_start<=t<=initial_start),None)
                        if flip_during_transition and equipment.mount_type=="equatorial" and equipment.meridian_flip_required is True:
                            transition+=equipment.meridian_flip_minutes
                        start=transition_start+timedelta(minutes=transition)
                        timeline=observation_segments(start,request,equipment,observer,transits)
                        if timeline is None:
                            reasons.add("CONTINUOUS_EXPOSURE_OR_MERIDIAN_FLIP_CONFLICT")
                            transition_start+=timedelta(minutes=step_minutes); continue
                        end,segments,flip,on_target=timeline
                        if end>stop:
                            reasons.add("INSUFFICIENT_CONTINUOUS_WINDOW")
                            break
                        check_times=grid(TimeWindow(start_utc=start,end_utc=end),boundary_check_seconds)
                        # Include forecast discontinuities, not only regularly spaced samples.
                        check_times=sorted(set(check_times+[b for w in weather for b in [w.interval.start_utc,w.interval.end_utc] if start<b<end]))
                        points=self.astronomy.evaluate_points(site,target,check_times,equipment)
                        failures={reason for p in points for reason in p.reasons}
                        flags=set(equipment_flags+dark_flags)
                        atmosphere=[]; reliability=[]
                        for instant in check_times:
                            score,confidence,fail,warnings=environment_at(min(instant,end-timedelta(microseconds=1)),weather,equipment,observer,self.conditions,created_at_utc,conditions_policy)
                            failures.update(fail); flags.update(warnings)
                            atmosphere.append(score); reliability.append(confidence)
                        if failures:
                            reasons.update(failures)
                            transition_start+=timedelta(minutes=step_minutes); continue
                        altitude_score=float(np.mean([max(0,math.sin(math.radians(p.altitude_deg))) for p in points]))
                        moon_factor=1.
                        if target.category in DEEP:
                            moon_factor=float(np.mean([1-.5*p.moon_illumination*max(0,math.sin(math.radians(p.moon_altitude_deg)))*(1-p.moon_separation_deg/180) for p in points]))
                        geometry=altitude_score*moon_factor
                        equipment_score=1. if not equipment_flags else .4
                        atmospheric_score=min(atmosphere)
                        dark_weight=.2 if target.category in DEEP else 0.
                        geometry_weight=.55-dark_weight
                        components={"geometry_including_single_moon_factor":geometry,"baseline_darkness":dark_score,
                                    "atmosphere":atmospheric_score,"equipment":equipment_score}
                        quality=geometry_weight*geometry+dark_weight*dark_score+.35*atmospheric_score+.1*equipment_score
                        pointing=points[0]
                        instructions=[f"Point azimuth {pointing.azimuth_deg:.1f}°, altitude {pointing.altitude_deg:.1f}°",
                                      f"Reserve {transition:.2f} min for pointing and settling"]
                        if target.category in {TargetCategory.SUN,TargetCategory.SOLAR_ECLIPSE} or target.solar_hazard:
                            instructions.append("Certified instrument-compatible solar protection must remain in place; never use an unfiltered finder")
                        if flip: instructions.append(f"Pause between exposures for equatorial meridian flip at {flip.isoformat()}; reserve {equipment.meridian_flip_minutes} min")
                        if flip_during_transition and equipment.mount_type=="equatorial" and equipment.meridian_flip_required is True:
                            instructions.append("Meridian flip reserved within pointing transition")
                        chosen=ObservationSlot(site_id=site.id,target_id=target.id,start_utc=start,end_utc=end,
                            duration_minutes=(end-start).total_seconds()/60,on_target_minutes=on_target,observing_segments=segments,
                            altitude_deg=pointing.altitude_deg,azimuth_deg=pointing.azimuth_deg,transition_start_utc=transition_start,
                            transition_minutes=transition,quality=quality,components=components,instructions=instructions,
                            meridian_flip_utc=flip or (flip_during_transition if equipment.mount_type=="equatorial" and equipment.meridian_flip_required else None),quality_flags=sorted(flags))
                        previous_point=points[-1]
                        evidence_values.append((min(reliability)+dark_reliability)/2)
                        break
                    if chosen: break
                if chosen: break
            if chosen:
                slots.append(chosen); cursor=chosen.end_utc; all_flags.update(chosen.quality_flags)
            else: missed[target.id]=sorted(reasons or {"NO_SLOT_AFTER_HIGHER_PRIORITY_TARGETS"})
        completed={s.target_id for s in slots}
        total_priority=sum(t.priority for t in targets)
        total_duration=sum(s.on_target_minutes for s in slots)
        warnings=["Deterministic greedy heuristic; no global optimality claim", "Continuous geometry sampled at configured sub-minute resolution plus exact slot endpoints; narrower skyline features may require finer checks"]
        if not weather: warnings.append("Weather unavailable: provisional astronomy-only preliminary plan")
        if darkness.provenance.quality==QualityFlag.EXPERIMENTAL: warnings.append("Darkness estimate is experimental; geographic accuracy unvalidated")
        return SiteScheduleDraft(site_id=site.id,available_windows=available_windows,slots=slots,missed_targets=missed,
            must_see_completed=sum(t.must_see and t.target.id in completed for t in targets),
            priority_coverage=sum(t.priority for t in targets if t.target.id in completed)/total_priority if total_priority else 0,
            schedule_quality=sum(s.quality*s.on_target_minutes for s in slots)/total_duration if total_duration else 0,
            evidence_quality=sum(evidence_values)/len(evidence_values) if evidence_values else 0,
            weather_provenance=[w.provenance for w in weather],weather_snapshots=weather,
            condition_assessments=[self.conditions.assess(w,created_at_utc) for w in weather],
            astronomy_provenance=[p for r in astronomy_results for p in [r.provenance,*r.input_provenance]],
            conditions_policy=conditions_policy,
            darkness=darkness,quality_flags=sorted(all_flags),warnings=warnings)
