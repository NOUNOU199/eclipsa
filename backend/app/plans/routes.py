from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Body, Query, Response
from sqlalchemy import text

from ..core.auth import Owner
from ..core.contracts import Limit, Offset
from ..db import DB
from . import service
from .schemas import PlanCreate, PlanPatch, PlanSummary, SavedPlan

router = APIRouter()
CREATE = {
    "minimal": {"summary": "Empty draft", "value": {}},
    "overnight": {
        "summary": "Algiers overnight visual observation",
        "value": {
            "origin": {"lat": 36.75, "lon": 3.06},
            "siteSelection": {
                "mode": "privatePin",
                "name": "Ridge",
                "lat": 36.42,
                "lon": 2.87,
            },
            "timeZone": "Africa/Algiers",
            "earliestDepartureAt": "2026-12-04T19:00:00+01:00",
            "latestFinishAt": "2026-12-05T01:00:00+01:00",
            "latestReturnAt": "2026-12-05T03:00:00+01:00",
            "maxTravelMinutes": 60,
            "accessNeeds": "Paved approach",
            "gear": {"configuration": {"instrumentType": "nakedEye"}},
            "targets": [
                {
                    "targetId": "f55d0796-e8bc-5fdc-ace8-72f02e27ef29",
                    "technique": "visual",
                    "requiredMinutes": 20,
                    "priority": 4,
                    "mustSee": True,
                }
            ],
        },
    },
}
PATCH = {
    "change": {
        "summary": "Clear home-by deadline and add an observation",
        "value": {
            "expectedVersion": 1,
            "latestReturnAt": None,
            "targets": {
                "add": [
                    {
                        "targetId": "f55d0796-e8bc-5fdc-ace8-72f02e27ef29",
                        "requiredMinutes": 15,
                    }
                ]
            },
        },
    }
}
CONFLICT = "Plan version changed. Retrieve the plan before retrying."


@router.post("/plans", status_code=201)
def create(
    body: Annotated[PlanCreate, Body(openapi_examples=CREATE)], owner: Owner, db: DB
) -> SavedPlan:
    return service.create(db, owner, body)


@router.get("/plans/{planId}")
def retrieve(planId: UUID, owner: Owner, db: DB) -> SavedPlan:
    return service.saved_plan(db, service.plan_row(db, owner, planId))


@router.patch(
    "/plans/{planId}",
    responses={
        409: {
            "description": "Stale expectedVersion",
            "content": {"application/json": {"example": {"detail": CONFLICT}}},
        }
    },
)
def update(
    planId: UUID,
    body: Annotated[PlanPatch, Body(openapi_examples=PATCH)],
    owner: Owner,
    db: DB,
) -> SavedPlan:
    return service.patch(db, owner, planId, body)


@router.delete("/plans/{planId}", status_code=204)
def remove_draft(
    planId: UUID, owner: Owner, db: DB, expectedVersion: Annotated[int, Query(ge=1)]
) -> Response:
    service.delete_draft(db, owner, planId, expectedVersion)
    return Response(status_code=204)


@router.get("/me/plans")
def mine(
    owner: Owner, db: DB, limit: Limit = 50, offset: Offset = 0
) -> list[PlanSummary]:
    rows = db.execute(
        text(
            'SELECT id,created_at AS "createdAt", input_version AS "inputVersion" FROM plans WHERE owner_id=:owner ORDER BY created_at DESC,id LIMIT :limit OFFSET :offset'
        ),
        {"owner": owner, "limit": limit, "offset": offset},
    ).mappings()
    return [PlanSummary.model_validate(row) for row in rows]
