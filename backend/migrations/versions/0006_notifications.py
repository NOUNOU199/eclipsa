"""Add the private observer notification inbox."""

from alembic import op

revision = "0006_notifications"
down_revision = "0005_community"


def upgrade():
    op.execute("""
        CREATE TABLE astrogaze.notifications (
            id uuid PRIMARY KEY,
            owner_id uuid NOT NULL,
            trip_id uuid NOT NULL REFERENCES astrogaze.trips ON DELETE CASCADE,
            kind text NOT NULL CHECK (kind IN
                ('departureReminder', 'scheduleRevisionReady', 'sessionCompleted')),
            revision_version integer,
            session_id uuid,
            event_key text NOT NULL,
            available_at timestamptz NOT NULL,
            expires_at timestamptz,
            read_at timestamptz,
            withdrawn_at timestamptz,
            UNIQUE (trip_id, event_key),
            CHECK ((revision_version IS NOT NULL) = (kind = 'scheduleRevisionReady')),
            CHECK ((session_id IS NOT NULL) = (kind = 'sessionCompleted'))
        );
        CREATE INDEX notifications_inbox_idx
            ON astrogaze.notifications (owner_id, available_at DESC, id DESC)
            WHERE withdrawn_at IS NULL;
        CREATE INDEX notifications_unread_idx
            ON astrogaze.notifications (owner_id, available_at)
            WHERE withdrawn_at IS NULL AND read_at IS NULL;
    """)


def downgrade():
    op.execute("DROP TABLE astrogaze.notifications")
