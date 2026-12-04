"""Trip execution, idempotent events, and reviewed schedule revisions."""

from alembic import op

revision = "0004_trips"
down_revision = "0003_comparisons"


def upgrade():
    op.execute("""
        CREATE TABLE astrogaze.trips (
            id uuid PRIMARY KEY, plan_id uuid NOT NULL REFERENCES astrogaze.plans,
            comparison_id uuid NOT NULL REFERENCES astrogaze.comparisons,
            created_at timestamptz NOT NULL, finished_at timestamptz,
            session_id uuid UNIQUE, session_started_at timestamptz,
            progress jsonb NOT NULL, accepted jsonb NOT NULL
        );
        CREATE UNIQUE INDEX one_open_trip ON astrogaze.trips(plan_id) WHERE finished_at IS NULL;
        CREATE INDEX trip_history ON astrogaze.trips(plan_id, created_at DESC, id);
        CREATE TABLE astrogaze.trip_events (
            trip_id uuid NOT NULL REFERENCES astrogaze.trips, client_id uuid NOT NULL,
            sequence bigint NOT NULL, event jsonb NOT NULL,
            PRIMARY KEY(trip_id,client_id), UNIQUE(trip_id,sequence)
        );
        CREATE TABLE astrogaze.trip_revisions (
            trip_id uuid NOT NULL REFERENCES astrogaze.trips, version bigint NOT NULL,
            decision text NOT NULL CHECK(decision IN ('pending','accepted','declined','superseded')),
            proposal jsonb NOT NULL, PRIMARY KEY(trip_id,version)
        );
    """)


def downgrade():
    op.execute(
        "DROP TABLE astrogaze.trip_revisions, astrogaze.trip_events, astrogaze.trips"
    )
