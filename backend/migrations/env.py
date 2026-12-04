from alembic import context
from sqlalchemy import create_engine

from app.core.settings import settings

with create_engine(settings().database_url).begin() as connection:
    context.configure(connection=connection, version_table_schema="public")
    with context.begin_transaction():
        context.run_migrations()
