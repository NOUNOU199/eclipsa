import json
from uuid import UUID, uuid4

from fastapi import HTTPException
from pydantic import ValidationError
from sqlalchemy import RowMapping, text
from sqlalchemy.orm import Session

from ..profiles import owned_profile
from ..sites import SiteData, visible_site
from .schemas import (
    Fixed,
    FromPreset,
    FromProfile,
    Nearby,
    NewTarget,
    Observation,
    OneOff,
    Pin,
    PlanCreate,
    PlanInputs,
    PlanPatch,
    SavedPlan,
    TargetChanges,
)


def plan_row(
    db: Session, owner: UUID, plan_id: UUID, *, editing: bool = False
) -> RowMapping:
    lock = "FOR UPDATE" if editing else "FOR SHARE"
    row = (
        db.execute(
            text(f"SELECT * FROM plans WHERE id=:id AND owner_id=:owner {lock}"),
            {"id": plan_id, "owner": owner},
        )
        .mappings()
        .one_or_none()
    )
    if row is None:
        raise HTTPException(404, "Plan not found")
    return row


def saved_plan(db: Session, row: RowMapping) -> SavedPlan:
    params = {"id": row["id"]}
    targets = db.execute(
        text(
            "SELECT id,target_id,request FROM plan_targets WHERE plan_id=:id ORDER BY id"
        ),
        params,
    ).mappings()
    requested = [
        dict(id=t["id"], targetId=t["target_id"], **t["request"]) for t in targets
    ]
    gear = (
        db.execute(
            text(
                'SELECT id,captured_at AS "capturedAt",profile_id AS "profileId",preset_id AS "presetId",configuration FROM gear_snapshots WHERE plan_id=:id ORDER BY captured_at,id'
            ),
            params,
        )
        .mappings()
        .all()
    )
    return SavedPlan.model_validate(
        {
            **row["inputs"],
            "id": row["id"],
            "createdAt": row["created_at"],
            "inputVersion": row["input_version"],
            "targets": requested,
            "gearSnapshots": gear,
            "currentGearId": row["current_gear_id"],
        }
    )


def select_site(
    db: Session, owner: UUID, selection: Fixed | Nearby | Pin | None
) -> Fixed | Nearby | None:
    if isinstance(selection, Fixed):
        visible_site(db, selection.siteId, owner)
    if not isinstance(selection, Pin):
        return selection
    site_id = uuid4()
    db.execute(
        text(
            "INSERT INTO sites(id,owner_id,name,lat,lon,data) VALUES (:id,:owner,:name,:lat,:lon,CAST(:data AS jsonb))"
        ),
        {
            "id": site_id,
            "owner": owner,
            "name": selection.name,
            "lat": selection.lat,
            "lon": selection.lon,
            "data": SiteData(accessPoints=selection.accessPoints).model_dump_json(),
        },
    )
    return Fixed(mode="fixed", siteId=site_id)


def capture_gear(
    db: Session,
    owner: UUID,
    plan_id: UUID,
    gear: FromProfile | FromPreset | OneOff | None,
) -> UUID | None:
    if gear is None:
        return None
    preset_id = None
    profile_id = None
    if isinstance(gear, FromProfile):
        profile = owned_profile(db, owner, gear.profileId)
        config = profile.configuration.model_dump()
        profile_id = profile.id
        preset_id = profile.presetId
    elif isinstance(gear, FromPreset):
        preset_id = gear.presetId
        config = db.scalar(
            text("SELECT data FROM presets WHERE id=:id"), {"id": preset_id}
        )
        if config is None:
            raise HTTPException(404, "Equipment preset not found")
    else:
        config = gear.configuration.model_dump()
    gear_id = uuid4()
    db.execute(
        text(
            "INSERT INTO gear_snapshots(id,plan_id,preset_id,profile_id,configuration) VALUES (:id,:plan,:preset,:profile,CAST(:gear AS jsonb))"
        ),
        {
            "id": gear_id,
            "plan": plan_id,
            "preset": preset_id,
            "profile": profile_id,
            "gear": json.dumps(config),
        },
    )
    return gear_id


def add_targets(db: Session, plan_id: UUID, targets: list[NewTarget]) -> None:
    if not targets:
        return
    ids = {item.targetId for item in targets}
    available = db.scalars(
        text("SELECT id FROM targets WHERE id=ANY(:ids)"), {"ids": list(ids)}
    ).all()
    if ids != set(available):
        raise HTTPException(404, "Catalogue target not found")
    db.execute(
        text(
            "INSERT INTO plan_targets(id,plan_id,target_id,request) VALUES (:id,:plan,:target,CAST(:request AS jsonb))"
        ),
        [
            {
                "id": uuid4(),
                "plan": plan_id,
                "target": t.targetId,
                "request": t.model_dump_json(exclude={"targetId"}),
            }
            for t in targets
        ],
    )


def edit_targets(db: Session, plan_id: UUID, changes: TargetChanges) -> None:
    add_targets(db, plan_id, changes.add)
    if changes.remove:
        removed = db.scalars(
            text(
                "DELETE FROM plan_targets WHERE plan_id=:plan AND id=ANY(:ids) RETURNING id"
            ),
            {"plan": plan_id, "ids": changes.remove},
        ).all()
        if len(removed) != len(changes.remove):
            raise HTTPException(404, "Requested observation not found")
    for edit in changes.edit:
        params = {"plan": plan_id, "id": edit.id}
        before = db.scalar(
            text("SELECT request FROM plan_targets WHERE plan_id=:plan AND id=:id"),
            params,
        )
        if before is None:
            raise HTTPException(404, "Requested observation not found")
        merged = Observation.model_validate(
            {**before, **edit.model_dump(exclude_unset=True, exclude={"id"})}
        )
        db.execute(
            text(
                "UPDATE plan_targets SET request=CAST(:request AS jsonb) WHERE plan_id=:plan AND id=:id"
            ),
            {**params, "request": merged.model_dump_json()},
        )


def lock_draft_id(db: Session, plan_id: UUID) -> None:
    db.execute(
        text("SELECT pg_advisory_xact_lock(hashtextextended(CAST(:id AS text), 0))"),
        {"id": plan_id},
    )


def delete_draft(
    db: Session, owner: UUID, plan_id: UUID, expected_version: int
) -> None:
    with db.begin():
        lock_draft_id(db, plan_id)
        row = plan_row(db, owner, plan_id, editing=True)
        if row["input_version"] != expected_version:
            raise HTTPException(
                409, "Draft changed. Refresh and review it before deleting."
            )
        params = {"id": plan_id}
        protected = db.scalar(
            text(
                "SELECT EXISTS (SELECT 1 FROM trips WHERE plan_id=:id) OR "
                "EXISTS (SELECT 1 FROM comparisons WHERE plan_id=:id)"
            ),
            params,
        )
        editor = row["inputs"].get("editorState")
        if editor:
            try:
                state = json.loads(editor)
            except ValueError:
                state = None
            protected = protected or (
                isinstance(state, dict) and state.get("status") == "frozen"
            )
        if protected:
            raise HTTPException(
                409, "Only drafts without comparisons or trips can be deleted."
            )
        db.execute(text("INSERT INTO deleted_draft_ids (id) VALUES (:id)"), params)
        db.execute(text("DELETE FROM plans WHERE id=:id"), params)


def create(db: Session, owner: UUID, body: PlanCreate) -> SavedPlan:
    with db.begin():
        plan_id = body.clientId or uuid4()
        lock_draft_id(db, plan_id)
        if db.scalar(
            text("SELECT EXISTS (SELECT 1 FROM deleted_draft_ids WHERE id=:id)"),
            {"id": plan_id},
        ):
            raise HTTPException(409, "Plan ID already in use")
        selection = select_site(db, owner, body.siteSelection)
        inputs = body.model_dump(mode="json", include=set(PlanInputs.model_fields))
        inputs["siteSelection"] = (
            selection.model_dump(mode="json") if selection else None
        )
        created = db.scalar(
            text(
                "INSERT INTO plans(id,owner_id,inputs,fixed_site_id) VALUES (:id,:owner,CAST(:inputs AS jsonb),:site) ON CONFLICT(id) DO NOTHING RETURNING id"
            ),
            {
                "id": plan_id,
                "owner": owner,
                "inputs": json.dumps(inputs),
                "site": selection.siteId if isinstance(selection, Fixed) else None,
            },
        )
        if created is None:
            raise HTTPException(409, "Plan ID already in use")
        add_targets(db, plan_id, body.targets)
        if body.gear:
            gear_id = capture_gear(db, owner, plan_id, body.gear)
            db.execute(
                text("UPDATE plans SET current_gear_id=:gear WHERE id=:id"),
                {"id": plan_id, "gear": gear_id},
            )
        return saved_plan(db, plan_row(db, owner, plan_id))


def patch(db: Session, owner: UUID, plan_id: UUID, body: PlanPatch) -> SavedPlan:
    with db.begin():
        row = plan_row(db, owner, plan_id, editing=True)
        if row["input_version"] != body.expectedVersion:
            raise HTTPException(
                409, "Plan version changed. Retrieve the plan before retrying."
            )
        if body.model_fields_set == {"expectedVersion"}:
            return saved_plan(db, row)
        inputs = dict(row["inputs"])
        selection = inputs.pop("siteSelection")
        site_id = row["fixed_site_id"]
        if "siteSelection" in body.model_fields_set:
            site = select_site(db, owner, body.siteSelection)
            selection = site.model_dump(mode="json") if site else None
            site_id = site.siteId if isinstance(site, Fixed) else None
        supplied = body.model_dump(
            exclude_unset=True, include=set(PlanInputs.model_fields)
        )
        try:
            new_inputs = PlanInputs.model_validate({**inputs, **supplied}).model_dump(
                mode="json"
            )
            edit_targets(db, plan_id, body.targets)
        except ValidationError as error:
            raise HTTPException(
                422, error.errors(include_context=False)[0]["msg"]
            ) from None
        new_inputs["siteSelection"] = selection
        gear_id = (
            capture_gear(db, owner, plan_id, body.gear)
            if "gear" in body.model_fields_set
            else row["current_gear_id"]
        )
        db.execute(
            text("""UPDATE plans SET inputs=CAST(:inputs AS jsonb),fixed_site_id=:site,
            current_gear_id=:gear,input_version=input_version+1 WHERE id=:id"""),
            {
                "id": plan_id,
                "inputs": json.dumps(new_inputs),
                "site": site_id,
                "gear": gear_id,
            },
        )
        return saved_plan(db, plan_row(db, owner, plan_id))
