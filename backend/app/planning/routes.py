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
def create(planId: UUID, request: Compare, owner: Owner, db: DB) -> BestPlanResponse:
    """Compute the engine BestObservationPlan for an existing saved plan.

    Disabled by default. The existing recommendations endpoint is unchanged.
    """
    return best_plan(db, owner, planId, request)
