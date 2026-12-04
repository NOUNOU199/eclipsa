from functools import lru_cache
from typing import Literal

from pydantic import SecretStr
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")
    database_url: str
    supabase_issuer: str
    supabase_algorithm: Literal["ES256", "RS256", "HS256"] = "ES256"
    supabase_audience: str = "authenticated"
    supabase_jwt_secret: SecretStr | None = None
    cors_origins: list[str] = []


@lru_cache
def settings() -> Settings:
    return Settings()
