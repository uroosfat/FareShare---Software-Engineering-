"""US11: report a person on a trip. The rules live in app/report_rules.py."""
from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel
from sqlalchemy.orm import Session

from app.database import get_db
from app.models import Trip, User
from app.report_rules import save_report
from app.security import get_current_user

router = APIRouter(tags=["reports"])


class ReportIn(BaseModel):
    reported_user_id: int
    reason: str
    note: str | None = None


@router.post("/trips/{trip_id}/reports", status_code=201)
def report_a_user(trip_id: int, body: ReportIn, user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    """Save one report from the signed-in user. The reply never includes anything about who else knows."""
    trip = db.get(Trip, trip_id)
    if trip is None:
        raise HTTPException(404, "Trip not found")
    report = save_report(db, trip, user, body.reported_user_id, body.reason, body.note)
    return {"report_id": report.report_id, "trip_id": report.trip_id, "reported_user_id": report.reported_id}
