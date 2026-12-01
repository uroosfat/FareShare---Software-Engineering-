"""The rules of US14 (booking details and fare split on InDrive group trips).

The manager of an InDrive group trip can share a short booking note and the total fare. The app divides
the fare between everyone on the trip. FareShare only RECORDS the split; no payment is ever taken.
"""
from fastapi import HTTPException
from sqlalchemy.orm import Session

from app.models import Trip

MAX_NOTE_LENGTH = 200
MAX_FARE = 999_999  # the largest amount the fare column can hold
EDITABLE_STATUSES = ("open", "confirmed")  # editing stops once the trip is completed (or cancelled)


def save_booking(db: Session, trip: Trip, note: str | None, total_fare: float | None) -> Trip:
    """Check every rule, in plain words, then store the note and fare. Each failed rule raises an HTTP error.
    Both values are replaced together; an empty note or a missing fare clears that value."""
    if trip.vehicle_id is not None:
        raise HTTPException(409, "Booking details are only for InDrive group trips.")
    if trip.status not in EDITABLE_STATUSES:
        raise HTTPException(409, f"You can change the booking details until the trip is completed. This trip is {trip.status}.")
    note = (note or "").strip() or None  # an empty note is the same as no note
    if note is not None and len(note) > MAX_NOTE_LENGTH:
        raise HTTPException(422, f"Please keep the booking note under {MAX_NOTE_LENGTH} characters.")
    if total_fare is not None and not 0 < total_fare <= MAX_FARE:
        raise HTTPException(422, f"Enter a fare above 0 and up to Rs {MAX_FARE:,}, or leave it empty.")

    trip.booking_note = note
    trip.total_fare = total_fare
    db.commit()
    return trip
