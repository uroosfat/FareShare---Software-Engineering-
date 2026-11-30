"""The rules of US11 (reporting a user), kept in one place so the router stays short.

Who can report whom: two different people who are both on the same trip.
Being "on a trip" means being its manager or one of its accepted riders.
The reported person is never told who reported them: nothing in the API returns reports to them.
"""
from fastapi import HTTPException
from sqlalchemy.orm import Session

from app.models import Report, Trip, TripRequest, User

# The reasons a person can choose from. The app shows the same list (app/lib/constants/report_reasons.dart).
REPORT_REASONS = [
    "Unsafe driving",
    "Harassment or rude behaviour",
    "Did not turn up",
    "Asked for more money than agreed",
    "Other",
]
MAX_NOTE_LENGTH = 300


def people_on_trip(db: Session, trip: Trip) -> set[int]:
    """The user ids of the manager and every accepted rider of the trip."""
    accepted_rider_ids = {
        request.requester_id
        for request in db.query(TripRequest).filter(TripRequest.trip_id == trip.trip_id, TripRequest.status == "accepted")
    }
    return {trip.manager_id} | accepted_rider_ids


def save_report(db: Session, trip: Trip, reporter: User, reported_user_id: int, reason: str, note: str | None) -> Report:
    """Check every rule, in plain words, then store the report. Each failed rule raises an HTTP error."""
    if reason not in REPORT_REASONS:
        raise HTTPException(422, "Choose a reason from the list.")
    note = (note or "").strip() or None  # an empty note is the same as no note
    if note is not None and len(note) > MAX_NOTE_LENGTH:
        raise HTTPException(422, f"Please keep the note under {MAX_NOTE_LENGTH} characters.")
    on_trip = people_on_trip(db, trip)
    if reporter.user_id not in on_trip:
        raise HTTPException(403, "Only people on this trip can report someone from it.")
    if reported_user_id == reporter.user_id:
        raise HTTPException(422, "You cannot report yourself.")
    if reported_user_id not in on_trip:
        raise HTTPException(422, "You can only report people who are on this trip.")
    already_reported = (
        db.query(Report)
        .filter(Report.trip_id == trip.trip_id, Report.reporter_id == reporter.user_id, Report.reported_id == reported_user_id)
        .first()
    )
    if already_reported:
        raise HTTPException(409, "You have already reported this person for this trip.")

    report = Report(trip_id=trip.trip_id, reporter_id=reporter.user_id, reported_id=reported_user_id, reason=reason, note=note)
    db.add(report)
    db.commit()
    return report
