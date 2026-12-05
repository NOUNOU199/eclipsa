# AstroGaze · Web and Mobile

AstroGaze is one observing platform with **web and mobile apps**. Both clients use the same Supabase identity and the same FastAPI backend, which stores their shared plans, comparisons, trips, sessions, profiles and community data in PostgreSQL/PostGIS. Sign in with the same account on either client and changes saved through the backend are available to the other client.

```mermaid
flowchart LR
  Web[AstroGaze Web] -->|sign in| Auth[Shared Supabase Auth]
  Mobile[AstroGaze Mobile] -->|same account| Auth
  Web -->|bearer token · /api/v1| API[Shared FastAPI backend]
  Mobile -->|bearer token · /api/v1| API
  API --> DB[(Shared PostgreSQL + PostGIS)]
```

Clients never connect directly to the application database. FastAPI owns application data and access checks; the web and mobile apps use the same API base URL and Supabase project. This repository contains the React web client, shared FastAPI service, PostGIS database setup and optional observation-planning engines. The mobile client is maintained separately; its shared API contract and setup are documented in [CLIENT_INTEGRATION.md](CLIENT_INTEGRATION.md).

**Mobile app source:** [AstroGaze Mobile on the `feature/astrogaze-mobile-v` branch](https://github.com/NOUNOU199/eclipsa/tree/feature/astrogaze-mobile-v).

## Project layout

| Path | Purpose |
| --- | --- |
| `web/` | React, TypeScript and Vite web application |
| `backend/` | FastAPI API, migrations, tests and local PostGIS Compose service |
| `astrogaze-engines/` | Independent astronomy, geography, scheduling and site-selection engines |
| `model1/`, `model2-dew-risk/` | Existing model projects used by optional integrations |
| `CLIENT_INTEGRATION.md` | Shared API contract and web/mobile client behavior |
| `backend/docs/ENGINE_INTEGRATION.md` | Best-plan endpoint, mappings and model limitations |

### How web and mobile stay in sync

Both apps sign in to the same Supabase Auth project and send their session access token to the same FastAPI `/api/v1` service. FastAPI validates the token, enforces observer ownership, and reads or writes the shared PostgreSQL/PostGIS database. A plan created on web is therefore the same server-side plan the mobile app can reopen; edits and trip progress saved by either app become available to the other through that API. Each device keeps its own sign-in session. Offline mobile actions synchronize when the client reconnects, following the event replay rules in [CLIENT_INTEGRATION.md](CLIENT_INTEGRATION.md#implement-the-trip-flight-deck-and-history).

Use the same Supabase project and FastAPI base URL in both clients to keep their data synchronized. The mobile team's setup and shared API behavior are in [CLIENT_INTEGRATION.md](CLIENT_INTEGRATION.md); this README's local client commands start the web app.

## Requirements

- Git
- Node.js `20.19+` or `22.12+` (and npm)
- Python `3.11`–`3.14` for the backend
- Docker with Compose
- `uv` for the backend Python environment

The optional engine environment also requires Python `3.11+`. Use a separate virtual environment for it.

## Run locally

The steps below use local Supabase Auth, a local PostgreSQL/PostGIS database, FastAPI on port `8000`, and Vite on port `5174`. This starts the web client. A mobile client can connect to the same backend and Auth project using the mobile setup in [CLIENT_INTEGRATION.md](CLIENT_INTEGRATION.md); it will share the same plans and trip data. Open separate terminals from the repository root.

### 1. Start local Supabase Auth

In Terminal 1:

```sh
cd backend
npx --yes supabase@3.5.0 start -x realtime,storage-api,imgproxy,mailpit,postgrest,postgres-meta,studio,edge-runtime,logflare,vector,supavisor
npx --yes supabase@3.5.0 status
```

Before the first start, set `auth.site_url` in `backend/supabase/config.jsonc` to `http://127.0.0.1:5174` and include `http://127.0.0.1:5174/auth/callback` and `http://localhost:5174/auth/callback` in its allowed redirect URLs. Copy the local **publishable** key shown by `status` for the web configuration below. Local Supabase accounts and local application data are separate from the hosted staging project.

### 2. Configure and start the backend

In Terminal 2, from the repository root:

```sh
cd backend
cp -n .env.example .env
uv sync --locked
docker compose up -d --wait db
```

Edit `backend/.env` for the local web origin and Auth issuer. Keep this file private and never commit it:

```dotenv
CORS_ORIGINS=["http://127.0.0.1:5174","http://localhost:5174"]
SUPABASE_ISSUER=http://127.0.0.1:55441/auth/v1
SUPABASE_ALGORITHM=ES256
```

Apply the schema and import the organizer catalogues and environmental records:

```sh
uv run alembic upgrade head
uv run python -m app.import_catalog --data-dir ..
uv run python -m app.environment.import_data --data-dir ..
```

Start FastAPI:

```sh
uv run uvicorn app.main:app --host 127.0.0.1 --port 8000 --no-access-log
```

Check that the API and database are ready at [http://127.0.0.1:8000/api/v1/health](http://127.0.0.1:8000/api/v1/health). Interactive API docs are at [http://127.0.0.1:8000/docs](http://127.0.0.1:8000/docs).

### 3. Configure and start the web app

In a third terminal, from the repository root:

```sh
cd web
npm ci
cp -n .env.example .env.local
```

Set these values in `web/.env.local`, using the local publishable key copied from Supabase `status`:

```dotenv
VITE_ASTROGAZE_API_BASE_URL=http://127.0.0.1:8000/api/v1
VITE_SUPABASE_URL=http://127.0.0.1:55441
VITE_SUPABASE_PUBLISHABLE_KEY=your-local-publishable-key
VITE_ASTROGAZE_GOOGLE_AUTH=false
```

Start Vite:

```sh
npm run dev -- --host 127.0.0.1 --port 5174
```

Open [http://127.0.0.1:5174](http://127.0.0.1:5174), create a local account, and sign in. For local email confirmation and password recovery, use the redirect URLs from the local Supabase configuration. Never put a Supabase service-role key, database password, or JWT signing secret in the web environment.

### Use hosted Supabase Auth instead

To use the team's hosted Supabase project for sign-in while keeping the application database local, set `SUPABASE_ISSUER` in `backend/.env` to the project's Auth issuer and set `VITE_SUPABASE_URL` and `VITE_SUPABASE_PUBLISHABLE_KEY` in `web/.env.local` to that same project. Point both web and mobile clients at the same FastAPI base URL and Supabase project to share account data. Use only the project's publishable client key; signing secrets and service-role keys stay server-side. See [CLIENT_INTEGRATION.md](CLIENT_INTEGRATION.md#connect-to-shared-staging) for shared staging settings and callback requirements.

## Optional best-plan engine

The regular recommendations endpoint works independently. The decision-engine endpoint, `POST /api/v1/plans/{planId}/best-plan`, is disabled by default. To enable it for local evaluation, create an isolated engine environment from the repository root:

**macOS/Linux**

```sh
cd astrogaze-engines
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -e .
```

**Windows PowerShell**

```powershell
Set-Location astrogaze-engines
py -3.13 -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install -e .
```

Add these settings to `backend/.env` (use the absolute path to this repository on your machine):

```dotenv
ASTROGAZE_ENGINE_INTEGRATION_ENABLED=true
ASTROGAZE_ENGINE_ROOT=/absolute/path/to/eclipsa/astrogaze-engines
ASTROGAZE_ENGINE_PYTHON=/absolute/path/to/eclipsa/astrogaze-engines/.venv/bin/python
ASTROGAZE_ENGINE_TIMEOUT_SECONDS=60
ASTROGAZE_MODEL1_ALLOW_EXPERIMENTAL=false
```

On Windows, point `ASTROGAZE_ENGINE_PYTHON` to `.venv\Scripts\python.exe`. Restart FastAPI after changing the settings. Install validation extras with `python -m pip install -e '.[validation]'` if you also want to run the engine test suite.

**Model status:** the engine's conditions assessment currently uses rules (`RULE_BASED`); the trained LightGBM model is unavailable. Model 1 darkness is experimental and remains disabled unless explicitly enabled and configured with its compatible runtime and artifact. Scores are engineering summaries, not probabilities. See [the engine integration guide](backend/docs/ENGINE_INTEGRATION.md) for supported inputs, limitations and error responses, and [the engine project guide](astrogaze-engines/README.md) for providers and validation.

## Checks

Run the web checks from `web/`:

```sh
npm test
npm run lint
npm run build
```

Run the backend checks from `backend/` with the local Compose database running:

```sh
uv run ruff format --check .
uv run ruff check .
uv run mypy
uv run pytest -q
```

For the engine suite, follow the platform-specific setup in [astrogaze-engines/README.md](astrogaze-engines/README.md), then run `python -m pytest -q` from `astrogaze-engines/`.

## Stop local services

From `backend/`:

```sh
docker compose down
npx --yes supabase@3.5.0 stop
```

Add `-v` to `docker compose down` only if you intend to permanently remove the local PostGIS data volume.

## Further documentation

- [Client integration and API flows](CLIENT_INTEGRATION.md)
- [Backend setup, API contract and data imports](backend/README.md)
- [Best-plan model and engine integration](backend/docs/ENGINE_INTEGRATION.md)
- [Decision-engine usage and limitations](astrogaze-engines/README.md)
- [Staging deployment runbook](backend/deploy/STAGING.md)
