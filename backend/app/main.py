from typing import Any

from fastapi import APIRouter, Depends, FastAPI, Request, Response
from fastapi.exceptions import RequestValidationError
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from pydantic import BaseModel
from sqlalchemy import text

from . import catalog, equipment, notifications, profiles, sites
from .community import activities, dashboard, sharing
from .community import profiles as observer_profiles
from .core.settings import settings
from .db import DB
from .environment import darkness
from .environment import routes as environment_routes
from .planning import routes as planning_routes
from .plans import routes
from .scheduling import routes as scheduling_routes
from .trips import routes as trip_routes

app = FastAPI(
    title="AstroGaze shared API", version="1.0.0", openapi_url="/api/v1/openapi.json"
)
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings().cors_origins,
    allow_methods=["GET", "POST", "PATCH", "PUT", "DELETE"],
    allow_headers=["Authorization", "Content-Type"],
)


class Error(BaseModel):
    detail: str


@app.exception_handler(RequestValidationError)
async def invalid_request(
    request: Request, exc: RequestValidationError
) -> JSONResponse:
    issue = exc.errors()[0]
    location = ".".join(str(part) for part in issue["loc"])
    return JSONResponse({"detail": f"{location}: {issue['msg']}"}, status_code=422)


router = APIRouter(
    prefix="/api/v1",
    responses={
        422: {
            "model": Error,
            "description": "Invalid request or inconsistent merged draft",
            "content": {
                "application/json": {
                    "example": {
                        "detail": "body.targets.0.requiredMinutes: Input should be greater than 0"
                    }
                }
            },
        }
    },
)


@router.get("/health")
def health(db: DB) -> dict[str, str]:
    db.execute(text("SELECT postgis_version()"))
    return {"status": "ok"}


private_errors: dict[int | str, dict[str, Any]] = {
    401: {"model": Error, "description": "Missing or invalid observer token"},
    503: {"model": Error, "description": "Signing credentials unavailable"},
}
lookup_error: dict[int | str, dict[str, Any]] = {
    404: {"model": Error, "description": "Resource missing or inaccessible"}
}
router.include_router(
    sites.router, tags=["Sites"], responses={**private_errors, **lookup_error}
)
router.include_router(equipment.router, tags=["Equipment"])
router.include_router(catalog.router, tags=["Catalogue"], responses=lookup_error)
router.include_router(
    routes.router, tags=["Plans"], responses={**private_errors, **lookup_error}
)
router.include_router(
    profiles.router,
    tags=["Equipment profiles"],
    responses={**private_errors, **lookup_error},
)
router.include_router(darkness.router, tags=["Darkness"])
router.include_router(
    environment_routes.router,
    tags=["Site evidence"],
    responses={**private_errors, **lookup_error},
)
router.include_router(
    scheduling_routes.router,
    tags=["Recommendations"],
    responses={**private_errors, **lookup_error},
)
router.include_router(
    planning_routes.router,
    tags=["Best observation plan"],
    responses={**private_errors, **lookup_error},
)
router.include_router(
    trip_routes.router,
    tags=["Trips and observing sessions"],
    responses={**private_errors, **lookup_error},
)


def private_response(response: Response) -> None:
    response.headers["Cache-Control"] = "private, no-store"


for community_router in (
    observer_profiles.router,
    sharing.router,
    activities.router,
    dashboard.router,
):
    router.include_router(
        community_router,
        tags=["Dashboard and community"],
        dependencies=[Depends(private_response)],
        responses={**private_errors, **lookup_error},
    )
router.include_router(
    notifications.router,
    tags=["Notifications"],
    dependencies=[Depends(private_response)],
    responses={**private_errors, **lookup_error},
)
app.include_router(router)
