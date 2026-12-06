# AstroGaze

AstroGaze helps observers plan a night of stargazing, compare sites and later record what happened. Website and Flutter teams own their respective interfaces. The React client lives in `web/` and the Flutter client lives in `mobile/`. The backend team owns [backend/](backend/README.md), the database schema, migrations, and the shared FastAPI contract under /api/v1. Both clients use the same Supabase identity. Coordinate contract changes with both teams and engine/model work with its owner.

## Required reading for Flutter and web

Before implementing client features or integrating either app with the backend, read the [Flutter and web integration guide](CLIENT_INTEGRATION.md). Update the guide alongside any client-facing contract change.

Use shared staging for cross-client integration. Web and Flutter use the same HTTPS FastAPI base URL and hosted Supabase Auth project. FastAPI is the only application service that connects to staging PostgreSQL/PostGIS. Publish changes to client settings and coordinate browser origins and Auth redirects with both client teams. Follow the [staging deployment runbook](backend/deploy/STAGING.md) for VPS changes. Share only the public API base URL, Supabase project URL and publishable key in client configuration. Keep server environment files and credentials off GitHub and out of client builds.

## Design references and organizer data

- The [design references](docs/design/product/) folder contains the product requirements in `AstroGaze_fr (1).pdf`, observer flow in `AstroGaze_Workflow (1).pdf`, community and privacy rules in `AstroGaze_System_Design_Community.md`.
- `AstroGaze_Final_Domain_Classes` and `AstroGaze_Final_Backend_Services` each have a .puml source and a PDF guide. MobileAPI in the diagram serves both clients.
- Organizer inputs in `data/organizer/` are `bright_stars_catalog_15000.csv`, `deep_sky_objects_5000.csv`, `dark_sky_sites_5000.json`, `hourly_weather_lunar_ephemeris_6000.csv`, and `equipment_and_bortle_quiz.json`. Keep supplied files intact and retain source IDs, units and missing values.

## Rules for changes

- Keep feature logic in backend/app and database changes in reviewed Alembic revisions. Derive ownership from verified token subjects, including direct ID lookups. Keep private pins and drafts owner-only.
- Drafts can be incomplete. Each plan owns stable requested-target IDs and immutable gear snapshots. A schedule references the snapshot it used. Check inputVersion atomically on edits. Validate complete inputs before comparison.
- Distinguish origin, observing position and access points. Preserve unknown horizon coverage, baseline darkness, dated weather and private field reports separately. Store UTC instants and the observing zone. Account for packing, walking and travel in home-by deadlines.
- Keep plan, trip, session and opt-in reviewed publication lifecycles separate. Ready to observe starts a session. Freeze inputs for comparisons and require confirmation for proposed schedule or assistant changes.
- Work on a scoped feature branch. Keep client work and secrets out of backend changes. See the [backend guide](backend/README.md) for setup, checks and API examples.

## Backend checks

From `backend/`, run `uv sync --locked`, then `docker compose up -d --wait db`. Check formatting with `uv run ruff format --check .`, lint with `uv run ruff check .`, type-check with `uv run mypy`, and run the PostgreSQL/PostGIS suite with `uv run pytest -q`. The [backend README](backend/README.md) lists environment settings, migrations, import and server commands.

Milestone 2 environmental evidence lives in `backend/app/environment/` and personal gear in `backend/app/profiles.py`. From `backend/`, apply `uv run alembic upgrade head` and run `uv run python -m app.environment.import_data --data-dir ../data/organizer` after importing the catalogue. Keep a plan's gear frozen when its source profile changes. Return organizer records, forecasts, computed sky geometry, baseline darkness and private field reports with their respective provenance.

Milestone 3 lives in `backend/app/scheduling/`. Preserve comparison snapshots across draft edits. Calculate each site's full schedule before ranking. Verify concurrency, owner scoping, weather-hour boundaries, meridian flips, directional obstruction, and home-by timing with the backend suite. From `backend/`, `./examples/compare.sh` exercises the organizer-data route against a running API using an observer access token.

Milestone 4 lives in `backend/app/trips/` with migration `0004_trips`. Lock the owner-scoped trip when recording events or deciding revisions. Compare the original client event payload before applying an offline retry. Keep the accepted schedule active while a proposal is pending and protect running exposures. From `backend/`, run `uv run pytest -q tests/test_trips.py` for the two-client lifecycle, privacy, field evidence and concurrency cases.

Milestone 5 lives in `backend/app/community/` and migration `0005_community`. Use the shared visible_activities view for community reads and the owner-scoped session lookup for sharing. Serialize publication, revocation and discovery changes on the observer profile. Build public cards from completed targets and reviewed fields. From `backend/`, run `uv run pytest -q tests/test_community.py` for the two-account sharing, privacy, pagination and dashboard cases.

The private inbox lives in `backend/app/notifications.py` with migration `0006_notifications`. Create or withdraw notifications within the owner-scoped trip write transaction. Preserve event replay idempotency, and keep unavailable or withdrawn reminders out of the list and unread count. See the [client integration guide](CLIENT_INTEGRATION.md#integrate-the-notification-inbox) for the shared contract.
