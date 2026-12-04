"""Private observer profiles, reviewed session cards and following."""

from alembic import op

revision = "0005_community"
down_revision = "0004_trips"


def upgrade():
    op.execute("""
        CREATE TABLE astrogaze.observers (
            owner_id uuid PRIMARY KEY,
            handle text UNIQUE CHECK (handle ~ '^[a-z0-9_]{3,32}$'),
            display_name text, avatar_url text, bio text,
            discoverable boolean NOT NULL DEFAULT false,
            CHECK (NOT discoverable OR (handle IS NOT NULL AND display_name IS NOT NULL))
        );
        CREATE TABLE astrogaze.follows (
            follower_id uuid NOT NULL,
            author_id uuid NOT NULL REFERENCES astrogaze.observers ON DELETE CASCADE,
            PRIMARY KEY(follower_id,author_id), CHECK(follower_id <> author_id)
        );
        CREATE TABLE astrogaze.share_previews (
            session_id uuid PRIMARY KEY REFERENCES astrogaze.trips(session_id) ON DELETE CASCADE,
            author_id uuid NOT NULL REFERENCES astrogaze.observers ON DELETE CASCADE,
            preview_id uuid UNIQUE NOT NULL, card jsonb NOT NULL
        );
        CREATE TABLE astrogaze.publications (
            id uuid PRIMARY KEY, session_id uuid NOT NULL UNIQUE REFERENCES astrogaze.trips(session_id) ON DELETE CASCADE,
            author_id uuid NOT NULL REFERENCES astrogaze.observers ON DELETE CASCADE,
            preview_id uuid NOT NULL, published_at timestamptz NOT NULL DEFAULT clock_timestamp(),
            card jsonb NOT NULL
        );
        CREATE INDEX author_publications ON astrogaze.publications(author_id,published_at DESC,id DESC);
        CREATE VIEW astrogaze.visible_activities AS
            SELECT a.id,a.author_id,a.published_at,a.card,p.handle,p.display_name,p.avatar_url,p.bio
            FROM astrogaze.publications a JOIN astrogaze.observers p ON p.owner_id=a.author_id
            WHERE p.discoverable;
    """)


def downgrade():
    op.execute("""
        DROP VIEW astrogaze.visible_activities;
        DROP TABLE astrogaze.publications, astrogaze.share_previews, astrogaze.follows, astrogaze.observers;
    """)
