-- Sprint 2, US14: booking details and fare split for InDrive group trips.
-- Run once in the Neon SQL Editor (and in local pgAdmin). Safe to run twice.
-- It only ADDS two empty columns to trips, so no existing trip or data is changed or lost.
ALTER TABLE trips ADD COLUMN IF NOT EXISTS booking_note VARCHAR(200);   -- how to join the booked ride
ALTER TABLE trips ADD COLUMN IF NOT EXISTS total_fare NUMERIC(8,2)      -- the whole booking's fare, NULL until the manager enters it
    CONSTRAINT trips_total_fare_not_negative CHECK (total_fare >= 0);
