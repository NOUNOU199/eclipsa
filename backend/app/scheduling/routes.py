from datetime import date
from uuid import UUID

from fastapi import APIRouter, HTTPException
from sqlalchemy import text

from app.core.auth import Owner
from app.db import DB

from .schemas import Compare, Comparison
from .service import compare

router = APIRouter(prefix="/plans/{planId}/recommendations")


@router.post(
    "",
    status_code=201,
    responses={409: {"description": "The expected plan version is stale"}},
)
def create(
    planId: UUID, request: Compare, owner: Owner, db: DB, nightDate: date | None = None
) -> Comparison:
    return compare(db, owner, planId, request, nightDate)


@router.get("/{runId}")
def retrieve(planId: UUID, runId: UUID, owner: Owner, db: DB) -> Comparison:
    data = db.scalar(
        text("""SELECT c.result FROM comparisons c JOIN plans p ON p.id=c.plan_id
                        WHERE c.id=:run AND p.id=:plan AND p.owner_id=:owner"""),
        {"run": runId, "plan": planId, "owner": owner},
    )
    if data is None:
        raise HTTPException(404, "Comparison not found")
    return Comparison.model_validate(data)
