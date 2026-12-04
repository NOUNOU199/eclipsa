"""Observer drafts and organizer catalogues in a non-exposed application schema."""

from alembic import op

revision = "0001_foundation"
down_revision = None


def upgrade():
    op.execute("CREATE EXTENSION IF NOT EXISTS postgis")
    op.execute("CREATE SCHEMA astrogaze")
    op.execute("SET LOCAL search_path TO astrogaze, public")
    op.execute("""
        CREATE TABLE targets (
            id uuid PRIMARY KEY, source text NOT NULL, source_id text NOT NULL,
            name text NOT NULL, data jsonb NOT NULL, UNIQUE(source, source_id)
        );
        CREATE TABLE sites (
            id uuid PRIMARY KEY, owner_id uuid, source text, source_id text,
            name text NOT NULL, lat double precision NOT NULL CHECK(lat BETWEEN -90 AND 90),
            lon double precision NOT NULL CHECK(lon BETWEEN -180 AND 180),
            position geography(Point,4326) GENERATED ALWAYS AS
                (ST_SetSRID(ST_MakePoint(lon,lat),4326)::geography) STORED,
            data jsonb NOT NULL, UNIQUE(source, source_id),
            CHECK ((owner_id IS NULL AND source IS NOT NULL AND source_id IS NOT NULL)
                OR (owner_id IS NOT NULL AND source IS NULL AND source_id IS NULL))
        );
        CREATE INDEX sites_position_idx ON sites USING gist(position);
        CREATE INDEX sites_owner_idx ON sites(owner_id);
        CREATE TABLE presets (
            id uuid PRIMARY KEY, source text NOT NULL, source_id text NOT NULL,
            name text NOT NULL, data jsonb NOT NULL, UNIQUE(source, source_id)
        );
        CREATE TABLE plans (
            id uuid PRIMARY KEY, owner_id uuid NOT NULL, created_at timestamptz NOT NULL DEFAULT now(),
            input_version bigint NOT NULL DEFAULT 1 CHECK(input_version > 0),
            inputs jsonb NOT NULL, fixed_site_id uuid REFERENCES sites,
            current_gear_id uuid
        );
        CREATE INDEX plans_owner_created_idx ON plans(owner_id, created_at DESC, id);
        CREATE TABLE plan_targets (
            id uuid PRIMARY KEY, plan_id uuid NOT NULL REFERENCES plans ON DELETE CASCADE,
            target_id uuid NOT NULL REFERENCES targets, request jsonb NOT NULL
        );
        CREATE INDEX plan_targets_plan_idx ON plan_targets(plan_id);
        CREATE TABLE gear_snapshots (
            id uuid PRIMARY KEY, plan_id uuid NOT NULL REFERENCES plans ON DELETE CASCADE,
            preset_id uuid REFERENCES presets, configuration jsonb NOT NULL,
            captured_at timestamptz NOT NULL DEFAULT clock_timestamp(), UNIQUE(plan_id,id)
        );
        ALTER TABLE plans ADD CONSTRAINT gear_belongs_to_plan
            FOREIGN KEY(id,current_gear_id) REFERENCES gear_snapshots(plan_id,id);
        CREATE FUNCTION immutable_snapshot() RETURNS trigger LANGUAGE plpgsql AS $$
            BEGIN RAISE EXCEPTION 'gear snapshots are immutable'; END $$;
        CREATE TRIGGER immutable_configuration BEFORE UPDATE ON gear_snapshots
            FOR EACH ROW EXECUTE FUNCTION immutable_snapshot();
    """)


def downgrade():
    op.execute("SET LOCAL search_path TO astrogaze, public")
    op.execute("ALTER TABLE plans DROP CONSTRAINT gear_belongs_to_plan")
    op.execute(
        "DROP TABLE gear_snapshots, plan_targets, plans, sites, presets, targets"
    )
    op.execute("DROP FUNCTION immutable_snapshot()")
    op.execute("DROP SCHEMA astrogaze")
