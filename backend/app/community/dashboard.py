from uuid import UUID

from fastapi import APIRouter
from sqlalchemy import text
from sqlalchemy.orm import Session

from app.core.auth import Owner
from app.db import DB
from app.plans.routes import mine
from app.plans.schemas import PlanSummary
from app.trips.schemas import Trip

from .activities import page
from .schemas import Dashboard

router = APIRouter()


def latest(
    db: Session, owner: UUID, *, finished: bool, session_only: bool = False
) -> Trip | None:
    condition = "t.finished_at IS NOT NULL" if finished else "t.finished_at IS NULL"
    if session_only:
        condition += " AND t.session_id IS NOT NULL"
    order = "t.finished_at" if finished else "t.created_at"
    raw = db.scalar(
        text(f"""SELECT t.progress FROM trips t JOIN plans p ON p.id=t.plan_id
        WHERE p.owner_id=:owner AND {condition} ORDER BY {order} DESC,t.id DESC LIMIT 1"""),
        {"owner": owner},
    )
    return Trip.model_validate(raw) if raw else None


@router.get("/me/dashboard")
def dashboard(owner: Owner, db: DB) -> Dashboard:
    db.execute(text("SET TRANSACTION ISOLATION LEVEL REPEATABLE READ, READ ONLY"))
    active = latest(db, owner, finished=False)
    active_plan = None
    if active:
        row = (
            db.execute(
                text(
                    'SELECT id,created_at AS "createdAt",input_version AS "inputVersion" FROM plans WHERE id=:id AND owner_id=:owner'
                ),
                {"id": active.planId, "owner": owner},
            )
            .mappings()
            .one()
        )
        active_plan = PlanSummary.model_validate(row)
    return Dashboard(
        activeTrip=active,
        activePlan=active_plan,
        savedPlans=mine(owner, db, 10, 0),
        latestTrip=latest(db, owner, finished=True),
        latestSession=latest(db, owner, finished=True, session_only=True),
        followedActivity=page(db, owner, 10, None),
    )


@router.get("/me/observing-record")
def observing_record(owner: Owner, db: DB) -> dict:
    """Card details from the observer's accepted schedules, including closed trips."""
    plans = (
        db.execute(
            text("""SELECT p.id, p.created_at AS "createdAt", p.input_version AS "inputVersion",
        NOT (EXISTS (SELECT 1 FROM trips t WHERE t.plan_id=p.id) OR
             EXISTS (SELECT 1 FROM comparisons c WHERE c.plan_id=p.id)) AS "canDeleteDraft",
        p.inputs->>'editorState' AS "editorState", p.inputs->>'earliestDepartureAt' AS night,
        g.configuration->>'instrumentType' AS instrument, s.name AS site,
        (SELECT c.id FROM comparisons c WHERE c.plan_id=p.id AND c.input_version=p.input_version
         ORDER BY c.created_at DESC,c.id DESC LIMIT 1) AS "comparisonId",
        (SELECT count(*) FROM plan_targets pt WHERE pt.plan_id=p.id) AS targets
        FROM plans p LEFT JOIN gear_snapshots g ON g.id=p.current_gear_id
        LEFT JOIN sites s ON s.id=p.fixed_site_id WHERE p.owner_id=:owner
        ORDER BY p.created_at DESC,p.id"""),
            {"owner": owner},
        )
        .mappings()
        .all()
    )
    trips = (
        db.execute(
            text("""SELECT t.progress AS trip,t.accepted->'site'->>'name' AS site,
        jsonb_array_length(c.result->'plan'->'targets') AS targets
        FROM trips t JOIN plans p ON t.plan_id=p.id JOIN comparisons c ON c.id=t.comparison_id
        WHERE p.owner_id=:owner ORDER BY COALESCE(t.finished_at,t.created_at) DESC,t.id"""),
            {"owner": owner},
        )
        .mappings()
        .all()
    )
    following = db.scalar(
        text("SELECT count(*) FROM follows WHERE follower_id=:owner"), {"owner": owner}
    )
    return {
        "plans": [dict(row) for row in plans],
        "trips": [dict(row) for row in trips],
        "followingCount": following,
    }
