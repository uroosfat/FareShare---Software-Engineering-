"""Sprint 1 regression: the last seat can only be given to one rider.
Run from the backend folder:  python -m pytest tests/test_last_seat.py -v"""
from app.models import Trip
from test_api import add_car, post_trip, register


def request_to_join(client, trip_id, email):
    rider = register(client, "Rider", email, "female", "0300 9999999")
    answer = client.post(f"/trips/{trip_id}/requests", json={}, headers=rider)
    assert answer.status_code == 201, answer.text
    return answer.json()["request_id"]


def test_second_accept_on_the_last_seat_is_refused(client, db_session):
    manager = register(client, "Manager", "manager@khi.iba.edu.pk", "female", "0311 7654321")
    trip_id = post_trip(client, manager, add_car(client, manager), seats=1)
    first = request_to_join(client, trip_id, "first@khi.iba.edu.pk")
    second = request_to_join(client, trip_id, "second@khi.iba.edu.pk")

    assert client.post(f"/requests/{first}/accept", headers=manager).status_code == 200
    refused = client.post(f"/requests/{second}/accept", headers=manager)

    assert refused.status_code == 409
    assert "No seats left" in refused.json()["detail"]
    # The seat count never goes below zero.
    assert db_session.get(Trip, trip_id).available_seats == 0


def test_a_seat_is_given_back_when_the_rider_leaves(client):
    manager = register(client, "Manager", "manager@khi.iba.edu.pk", "female", "0311 7654321")
    trip_id = post_trip(client, manager, add_car(client, manager), seats=1)
    first = request_to_join(client, trip_id, "first@khi.iba.edu.pk")
    second = request_to_join(client, trip_id, "second@khi.iba.edu.pk")
    client.post(f"/requests/{first}/accept", headers=manager)

    # The first rider leaves, so the second can now be accepted.
    first_rider = client.post("/auth/login", json={"email": "first@khi.iba.edu.pk", "password": "password1"}).json()["token"]
    left = client.post(f"/requests/{first}/leave", headers={"Authorization": f"Bearer {first_rider}"})
    assert left.status_code == 200, left.text
    assert client.post(f"/requests/{second}/accept", headers=manager).status_code == 200
