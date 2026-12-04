FROM ghcr.io/astral-sh/uv:0.11.23 AS uv
FROM python:3.12-slim

RUN apt-get update \
    && apt-get install -y --no-install-recommends libexpat1 \
    && rm -rf /var/lib/apt/lists/*
COPY --from=uv /uv /usr/local/bin/uv
WORKDIR /srv/astrogaze/backend
COPY backend/pyproject.toml backend/uv.lock ./
RUN uv sync --locked --no-dev
COPY backend/alembic.ini ./
COPY backend/app ./app
COPY backend/migrations ./migrations
COPY bright_stars_catalog_15000.csv deep_sky_objects_5000.csv dark_sky_sites_5000.json hourly_weather_lunar_ephemeris_6000.csv equipment_and_bortle_quiz.json ../
USER 65534:65534
CMD [".venv/bin/uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000", "--no-access-log"]
