"""Reserve deleted draft IDs so a delayed client cannot recreate a draft."""

from alembic import op

revision = "0007_deleted_drafts"
down_revision = "0006_notifications"


def upgrade():
    op.execute("CREATE TABLE astrogaze.deleted_draft_ids (id uuid PRIMARY KEY)")


def downgrade():
    op.execute("DROP TABLE astrogaze.deleted_draft_ids")
