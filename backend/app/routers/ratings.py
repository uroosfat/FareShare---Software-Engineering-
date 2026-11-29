"""US19: rate the people you travelled with (1 to 5 stars). The rules live in app/rating_rules.py."""
from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel
from sqlalchemy.orm import Session

from app.database import get_db
from app.helpers import user_public
from app.models import Trip, TripRequest, User
from app.rating_rules import people_still_to_rate, save_rating
from app.security import get_current_user

router = APIRouter(tags=["ratings"])


class RatingIn(BaseModel):
    rated_user_id: int
    stars: int


def find_trip(db: Session, trip_id: int) -> Trip:
    trip = db.get(Trip, trip_id)
    if trip is None:
        raise HTTPException(404, "Trip not found")
    return trip


@router.get("/trips/{trip_id}/ratings/pending")
def people_to_rate_on_trip(trip_id: int, user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    """The travel companions the signed-in user can still rate on this trip."""
    people = people_still_to_rate(db, find_trip(db, trip_id), user)
    return [user_public(person) for person in people]


@router.post("/trips/{trip_id}/ratings", status_code=201)
def rate_a_companion(
    trip_id: int, body: RatingIn, user: User = Depends(get_current_user), db: Session = Depends(get_db)
):
    """Save one rating from the signed-in user."""
    rating = save_rating(db, find_trip(db, trip_id), user, body.rated_user_id, body.stars)
    return {
        "rating_id": rating.rating_id,
        "trip_id": rating.trip_id,
        "rated_user_id": rating.rated_id,
        "stars": rating.stars,
    }


@router.get("/ratings/pending")
def trips_with_people_to_rate(user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    """Completed trips where the signed-in user still has someone to rate (drives the Rate button in My trips)."""
    trips_involving_user = (
        db.query(Trip)
        .outerjoin(TripRequest, TripRequest.trip_id == Trip.trip_id)
        .filter(
            Trip.status == "completed",
            (Trip.manager_id == user.user_id) | (TripRequest.requester_id == user.user_id),
        )
        .distinct()
        .all()
    )
    pending = []
    for trip in trips_involving_user:
        people_count = len(people_still_to_rate(db, trip, user))
        if people_count > 0:
            pending.append({"trip_id": trip.trip_id, "people_to_rate": people_count})
    return pending
