"""Small shared helpers: time handling, request expiry, response shapes."""
import datetime as dt
import os

from sqlalchemy.orm import Session

from app.models import Trip, TripRequest, User, Vehicle

CAMPUSES = ("IBA City Campus", "IBA Main Campus")
GENDER_FILTERS = ("any", "female", "male")

# Which way a trip runs. It is worked out from the two ends, never stored, so it cannot go out of sync.
TO_CAMPUS = "to_campus"                 # area -> campus
FROM_CAMPUS = "from_campus"             # campus -> area
BETWEEN_CAMPUSES = "between_campuses"   # one campus -> the other campus
DIRECTIONS = (TO_CAMPUS, FROM_CAMPUS, BETWEEN_CAMPUSES)


def is_campus(place: str) -> bool:
    """True when the place is exactly one of the IBA campus names (spaces around it are ignored)."""
    return place.strip() in CAMPUSES


def trip_direction(origin_area: str, destination_area: str) -> str:
    """Name the direction of a trip from its two ends, so the app never has to guess which end is IBA."""
    if is_campus(origin_area) and is_campus(destination_area):
        return BETWEEN_CAMPUSES
    if is_campus(destination_area):
        return TO_CAMPUS
    return FROM_CAMPUS


def utcnow() -> dt.datetime:
    return dt.datetime.now(dt.timezone.utc)


def aware(d: dt.datetime | None) -> dt.datetime | None:
    """Treat naive datetimes (SQLite in tests) as UTC."""
    if d is not None and d.tzinfo is None:
        return d.replace(tzinfo=dt.timezone.utc)
    return d


def expiry_minutes() -> int:
    try:
        return int(os.getenv("REQUEST_EXPIRY_MINUTES", "10"))
    except ValueError:
        return 10


def expire_stale_requests(db: Session) -> None:
    """Pending requests past their expires_at become 'expired'.
    Called at the start of every request-related endpoint, so no background job is needed."""
    db.query(TripRequest).filter(
        TripRequest.status == "pending",
        TripRequest.expires_at.isnot(None),
        TripRequest.expires_at < utcnow(),
    ).update({"status": "expired"}, synchronize_session=False)
    db.commit()
    db.expire_all()  # make sure objects loaded earlier see the new status


def active_request_for(db: Session, user_id: int) -> TripRequest | None:
    """The one request that keeps a rider 'busy': pending, or accepted on a live trip."""
    expire_stale_requests(db)
    rows = (
        db.query(TripRequest)
        .join(Trip, Trip.trip_id == TripRequest.trip_id)
        .filter(
            TripRequest.requester_id == user_id,
            TripRequest.status.in_(("pending", "accepted")),
            Trip.status.in_(("open", "confirmed")),
        )
        .all()
    )
    return rows[0] if rows else None


def gender_allowed(trip: Trip, user: User) -> bool:
    return trip.gender_filter == "any" or trip.gender_filter == user.gender


def iso(d: dt.datetime | None) -> str | None:
    d = aware(d)
    return d.isoformat() if d else None


def rating_summary(u: User) -> tuple[float | None, int]:
    """The average stars (one decimal) and how many ratings a user has. The average is None until the first rating."""
    stars_received = [rating.stars for rating in u.ratings_received]
    if not stars_received:
        return None, 0
    return round(sum(stars_received) / len(stars_received), 1), len(stars_received)


def user_public(u: User) -> dict:
    """What any signed-in user may see about another user. Every screen reads ratings from here."""
    rating_average, rating_count = rating_summary(u)
    return {
        "user_id": u.user_id,
        "full_name": u.full_name,
        "gender": u.gender,
        "completed_trips_count": u.completed_trips_count,
        "rating_average": rating_average,
        "rating_count": rating_count,
    }


def user_private(u: User) -> dict:
    return {**user_public(u), "email": u.email, "phone": u.phone}


def vehicle_dict(v) -> dict:
    return {
        "vehicle_id": v.vehicle_id,
        "make": v.make,
        "model": v.model,
        "color": v.color,
        "plate_number": v.plate_number,
        "total_seats": v.total_seats,
    }


def request_dict(r: TripRequest) -> dict:
    return {
        "request_id": r.request_id,
        "trip_id": r.trip_id,
        "status": r.status,
        "message": r.message,
        "requested_at": iso(r.requested_at),
        "responded_at": iso(r.responded_at),
        "expires_at": iso(r.expires_at),
        "manager_marked": bool(r.manager_marked),
        "rider_confirmed": r.rider_confirmed,
    }


def _accepted_rider_count(db: Session, t: Trip) -> int:
    return db.query(TripRequest).filter(TripRequest.trip_id == t.trip_id, TripRequest.status == "accepted").count()


def fare_share_per_person(total_fare: float | None, people_count: int) -> float | None:
    """The total fare divided between everyone riding (the manager counts as one). None until a fare is entered."""
    if total_fare is None or people_count < 1:
        return None
    return round(total_fare / people_count, 2)


def booking_details(t: Trip, viewer: User, accepted_rider_count: int, viewer_request) -> dict | None:
    """What the viewer may see of an InDrive trip's booking (US14): only the manager and accepted riders.
    Everyone else, and every own-car trip, gets None."""
    if t.vehicle_id is not None:
        return None
    is_manager = t.manager_id == viewer.user_id
    is_accepted_rider = viewer_request is not None and viewer_request.status == "accepted"
    if not (is_manager or is_accepted_rider):
        return None
    people_count = 1 + accepted_rider_count  # the manager rides too
    total_fare = float(t.total_fare) if t.total_fare is not None else None
    return {
        "note": t.booking_note,
        "total_fare": total_fare,
        "people_count": people_count,
        "fare_share_per_person": fare_share_per_person(total_fare, people_count),
    }


def trip_dict(t: Trip, viewer: User, db: Session) -> dict:
    mine = (
        db.query(TripRequest)
        .filter(TripRequest.trip_id == t.trip_id, TripRequest.requester_id == viewer.user_id)
        .first()
    )
    veh = db.get(Vehicle, t.vehicle_id) if t.vehicle_id else None
    d = {
        "trip_id": t.trip_id,
        "origin_area": t.origin_area,
        "destination_area": t.destination_area,
        "direction": trip_direction(t.origin_area, t.destination_area),
        "departure_time": iso(t.departure_time),
        "available_seats": t.available_seats,
        "cost_per_person": float(t.cost_per_person),
        "gender_filter": t.gender_filter,
        "ride_type": "own_car" if t.vehicle_id else "indrive_group",
        "status": t.status,
        "pickup_point": t.pickup_point,
        "manager": user_public(t.manager),
        "vehicle": vehicle_dict(veh) if veh else None,
        "my_request": request_dict(mine) if mine else None,
        "booking": booking_details(t, viewer, _accepted_rider_count(db, t), mine),
    }
    return d
