"""The rules of US19 (rating trip companions), kept in one place so the router stays short.

Who can rate whom: only people who really travelled together on a completed trip.
A traveller is the trip's manager, plus every accepted rider whom the manager ticked and who
confirmed "Yes, I travelled". Everyone who travelled can rate every other traveller, once each.
"""
from fastapi import HTTPException
from sqlalchemy.orm import Session

from app.models import Rating, Trip, TripRequest, User

MIN_STARS = 1
MAX_STARS = 5


def travellers_of_trip(db: Session, trip: Trip) -> list[User]:
    """Everyone who travelled on the trip. Empty until the trip is completed."""
    if trip.status != "completed":
        return []
    confirmed_riders = (
        db.query(User)
        .join(TripRequest, TripRequest.requester_id == User.user_id)
        .filter(
            TripRequest.trip_id == trip.trip_id,
            TripRequest.status == "accepted",
            TripRequest.manager_marked.is_(True),   # the manager said they travelled
            TripRequest.rider_confirmed.is_(True),  # and they agreed
        )
        .all()
    )
    return [trip.manager] + confirmed_riders


def people_still_to_rate(db: Session, trip: Trip, rater: User) -> list[User]:
    """The travel companions this user has not rated yet on this trip (empty if they did not travel)."""
    travellers = travellers_of_trip(db, trip)
    if rater.user_id not in {person.user_id for person in travellers}:
        return []
    already_rated_ids = {
        rating.rated_id
        for rating in db.query(Rating).filter(Rating.trip_id == trip.trip_id, Rating.rater_id == rater.user_id)
    }
    return [
        person for person in travellers
        if person.user_id != rater.user_id and person.user_id not in already_rated_ids
    ]


def save_rating(db: Session, trip: Trip, rater: User, rated_user_id: int, stars: int) -> Rating:
    """Check every rule, in plain words, then store the rating. Each failed rule raises an HTTP error."""
    if not MIN_STARS <= stars <= MAX_STARS:
        raise HTTPException(422, f"Choose between {MIN_STARS} and {MAX_STARS} stars.")
    if trip.status != "completed":
        raise HTTPException(409, "You can rate people after the trip is completed.")
    traveller_ids = {person.user_id for person in travellers_of_trip(db, trip)}
    if rater.user_id not in traveller_ids:
        raise HTTPException(403, "Only people who travelled on this trip can rate.")
    if rated_user_id == rater.user_id:
        raise HTTPException(422, "You cannot rate yourself.")
    if rated_user_id not in traveller_ids:
        raise HTTPException(422, "You can only rate people who travelled with you on this trip.")
    already_rated = (
        db.query(Rating)
        .filter(Rating.trip_id == trip.trip_id, Rating.rater_id == rater.user_id, Rating.rated_id == rated_user_id)
        .first()
    )
    if already_rated:
        raise HTTPException(409, "You have already rated this person for this trip.")

    rating = Rating(trip_id=trip.trip_id, rater_id=rater.user_id, rated_id=rated_user_id, stars=stars)
    db.add(rating)
    db.commit()
    return rating
