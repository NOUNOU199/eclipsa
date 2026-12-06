import os
import secrets
from datetime import UTC, datetime, timedelta
from pathlib import Path
from uuid import uuid4

import jwt
import pytest
from alembic import command
from alembic.config import Config
from fastapi.testclient import TestClient
from sqlalchemy import create_engine, text
from sqlalchemy.engine import make_url

from app.core.settings import settings
from app.db import engine
from app.import_catalog import import_catalog

DATA = Path(
    os.environ.get(
        "ASTROGAZE_DATA_DIR", Path(__file__).resolve().parents[2] / "data" / "organizer"
    )
)
ISSUER = "https://test-project.invalid/auth/v1"
SECRET = secrets.token_hex(48)


def token(subject, **overrides):
    claims = {
        "iss": ISSUER,
        "sub": str(subject),
        "role": "authenticated",
        "aud": "authenticated",
        "exp": datetime.now(UTC) + timedelta(minutes=10),
    }
    return jwt.encode({**claims, **overrides}, SECRET, algorithm="HS256")


@pytest.fixture(scope="session")
def database():
    # Operate on a fresh database only. Existing development tables are never reset.
    url = make_url(
        os.environ.get(
            "TEST_ADMIN_URL",
            "postgresql+psycopg://astrogaze:localdev@127.0.0.1:55439/postgres",
        )
    )
    if url.host not in ("localhost", "127.0.0.1", "::1"):
        pytest.fail("Tests require a local PostgreSQL admin connection")
    name = "astrogaze_test_" + uuid4().hex
    admin = create_engine(url, isolation_level="AUTOCOMMIT")
    with admin.connect() as conn:
        conn.execute(text(f"CREATE DATABASE {name} TEMPLATE template0"))
    try:
        with pytest.MonkeyPatch.context() as env:
            for key, value in {
                "DATABASE_URL": url.set(database=name).render_as_string(
                    hide_password=False
                ),
                "SUPABASE_ISSUER": ISSUER,
                "SUPABASE_ALGORITHM": "HS256",
                "SUPABASE_JWT_SECRET": SECRET,
                "SUPABASE_AUDIENCE": "authenticated",
                "CORS_ORIGINS": '["http://localhost:3000"]',
            }.items():
                env.setenv(key, value)
            settings.cache_clear()
            command.upgrade(Config("alembic.ini"), "head")
            yield import_catalog(DATA)
    finally:
        engine().dispose()
        engine.cache_clear()
        settings.cache_clear()
        with admin.connect() as conn:
            conn.execute(text(f"DROP DATABASE {name} WITH (FORCE)"))
        admin.dispose()


@pytest.fixture
def clients(database):
    from app.main import app

    owner = uuid4()
    with TestClient(app) as web, TestClient(app) as mobile, TestClient(app) as other:
        for client, sub in [(web, owner), (mobile, owner), (other, uuid4())]:
            client.headers["Authorization"] = "Bearer " + token(sub)
        yield web, mobile, other
