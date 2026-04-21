-- ══════════════════════════════════════════════════════════════
--  001_init.sql   –  Agenda initial schema
-- ══════════════════════════════════════════════════════════════

CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ─── Users ────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS users (
    id            UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name          VARCHAR(100)  NOT NULL,
    email         VARCHAR(255)  NOT NULL UNIQUE,
    password_hash TEXT          NOT NULL,
    avatar_url    TEXT          NOT NULL DEFAULT '',
    created_at    TIMESTAMPTZ   NOT NULL DEFAULT NOW(),
    updated_at    TIMESTAMPTZ   NOT NULL DEFAULT NOW(),
    deleted_at    TIMESTAMPTZ
);

CREATE INDEX IF NOT EXISTS idx_users_email ON users(email) WHERE deleted_at IS NULL;

-- ─── Calendars ────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS calendars (
    id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id     UUID          NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    name        VARCHAR(100)  NOT NULL,
    description TEXT          NOT NULL DEFAULT '',
    color       VARCHAR(20)   NOT NULL DEFAULT '#4f46e5',
    is_default  BOOLEAN       NOT NULL DEFAULT FALSE,
    created_at  TIMESTAMPTZ   NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ   NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_calendars_user ON calendars(user_id);

-- ─── Events ───────────────────────────────────────────────────
CREATE TYPE recurrence_rule AS ENUM ('none','daily','weekly','monthly','yearly');
CREATE TYPE event_priority  AS ENUM ('low','medium','high');

CREATE TABLE IF NOT EXISTS events (
    id              UUID           PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id         UUID           NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    calendar_id     UUID           REFERENCES calendars(id) ON DELETE SET NULL,
    title           VARCHAR(255)   NOT NULL,
    description     TEXT           NOT NULL DEFAULT '',
    location        TEXT           NOT NULL DEFAULT '',
    color           VARCHAR(20)    NOT NULL DEFAULT '#4f46e5',
    priority        event_priority NOT NULL DEFAULT 'medium',
    start_at        TIMESTAMPTZ    NOT NULL,
    end_at          TIMESTAMPTZ    NOT NULL,
    all_day         BOOLEAN        NOT NULL DEFAULT FALSE,
    recurrence      recurrence_rule NOT NULL DEFAULT 'none',
    recurrence_end  TIMESTAMPTZ,
    reminder_min    INTEGER        NOT NULL DEFAULT 0,
    tags            TEXT[]         NOT NULL DEFAULT '{}',
    created_at      TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    deleted_at      TIMESTAMPTZ,

    CONSTRAINT events_end_after_start CHECK (end_at >= start_at)
);

CREATE INDEX IF NOT EXISTS idx_events_user      ON events(user_id)   WHERE deleted_at IS NULL;
CREATE INDEX IF NOT EXISTS idx_events_start     ON events(start_at)  WHERE deleted_at IS NULL;
CREATE INDEX IF NOT EXISTS idx_events_end       ON events(end_at)    WHERE deleted_at IS NULL;
CREATE INDEX IF NOT EXISTS idx_events_priority  ON events(priority)  WHERE deleted_at IS NULL;
CREATE INDEX IF NOT EXISTS idx_events_tags      ON events USING GIN(tags);

-- ─── Trigger: auto-update updated_at ──────────────────────────
CREATE OR REPLACE FUNCTION set_updated_at()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN NEW.updated_at = NOW(); RETURN NEW; END; $$;

CREATE TRIGGER trg_users_updated_at    BEFORE UPDATE ON users    FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER trg_events_updated_at   BEFORE UPDATE ON events   FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER trg_calendars_updated_at BEFORE UPDATE ON calendars FOR EACH ROW EXECUTE FUNCTION set_updated_at();
