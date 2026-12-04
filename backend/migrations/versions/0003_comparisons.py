"""Persist immutable comparison results and tie each to its plan's captured gear."""

from alembic import op

revision = "0003_comparisons"
down_revision = "0002_evidence"


def upgrade():
    op.execute("""
      CREATE TABLE astrogaze.comparisons (
        id uuid PRIMARY KEY, plan_id uuid NOT NULL REFERENCES astrogaze.plans ON DELETE CASCADE,
        gear_id uuid NOT NULL, input_version bigint NOT NULL, created_at timestamptz NOT NULL,
        result jsonb NOT NULL,
        FOREIGN KEY(plan_id,gear_id) REFERENCES astrogaze.gear_snapshots(plan_id,id)
      );
      CREATE INDEX comparisons_plan_idx ON astrogaze.comparisons(plan_id,created_at DESC,id);
      CREATE TRIGGER comparison_read_only BEFORE UPDATE ON astrogaze.comparisons
          FOR EACH ROW EXECUTE FUNCTION astrogaze.immutable_snapshot();
    """)


def downgrade():
    op.execute("DROP TABLE astrogaze.comparisons")
