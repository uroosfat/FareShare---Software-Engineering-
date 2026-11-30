"""SQLAlchemy models. They map the tables created by db/schema.sql
(the SQL file is the source of truth, we do NOT call create_all)."""
from sqlalchemy import Boolean, Column, ForeignKey, Integer, Numeric, String, TIMESTAMP, false, func
from sqlalchemy.orm import relationship

from app.database import Base


class User(Base):
    __tablename__ = "users"
    user_id = Column(Integer, primary_key=True)
    full_name = Column(String(100), nullable=False)
    email = Column(String(150), nullable=False, unique=True)
    password_hash = Column(String(255), nullable=False)
    gender = Column(String(10), nullable=False)
    phone = Column(String(20))
    completed_trips_count = Column(Integer, nullable=False, server_default="0")
    fcm_token = Column(String(255))
    created_at = Column(TIMESTAMP(timezone=True), server_default=func.now())

    vehicles = relationship("Vehicle", back_populates="owner")
    trips = relationship("Trip", back_populates="manager")
    # every rating other people have given this user (US19); used for the average on profiles
    ratings_received = relationship("Rating", foreign_keys="Rating.rated_id", back_populates="rated")


class Vehicle(Base):
    __tablename__ = "vehicles"
    vehicle_id = Column(Integer, primary_key=True)
    owner_id = Column(Integer, ForeignKey("users.user_id"), nullable=False)
    make = Column(String(50), nullable=False)
    model = Column(String(50), nullable=False)
    color = Column(String(30), nullable=False)
    plate_number = Column(String(20), nullable=False)
    total_seats = Column(Integer, nullable=False)

    owner = relationship("User", back_populates="vehicles")


class Trip(Base):
    __tablename__ = "trips"
    trip_id = Column(Integer, primary_key=True)
    manager_id = Column(Integer, ForeignKey("users.user_id"), nullable=False)
    vehicle_id = Column(Integer, ForeignKey("vehicles.vehicle_id"))
    origin_area = Column(String(100), nullable=False)
    destination_area = Column(String(100), nullable=False)
    departure_time = Column(TIMESTAMP(timezone=True), nullable=False)
    available_seats = Column(Integer, nullable=False)
    cost_per_person = Column(Numeric(8, 2), nullable=False, server_default="0")
    gender_filter = Column(String(10), nullable=False, server_default="any")
    status = Column(String(15), nullable=False, server_default="open")
    pickup_point = Column(String(150))  # set when the manager confirms pickup (Sprint 1, part 2)
    created_at = Column(TIMESTAMP(timezone=True), server_default=func.now())
    booking_note = Column(String(200))  # US14: how to join the booked InDrive ride (set by the manager)
    total_fare = Column(Numeric(8, 2))  # US14: the whole booking's fare; the app divides it between the people

    manager = relationship("User", back_populates="trips")
    requests = relationship("TripRequest", back_populates="trip")


class TripRequest(Base):
    __tablename__ = "trip_requests"
    request_id = Column(Integer, primary_key=True)
    trip_id = Column(Integer, ForeignKey("trips.trip_id"), nullable=False)
    requester_id = Column(Integer, ForeignKey("users.user_id"), nullable=False)
    status = Column(String(15), nullable=False, server_default="pending")
    message = Column(String(300))
    requested_at = Column(TIMESTAMP(timezone=True), server_default=func.now())
    responded_at = Column(TIMESTAMP(timezone=True))
    expires_at = Column(TIMESTAMP(timezone=True))  # added in Sprint 1 (see db/migration_sprint1.sql)
    manager_marked = Column(Boolean, nullable=False, server_default=false())  # manager ticked this rider as travelled
    rider_confirmed = Column(Boolean)  # rider answered: True = travelled, False = did not, None = not asked yet

    trip = relationship("Trip", back_populates="requests")


class Rating(Base):
    """One person's 1 to 5 star rating of a travel companion on one trip (US19).
    The database also enforces: stars 1-5, no self-rating, one rating per trip and pair."""
    __tablename__ = "ratings"
    rating_id = Column(Integer, primary_key=True)
    trip_id = Column(Integer, ForeignKey("trips.trip_id"), nullable=False)
    rater_id = Column(Integer, ForeignKey("users.user_id"), nullable=False)  # who gave the stars
    rated_id = Column(Integer, ForeignKey("users.user_id"), nullable=False)  # who received them
    stars = Column(Integer, nullable=False)
    created_at = Column(TIMESTAMP(timezone=True), server_default=func.now())

    rated = relationship("User", foreign_keys=[rated_id], back_populates="ratings_received")


class Report(Base):
    """One person's report about another person on a trip (US11), for the team to look into.
    The reported person is never shown who reported them. The database also enforces:
    no self-reports and one report per reporter, reported person and trip."""
    __tablename__ = "reports"
    report_id = Column(Integer, primary_key=True)
    trip_id = Column(Integer, ForeignKey("trips.trip_id"), nullable=False)
    reporter_id = Column(Integer, ForeignKey("users.user_id"), nullable=False)  # who sent the report
    reported_id = Column(Integer, ForeignKey("users.user_id"), nullable=False)  # who it is about
    reason = Column(String(40), nullable=False)  # one of REPORT_REASONS
    note = Column(String(300))
    created_at = Column(TIMESTAMP(timezone=True), server_default=func.now())
