"""US13: filter trips by an exact hour window (Pakistan time) instead of morning/afternoon/evening.
Run from the backend folder:  python -m pytest tests/test_us13_hourly_filter.py -v"""
import datetime as dt

import pytest

from app.pakistan_time import PAKISTAN_TZ, is_within_hour_window
from test_api import add_car, register

DAYS_AHEAD = 3  # far enough in the future that every test hour is still upcoming


def pakistan_departure(hour: int, minute: int = 0) -> str:
    """A future departure at the given Pakistan clock time, as ISO text in UTC (what the app sends)."""
    day = dt.datetime.now(PAKISTAN_TZ).date() + dt.timedelta(days=DAYS_AHEAD)
    pakistan_moment = dt.datetime.combine(day, dt.time(hour, minute), tzinfo=PAKISTAN_TZ)
    return pakistan_moment.astimezone(dt.timezone.utc).isoformat()


def post_trip_at(client, manager, vehicle_id, hour, minute=0, **overrides):
    body = {
        "origin_area": "Clifton", "destination_area": "IBA City Campus",
        "departure_time": pakistan_departure(hour, minute), "seats": 3, "cost_per_person": 250,
        "gender_filter": "any", "ride_type": "own_car", "vehicle_id": vehicle_id,
    }
    body.update(overrides)
    created = client.post("/trips", json=body, headers=manager)
    assert created.status_code == 201, created.text
    return created.json()["trip_id"]


@pytest.fixture()
def trips_at_known_hours(client):
    """Trips at 00:30, 08:00, 09:30, 10:00, 17:00 and 23:30 Pakistan time; returns (rider, {hour label: trip id})."""
    manager = register(client, "Manager", "m@khi.iba.edu.pk", "female", "0311 7654321")
    rider = register(client, "Rider", "r@khi.iba.edu.pk", "female", "0300 9999999")
    vehicle_id = add_car(client, manager)
    ids = {}
    for label, (hour, minute) in {"00:30": (0, 30), "08:00": (8, 0), "09:30": (9, 30),
                                  "10:00": (10, 0), "17:00": (17, 0), "23:30": (23, 30)}.items():
        ids[label] = post_trip_at(client, manager, vehicle_id, hour, minute)
    return rider, ids


def found_ids(client, rider, **params):
    response = client.get("/trips", params=params, headers=rider)
    assert response.status_code == 200, response.text
    return {trip["trip_id"] for trip in response.json()}


def test_no_hours_given_returns_every_trip(client, trips_at_known_hours):
    rider, ids = trips_at_known_hours
    assert found_ids(client, rider) == set(ids.values())


def test_window_includes_start_hour_and_excludes_end_hour(client, trips_at_known_hours):
    rider, ids = trips_at_known_hours
    result = found_ids(client, rider, from_hour=8, to_hour=10)
    assert result == {ids["08:00"], ids["09:30"]}          # 10:00 sharp is outside


def test_window_is_read_in_pakistan_time_not_utc(client, trips_at_known_hours):
    """08:00 in Karachi is 03:00 UTC, so a UTC reading would miss it."""
    rider, ids = trips_at_known_hours
    assert found_ids(client, rider, from_hour=3, to_hour=4) == set()
    assert ids["08:00"] in found_ids(client, rider, from_hour=8, to_hour=9)


def test_only_from_hour_means_until_midnight(client, trips_at_known_hours):
    rider, ids = trips_at_known_hours
    assert found_ids(client, rider, from_hour=17) == {ids["17:00"], ids["23:30"]}


def test_only_to_hour_means_from_midnight(client, trips_at_known_hours):
    rider, ids = trips_at_known_hours
    assert found_ids(client, rider, to_hour=9) == {ids["00:30"], ids["08:00"]}


def test_whole_day_window_returns_everything_including_midnight_edges(client, trips_at_known_hours):
    rider, ids = trips_at_known_hours
    assert found_ids(client, rider, from_hour=0, to_hour=24) == set(ids.values())


def test_one_hour_window_finds_only_that_hour(client, trips_at_known_hours):
    rider, ids = trips_at_known_hours
    assert found_ids(client, rider, from_hour=23, to_hour=24) == {ids["23:30"]}


@pytest.mark.parametrize("params", [
    {"from_hour": 10, "to_hour": 8},     # backwards
    {"from_hour": 8, "to_hour": 8},      # empty
    {"from_hour": -1, "to_hour": 5},     # before midnight
    {"from_hour": 5, "to_hour": 25},     # past midnight
    {"from_hour": 24},                   # nothing left of the day
    {"to_hour": 0},                      # nothing before midnight
])
def test_impossible_windows_are_refused_in_plain_words(client, trips_at_known_hours, params):
    rider, _ = trips_at_known_hours
    response = client.get("/trips", params=params, headers=rider)
    assert response.status_code == 422
    assert "start hour" in response.json()["detail"]


def test_hour_window_works_together_with_other_filters(client):
    manager = register(client, "Manager", "m@khi.iba.edu.pk", "female", "0311 7654321")
    rider = register(client, "Rider", "r@khi.iba.edu.pk", "female", "0300 9999999")
    vehicle_id = add_car(client, manager)
    clifton = post_trip_at(client, manager, vehicle_id, 8)
    post_trip_at(client, manager, vehicle_id, 8, origin_area="Saddar")
    assert found_ids(client, rider, from_hour=7, to_hour=9, origin="Clifton") == {clifton}


def test_window_helper_directly():
    eight_am_karachi = dt.datetime(2026, 12, 1, 3, 0, tzinfo=dt.timezone.utc)
    assert is_within_hour_window(eight_am_karachi, 8, 9)
    assert not is_within_hour_window(eight_am_karachi, 9, 12)
    with pytest.raises(ValueError):
        is_within_hour_window(eight_am_karachi, 9, 9)
