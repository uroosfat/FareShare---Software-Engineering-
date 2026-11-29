"""Tests for the Pakistan time helper (T2). Run from the backend folder:  python -m pytest tests/test_pakistan_time.py -v"""
import datetime as dt

import pytest

from app.pakistan_time import (
    PAKISTAN_TZ,
    pakistan_day_range,
    pakistan_hour,
    pakistan_hour_range,
    to_pakistan,
)

UTC = dt.timezone.utc


def test_utc_moment_shows_five_hours_later_in_pakistan():
    assert to_pakistan(dt.datetime(2026, 12, 1, 3, 0, tzinfo=UTC)).hour == 8


def test_naive_datetime_is_treated_as_utc():
    assert pakistan_hour(dt.datetime(2026, 12, 1, 3, 0)) == 8


def test_late_utc_evening_rolls_over_to_next_pakistan_day():
    moment = to_pakistan(dt.datetime(2026, 12, 1, 20, 0, tzinfo=UTC))   # 01:00 on 2 Dec in Pakistan
    assert (moment.day, moment.hour) == (2, 1)


def test_day_range_starts_at_pakistan_midnight():
    start, end = pakistan_day_range(dt.date(2026, 12, 1))
    assert start == dt.datetime(2026, 11, 30, 19, 0, tzinfo=UTC)   # 00:00 PKT is 19:00 UTC the day before
    assert end - start == dt.timedelta(days=1)


def test_hour_range_includes_start_and_excludes_end():
    start, end = pakistan_hour_range(dt.date(2026, 12, 1), 8, 10)
    assert start.astimezone(PAKISTAN_TZ).hour == 8
    assert end.astimezone(PAKISTAN_TZ).hour == 10
    assert end - start == dt.timedelta(hours=2)


def test_hour_range_can_cover_the_whole_day():
    start, end = pakistan_hour_range(dt.date(2026, 12, 1), 0, 24)
    assert (start, end) == pakistan_day_range(dt.date(2026, 12, 1))


@pytest.mark.parametrize("from_hour, to_hour", [(10, 8), (8, 8), (-1, 5), (5, 25)])
def test_hour_range_rejects_impossible_windows(from_hour, to_hour):
    with pytest.raises(ValueError):
        pakistan_hour_range(dt.date(2026, 12, 1), from_hour, to_hour)


def test_browse_date_filter_uses_the_pakistan_day(client):
    """Regression: a 02:00 trip in Karachi is 21:00 UTC the day before, but must show under its Karachi date."""
    from test_api import add_car, register

    manager = register(client, "Manager", "m@khi.iba.edu.pk", "female", "0311 7654321")
    rider = register(client, "Rider", "r@khi.iba.edu.pk", "female", "0300 9999999")
    vehicle_id = add_car(client, manager)

    karachi_day = dt.datetime.now(PAKISTAN_TZ).date() + dt.timedelta(days=3)
    departure = dt.datetime.combine(karachi_day, dt.time(2, 0), tzinfo=PAKISTAN_TZ)
    created = client.post("/trips", headers=manager, json={
        "origin_area": "Clifton", "destination_area": "IBA City Campus",
        "departure_time": departure.astimezone(UTC).isoformat(),   # the app always sends UTC
        "seats": 3, "cost_per_person": 250,
        "gender_filter": "any", "ride_type": "own_car", "vehicle_id": vehicle_id,
    })
    assert created.status_code == 201, created.text

    on_karachi_day = client.get("/trips", params={"date": karachi_day.isoformat()}, headers=rider).json()
    day_before = client.get("/trips", params={"date": (karachi_day - dt.timedelta(days=1)).isoformat()}, headers=rider).json()
    assert len(on_karachi_day) == 1
    assert day_before == []
