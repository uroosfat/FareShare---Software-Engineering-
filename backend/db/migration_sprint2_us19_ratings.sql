-- Sprint 2, US19: rate trip companions (1 to 5 stars).
-- Run once in the Neon SQL Editor (and in local pgAdmin). Safe to run twice.
-- It only ADDS a table, so nothing existing is changed or lost.
CREATE TABLE IF NOT EXISTS ratings (
    rating_id   INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    trip_id     INTEGER     NOT NULL REFERENCES trips(trip_id) ON DELETE CASCADE,
    rater_id    INTEGER     NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,  -- who gave the stars
    rated_id    INTEGER     NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,  -- who received them
    stars       INTEGER     NOT NULL CHECK (stars BETWEEN 1 AND 5),
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT ratings_not_self    CHECK (rater_id <> rated_id),                  -- nobody rates themselves
    CONSTRAINT ratings_once_per_pair UNIQUE (trip_id, rater_id, rated_id)         -- one rating per trip and pair
);

-- The profile and trip screens look up everything a person has received.
CREATE INDEX IF NOT EXISTS idx_ratings_rated ON ratings (rated_id);
