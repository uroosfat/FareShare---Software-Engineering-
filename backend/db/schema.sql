-- FareShare PostgreSQL schema (Sprint 1)
-- Run in pgAdmin: create a database named "fareshare", open Query Tool, paste, run (F5).

DROP TABLE IF EXISTS reports CASCADE;
DROP TABLE IF EXISTS ratings CASCADE;
DROP TABLE IF EXISTS trip_requests CASCADE;
DROP TABLE IF EXISTS trips CASCADE;
DROP TABLE IF EXISTS vehicles CASCADE;
DROP TABLE IF EXISTS users CASCADE;

CREATE TABLE users (
    user_id                 INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    full_name               VARCHAR(100) NOT NULL,
    email                   VARCHAR(150) NOT NULL UNIQUE,
    password_hash           VARCHAR(255) NOT NULL,          -- bcrypt hash, never the plain password
    gender                  VARCHAR(10)  NOT NULL CHECK (gender IN ('female', 'male')),
    phone                   VARCHAR(20),
    completed_trips_count   INTEGER      NOT NULL DEFAULT 0 CHECK (completed_trips_count >= 0),
    fcm_token               VARCHAR(255),                   -- device token for push (Sprint 2)
    created_at              TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT users_iba_email CHECK (lower(email) LIKE '%@khi.iba.edu.pk')
);

CREATE TABLE vehicles (
    vehicle_id      INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    owner_id        INTEGER      NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    make            VARCHAR(50)  NOT NULL,
    model           VARCHAR(50)  NOT NULL,
    color           VARCHAR(30)  NOT NULL,
    plate_number    VARCHAR(20)  NOT NULL,
    total_seats     INTEGER      NOT NULL CHECK (total_seats BETWEEN 1 AND 8),
    UNIQUE (owner_id, plate_number)
);

CREATE TABLE trips (
    trip_id             INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    manager_id          INTEGER        NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    vehicle_id          INTEGER        REFERENCES vehicles(vehicle_id) ON DELETE SET NULL,  -- NULL when the group books an InDrive
    origin_area         VARCHAR(100)   NOT NULL,
    destination_area    VARCHAR(100)   NOT NULL,
    departure_time      TIMESTAMPTZ    NOT NULL,
    available_seats     INTEGER        NOT NULL CHECK (available_seats >= 0),
    cost_per_person     NUMERIC(8,2)   NOT NULL DEFAULT 0 CHECK (cost_per_person >= 0),  -- recorded only, no payments
    gender_filter       VARCHAR(10)    NOT NULL DEFAULT 'any' CHECK (gender_filter IN ('any', 'female', 'male')),
    status              VARCHAR(15)    NOT NULL DEFAULT 'open'
                        CHECK (status IN ('open', 'confirmed', 'completed', 'cancelled')),
    created_at          TIMESTAMPTZ    NOT NULL DEFAULT now(),
    booking_note        VARCHAR(200),                                                       -- Sprint 2, US14: how to join the booked ride (InDrive trips only)
    total_fare          NUMERIC(8,2)   CONSTRAINT trips_total_fare_not_negative CHECK (total_fare >= 0)  -- Sprint 2, US14: the whole booking's fare
);

CREATE TABLE trip_requests (
    request_id      INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    trip_id         INTEGER      NOT NULL REFERENCES trips(trip_id) ON DELETE CASCADE,
    requester_id    INTEGER      NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    status          VARCHAR(15)  NOT NULL DEFAULT 'pending'
                    CHECK (status IN ('pending', 'accepted', 'declined', 'cancelled')),
    message         VARCHAR(300),
    requested_at    TIMESTAMPTZ  NOT NULL DEFAULT now(),
    responded_at    TIMESTAMPTZ,
    UNIQUE (trip_id, requester_id)      -- one request per rider per trip
);

-- Indexes for the search/filter screens and "my trips" lists
CREATE INDEX idx_trips_status_departure ON trips (status, departure_time);
CREATE INDEX idx_trips_manager          ON trips (manager_id);
CREATE INDEX idx_requests_trip          ON trip_requests (trip_id);
CREATE INDEX idx_requests_requester     ON trip_requests (requester_id);

-- Sprint 2, US19: ratings between people who travelled together (see db/migration_sprint2_us19_ratings.sql)
CREATE TABLE ratings (
    rating_id   INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    trip_id     INTEGER     NOT NULL REFERENCES trips(trip_id) ON DELETE CASCADE,
    rater_id    INTEGER     NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    rated_id    INTEGER     NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    stars       INTEGER     NOT NULL CHECK (stars BETWEEN 1 AND 5),
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT ratings_not_self    CHECK (rater_id <> rated_id),
    CONSTRAINT ratings_once_per_pair UNIQUE (trip_id, rater_id, rated_id)
);
CREATE INDEX idx_ratings_rated ON ratings (rated_id);

-- Sprint 2, US11: reports about unsafe or unfair behaviour (see db/migration_sprint2_us11_reports.sql)
CREATE TABLE reports (
    report_id    INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    trip_id      INTEGER      NOT NULL REFERENCES trips(trip_id) ON DELETE CASCADE,
    reporter_id  INTEGER      NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    reported_id  INTEGER      NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    reason       VARCHAR(40)  NOT NULL,
    note         VARCHAR(300),
    created_at   TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT reports_not_self      CHECK (reporter_id <> reported_id),
    CONSTRAINT reports_once_per_pair UNIQUE (trip_id, reporter_id, reported_id)
);
CREATE INDEX idx_reports_reported ON reports (reported_id);
