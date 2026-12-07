# AstroGaze

AstroGaze helps observers plan a night of stargazing, compare sites and record what happened. This repository holds the React web app, the Flutter mobile app, the FastAPI backend and the planning engines.

Everything runs on your own computer: sign-in, API and database.

```mermaid
flowchart LR
  subgraph computer[Your computer]
    Web[React web<br/>:5174] --> API[FastAPI<br/>:8000]
    Mobile[Flutter app<br/>simulator] --> API
    Web --> Auth[Supabase Auth<br/>:55441]
    Mobile --> Auth
    API --> DB[(PostgreSQL + PostGIS<br/>:55439)]
    API -. optional .-> Engine[Planning engines]
  end
```

The app still calls a few public internet services, such as map tiles, place search and driving routes.

## What you can do

- Draft an observation plan with targets, equipment and a home-by deadline.
- Compare observing sites and get a schedule for the night.
- Follow a trip from departure to the end of the observing session.
- Keep equipment profiles and a private notification inbox.
- Share reviewed sessions with other observers on the same local stack.

## Requirements

| Tool | Version |
| --- | --- |
| Docker with Compose | running before you start |
| Node.js and npm | `20.19+` or `22.12+` |
| Python | `3.11` to `3.14` |
| [uv](https://docs.astral.sh/uv/) | any recent release |
| Flutter | mobile only, with Dart `3.11+` |

## Quick start

Run each step from the repository root, in its own terminal.

### 1. Sign-in service

```sh
cd backend
npx --yes supabase@3.5.0 start -x realtime,storage-api,imgproxy,postgrest,postgres-meta,studio,edge-runtime,logflare,vector,supavisor
npx --yes supabase@3.5.0 status
```

Keep the **publishable** key printed by `status` for step 3.

### 2. Database and API

```sh
cd backend
cp -n .env.example .env
uv sync --locked
docker compose up -d --wait db
uv run alembic upgrade head
uv run python -m app.import_catalog --data-dir ../data/organizer
uv run python -m app.environment.import_data --data-dir ../data/organizer
uv run uvicorn app.main:app --host 127.0.0.1 --port 8000 --no-access-log
```

The values in `.env.example` already match this setup. Check the API at <http://127.0.0.1:8000/api/v1/health>. Interactive documentation is at <http://127.0.0.1:8000/docs>.

### 3. Web app

```sh
cd web
npm ci
cp -n .env.example .env.local
```

In `web/.env.local`, set `VITE_SUPABASE_PUBLISHABLE_KEY` to the key from step 1. Then start the app:

```sh
npm run dev
```

Open <http://127.0.0.1:5174> and create an account. Accounts exist only on your computer and need no email confirmation. Password recovery emails arrive in the local inbox at <http://127.0.0.1:54324>. Each one has a link for the web and a 6-digit code for the mobile app. Wait about 30 seconds after step 1 before requesting one, or the email may arrive without the code.

## Mobile app

With steps 1 and 2 running:

```sh
cd mobile
flutter pub get
cp -n config/local.example.json config/development.local.json
```

Set `SUPABASE_PUBLISHABLE_KEY` in `config/development.local.json`, then run:

```sh
flutter run --dart-define-from-file=config/development.local.json
```

The example addresses work in the iOS Simulator. For an Android emulator, replace `127.0.0.1` with `10.0.2.2`. You can create an account or reset a password in the app, and the same account works on the web. To try the app with sample data and no backend, run `flutter run --dart-define=ASTROGAZE_DEMO=true`. See [the mobile guide](mobile/README.md).

## Optional: planning engine

Standard recommendations work without this step. To also try the decision engine behind `POST /api/v1/plans/{planId}/best-plan`, install it in its own environment:

```sh
cd astrogaze-engines
uv venv --python 3.12 .venv
uv pip install --python .venv -e .
```

Set `ASTROGAZE_ENGINE_INTEGRATION_ENABLED=true` in `backend/.env` and restart the API. The backend finds `astrogaze-engines/.venv` on its own.

The engine assesses conditions with rules, because the trained LightGBM model is unavailable. Model 1 sky darkness is experimental and off by default. Scores are engineering summaries, not probabilities. See [the engine integration guide](backend/docs/ENGINE_INTEGRATION.md).

## Checks

| Area | Folder | Commands |
| --- | --- | --- |
| Web | `web/` | `npm test`, `npm run lint`, `npm run build` |
| Backend | `backend/` | `uv run ruff format --check .`, `uv run ruff check .`, `uv run mypy`, `uv run pytest -q` |
| Mobile | `mobile/` | `flutter analyze`, `flutter test` |
| Engines | `astrogaze-engines/` | see [its README](astrogaze-engines/README.md) |

Backend tests need the database from step 2.

## Stop

Stop the API and the web server with `Ctrl+C`, then from `backend/`:

```sh
docker compose down
npx --yes supabase@3.5.0 stop
```

Your data is kept for the next start. `docker compose down -v` permanently deletes the application database.

## Keep it local

This setup uses development passwords. Docker can expose the Supabase ports (`54324`, `55441`, `55442`) to your whole network, so run it on a network you trust. Keep `.env` files, service-role keys and signing secrets out of Git.

## Repository layout

| Path | Contents |
| --- | --- |
| [web/](web/) | React and Vite web client |
| [mobile/](mobile/) | Flutter app for Android and iOS |
| [backend/](backend/) | FastAPI service and Alembic migrations |
| [astrogaze-engines/](astrogaze-engines/) | Astronomy, site selection and scheduling engines |
| `model1/`, `model2-dew-risk/` | Model research, artifacts and conditions rules |
| [data/organizer/](data/organizer/) | Original catalogues, sites, equipment and weather data |
| [docs/design/product/](docs/design/product/) | Product requirements, workflows and diagrams |

## Documentation

- [Client integration and API flows](CLIENT_INTEGRATION.md)
- [Backend setup, API contract and data imports](backend/README.md)
- [Planning engine integration](backend/docs/ENGINE_INTEGRATION.md)
- [Engine usage and limitations](astrogaze-engines/README.md)
