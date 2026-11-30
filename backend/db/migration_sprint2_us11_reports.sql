-- Sprint 2, US11: report a user for unsafe or unfair behaviour.
-- Run once in the Neon SQL Editor (and in local pgAdmin). Safe to run twice.
-- It only ADDS a table, so nothing existing is changed or lost.
-- The team reads reports straight from this table:  SELECT * FROM reports ORDER BY created_at DESC;
CREATE TABLE IF NOT EXISTS reports (
    report_id    INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    trip_id      INTEGER      NOT NULL REFERENCES trips(trip_id) ON DELETE CASCADE,
    reporter_id  INTEGER      NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,  -- who sent the report
    reported_id  INTEGER      NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,  -- who it is about
    reason       VARCHAR(40)  NOT NULL,                                              -- one of REPORT_REASONS (app/report_rules.py)
    note         VARCHAR(300),                                                       -- optional extra detail
    created_at   TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT reports_not_self      CHECK (reporter_id <> reported_id),             -- nobody reports themselves
    CONSTRAINT reports_once_per_pair UNIQUE (trip_id, reporter_id, reported_id)      -- one report per reporter, user and trip
);

-- The team looks up everything reported about one person.
CREATE INDEX IF NOT EXISTS idx_reports_reported ON reports (reported_id);
