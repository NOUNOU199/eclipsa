from datetime import date
from uuid import UUID

from fastapi import APIRouter

from ..core.auth import Owner
from ..db import DB
from ..scheduling.schemas import Compare
from .contracts import BestPlanResponse
from .service import best_plan

router = APIRouter()

DISABLED = {
    "description": "Engine integration feature flag is disabled",
    "content": {
        "application/json": {
            "example": {
                "detail": {
                    "code": "ENGINE_INTEGRATION_DISABLED",
                    "message": "Set ASTROGAZE_ENGINE_INTEGRATION_ENABLED=true",
                }
            }
        }
    },
}


@router.post(
    "/plans/{planId}/best-plan",
    responses={
        409: {"description": "The plan changed during the engine run"},
        413: {"description": "Translated request exceeds the engine size limit"},
        422: {"description": "Plan inputs cannot be translated faithfully"},
        502: {"description": "Engine process or response failed"},
        503: DISABLED,
        504: {"description": "Engine execution timed out"},
    },
)
def create(
    planId: UUID,
    request: Compare,
    owner: Owner,
    db: DB,
    save: bool = False,
    nightDate: date | None = None,
) -> BestPlanResponse:
    """Compute the engine BestObservationPlan for an existing saved plan.

    Disabled by default. The existing recommendations endpoint is unchanged.
    """
    return best_plan(
        db,
        owner,
        planId,
        request,
        save=save,
        night_date=nightDate.isoformat() if nightDate else None,
    )


@router.get("/plans/{planId}/best-plan")
def latest(
    planId: UUID,
    owner: Owner,
    db: DB,
    nightDate: date | None = None,
    comparisonId: UUID | None = None,
) -> BestPlanResponse | None:
    from sqlalchemy import text

    data = db.scalar(
        text("""SELECT c.result->'engineResult' FROM comparisons c
        JOIN plans p ON p.id=c.plan_id WHERE p.owner_id=:owner AND p.id=:id
        AND (CAST(:cid AS uuid) IS NOT NULL OR c.input_version=p.input_version) AND c.result->>'engineResult' IS NOT NULL
        AND (CAST(:cid AS uuid) IS NULL OR c.id=CAST(:cid AS uuid))
        AND (CAST(:night AS date) IS NULL OR
          ((c.result->'plan'->>'earliestDepartureAt')::timestamptz AT TIME ZONE COALESCE(c.result->'plan'->>'timeZone', 'UTC'))::date=CAST(:night AS date))
        ORDER BY c.created_at DESC,c.id DESC LIMIT 1"""),
        {"id": planId, "owner": owner, "cid": comparisonId, "night": nightDate},
    )
    return BestPlanResponse.model_validate(data) if data else None
