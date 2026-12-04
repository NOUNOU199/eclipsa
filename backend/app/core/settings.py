from datetime import date
from functools import lru_cache
from pathlib import Path
from typing import Literal

from pydantic import BaseModel, SecretStr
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


@lru_cache
def settings() -> Settings:
    return Settings()
