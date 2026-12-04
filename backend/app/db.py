from collections.abc import Iterator
from functools import lru_cache
from typing import Annotated

from fastapi import Depends
from sqlalchemy import Engine, create_engine
from sqlalchemy.orm import Session

from .core.settings import settings


@lru_cache
def engine() -> Engine:
    return create_engine(
        settings().database_url,
        pool_pre_ping=True,
        connect_args={"options": "-c search_path=astrogaze,public -c timezone=UTC"},
    )


def session() -> Iterator[Session]:
    with Session(engine()) as db:
        yield db


DB = Annotated[Session, Depends(session)]


def unpack_catalog_data(row):
    fields = dict(row)
    return {**fields.pop("data"), **fields}
