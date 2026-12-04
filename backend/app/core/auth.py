from functools import lru_cache
from typing import Annotated
from uuid import UUID

import jwt
from fastapi import Depends, HTTPException
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer

from .settings import settings


@lru_cache(maxsize=8)
def project_keys(issuer: str) -> jwt.PyJWKClient:
    return jwt.PyJWKClient(issuer.rstrip("/") + "/.well-known/jwks.json", timeout=5)


def observer(
    credentials: Annotated[
        HTTPAuthorizationCredentials | None, Depends(HTTPBearer(auto_error=False))
    ],
) -> UUID:
    cfg = settings()
    denied = HTTPException(
        401,
        "Valid observer access token required",
        headers={"WWW-Authenticate": "Bearer"},
    )
    if credentials is None:
        raise denied
    token = credentials.credentials
    try:
        if jwt.get_unverified_header(token).get("alg") != cfg.supabase_algorithm:
            raise denied
        if cfg.supabase_algorithm == "HS256":
            if not cfg.supabase_jwt_secret:
                raise HTTPException(503, "Project signing secret unavailable")
            key = cfg.supabase_jwt_secret.get_secret_value()
        else:
            key = project_keys(cfg.supabase_issuer).get_signing_key_from_jwt(token).key
        claims = jwt.decode(
            token,
            key,
            algorithms=[cfg.supabase_algorithm],
            issuer=cfg.supabase_issuer,
            audience=cfg.supabase_audience,
            options={"require": ["sub", "exp", "iss", "aud", "role"]},
        )
        if claims["role"] != "authenticated":
            raise denied
        return UUID(claims["sub"])
    except jwt.PyJWKClientConnectionError:
        raise HTTPException(503, "Project signing keys unavailable") from None
    except (jwt.PyJWTError, ValueError, TypeError):
        raise denied from None


Owner = Annotated[UUID, Depends(observer)]
