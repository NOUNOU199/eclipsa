from datetime import date
from functools import lru_cache
from pathlib import Path
from typing import Literal

from pydantic import BaseModel, Field, SecretStr
from pydantic_settings import BaseSettings, SettingsConfigDict


class DarknessMap(BaseModel):
    path: Path
    source: str
    reference_date: date


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")
    database_url: str
    supabase_issuer: str
    supabase_algorithm: Literal["ES256", "RS256", "HS256"] = "ES256"
    supabase_audience: str = "authenticated"
    supabase_jwt_secret: SecretStr | None = None
    darkness_map: DarknessMap | None = None
    routing_base_url: str | None = None
    cors_origins: list[str] = []

    # Backend-to-engine integration spike. Disabled by default.
    astrogaze_engine_integration_enabled: bool = False
    astrogaze_engine_root: Path | None = None
    astrogaze_engine_python: Path | None = None
    astrogaze_engine_timeout_seconds: float = Field(default=60.0, gt=0, le=300)
    astrogaze_model1_allow_experimental: bool = False


@lru_cache
def settings() -> Settings:
    return Settings()
