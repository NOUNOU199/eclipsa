"""Personal setups and attributed environmental evidence."""

from alembic import op

revision = "0002_evidence"
down_revision = "0001_foundation"


def upgrade():
    op.execute("""
        SET LOCAL search_path TO astrogaze,public;
        CREATE TABLE equipment_profiles(
            id uuid PRIMARY KEY, owner_id uuid NOT NULL, name text NOT NULL,
            configuration jsonb NOT NULL, preset_id uuid REFERENCES presets,
            version integer NOT NULL DEFAULT 1);
        CREATE INDEX profiles_owner ON equipment_profiles(owner_id,id);
        ALTER TABLE gear_snapshots ADD COLUMN profile_id uuid REFERENCES equipment_profiles;
        CREATE TABLE weather_samples(
            region_id text NOT NULL, region_name text NOT NULL, lat double precision NOT NULL,
            lon double precision NOT NULL, valid_at timestamptz NOT NULL,
            raw_time text NOT NULL, measurements jsonb NOT NULL,
            PRIMARY KEY(region_id,raw_time));
        CREATE INDEX weather_lookup ON weather_samples(lat,lon,valid_at);
        CREATE TABLE quizzes(version text PRIMARY KEY, questions jsonb NOT NULL, active boolean NOT NULL);
        CREATE UNIQUE INDEX active_quiz ON quizzes(active) WHERE active;
        CREATE TABLE visual_reports(
            id uuid PRIMARY KEY, owner_id uuid NOT NULL, observed_at timestamptz NOT NULL,
            lat double precision NOT NULL, lon double precision NOT NULL, version text NOT NULL REFERENCES quizzes,
            answers jsonb NOT NULL, low smallint NOT NULL, high smallint NOT NULL);
        CREATE INDEX reports_owner ON visual_reports(owner_id,observed_at DESC,id);
    """)


def downgrade():
    op.execute("""
        SET LOCAL search_path TO astrogaze,public;
        ALTER TABLE gear_snapshots DROP COLUMN profile_id;
        DROP TABLE equipment_profiles,weather_samples,visual_reports,quizzes;
    """)
