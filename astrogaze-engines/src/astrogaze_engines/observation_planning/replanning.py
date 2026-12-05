"""Propose a calculation-only revision, preserving actual completed/in-progress records."""
from ..contracts import *
from pydantic import TypeAdapter


def replan(engine,previous,now_utc,build_inputs,completed_slots=(),in_progress=None,interrupt=False):
    now=TypeAdapter(UTCDate).validate_python(now_utc)
    preserved=[s.model_copy(update={"status":"COMPLETED"}) for s in completed_slots]
    if any(s.end_utc>now for s in preserved): raise ValueError("Completed actual slots cannot end in the future")
    if in_progress is not None and not interrupt:
        if not in_progress.start_utc<=now<in_progress.end_utc:
            raise ValueError("In-progress exposure must contain the actual current time")
        preserved.append(in_progress.model_copy(update={"status":"IN_PROGRESS"}))
    if len({s.target_id for s in preserved})!=len(preserved): raise ValueError("Duplicate completed/in-progress target")
    protected_end=max([now,*[s.end_utc for s in preserved]])
    done={s.target_id for s in preserved}
    inputs={**build_inputs,"targets":[t for t in build_inputs['targets'] if t.target.id not in done],"actual_start_utc":protected_end}
    proposed=engine.build(**inputs)
    slots=sorted([*preserved,*proposed.slots],key=lambda s:s.start_utc)
    expected={s.target_id for s in slots}
    targets=build_inputs['targets']
    duration=sum(s.on_target_minutes for s in slots)
    proposed=SiteScheduleDraft.model_validate({**proposed.model_dump(),"slots":slots,
        "must_see_completed":sum(t.must_see and t.target.id in expected for t in targets),
        "priority_coverage":sum(t.priority for t in targets if t.target.id in expected)/sum(t.priority for t in targets) if targets else 0,
        "schedule_quality":sum(s.quality*s.on_target_minutes for s in slots)/duration if duration else 0})
    before={s.target_id:(s.start_utc,s.end_utc) for s in previous.slots}
    after={s.target_id:(s.start_utc,s.end_utc) for s in proposed.slots}
    changes=[f"{target}: {before.get(target)} -> {after.get(target)}" for target in sorted(set(before)|set(after)) if before.get(target)!=after.get(target)]
    warnings=["Proposed revision only; completed slots retain actual times"]
    if in_progress and not interrupt: warnings.append("Exposure in progress protected without revalidation; new hazards require explicit interruption")
    if previous.site_id!=proposed.site_id: warnings.append("Position changed: historical slot site IDs are retained; caller must supply arrival/setup for the new position")
    return PlanRevision(previous_site_id=previous.site_id,proposed=proposed,preserved_slots=preserved,differences=changes,warnings=warnings)
