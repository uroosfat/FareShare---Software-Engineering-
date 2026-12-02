"""End to end: one whole trip from sign up to history, through the API only.
Run from the backend folder:  python -m pytest tests/test_full_journey.py -v

Each step uses the real routes in the order the app uses them, and checks what the next screen would show."""
from app.report_rules import REPORT_REASONS
from test_api import add_car, future, post_trip, register
from test_booking import NOTE, post_indrive_trip, set_booking
from test_ratings import user_id_of


def test_own_car_trip_from_sign_up_to_history(client):
    # 1. Two people sign up.
    manager = register(client, "Manager", "manager@khi.iba.edu.pk", "female", "0311 7654321")
    rider = register(client, "Rider", "rider@khi.iba.edu.pk", "female", "0300 9999999")
    manager_id, rider_id = user_id_of(client, manager), user_id_of(client, rider)

    # 2. The manager adds a car and posts a trip; the rider can find it on Home.
    trip_id = post_trip(client, manager, add_car(client, manager), seats=2)
    found = client.get("/trips", headers=rider).json()
    assert trip_id in [trip["trip_id"] for trip in found]

    # 3. The rider requests; the manager sees it and accepts.
    request_id = client.post(f"/trips/{trip_id}/requests", json={}, headers=rider).json()["request_id"]
    assert [r["request_id"] for r in client.get("/requests/received", headers=manager).json()] == [request_id]
    assert client.post(f"/requests/{request_id}/accept", headers=manager).status_code == 200
    assert client.get(f"/trips/{trip_id}", headers=rider).json()["available_seats"] == 1

    # 4. Pickup is confirmed and the trip is completed with the rider ticked.
    assert client.post(f"/trips/{trip_id}/confirm", json={"pickup_point": "Gate 2"}, headers=manager).status_code == 200
    done = client.post(f"/trips/{trip_id}/complete", json={"rider_ids": [rider_id]}, headers=manager)
    assert done.status_code == 200, done.text

    # 5. The rider confirms they travelled.
    travel = client.post(f"/requests/{request_id}/confirm-travel", json={"travelled": True}, headers=rider)
    assert travel.status_code == 200, travel.text

    # 6. Both rate each other.
    stars = client.post(f"/trips/{trip_id}/ratings", json={"rated_user_id": manager_id, "stars": 5}, headers=rider)
    assert stars.status_code == 201, stars.text
    stars = client.post(f"/trips/{trip_id}/ratings", json={"rated_user_id": rider_id, "stars": 4}, headers=manager)
    assert stars.status_code == 201, stars.text
    assert client.get("/ratings/pending", headers=rider).json() == []

    # 7. The rider reports the manager (reports are allowed any time for people on the trip).
    report = client.post(
        f"/trips/{trip_id}/reports",
        json={"reported_user_id": manager_id, "reason": REPORT_REASONS[0]},
        headers=rider,
    )
    assert report.status_code == 201, report.text

    # 8. The trip is in both people's history, each with the right role.
    manager_history = client.get("/trips/history", headers=manager).json()
    rider_history = client.get("/trips/history", headers=rider).json()
    assert [(t["trip_id"], t["role"]) for t in manager_history] == [(trip_id, "manager")]
    assert [(t["trip_id"], t["role"]) for t in rider_history] == [(trip_id, "rider")]


def test_indrive_group_trip_shows_the_booking_and_fare_split(client):
    manager = register(client, "Manager", "manager@khi.iba.edu.pk", "female", "0311 7654321")
    rider = register(client, "Rider", "rider@khi.iba.edu.pk", "female", "0300 9999999")
    trip_id = post_indrive_trip(client, manager, seats=3)

    request_id = client.post(f"/trips/{trip_id}/requests", json={}, headers=rider).json()["request_id"]
    client.post(f"/requests/{request_id}/accept", headers=manager)

    assert set_booking(client, manager, trip_id, NOTE, 900).status_code == 200
    booking = client.get(f"/trips/{trip_id}", headers=rider).json()["booking"]
    assert booking["note"] == NOTE
    assert booking["total_fare"] == 900
    # Fare split: the manager and one accepted rider share Rs 900.
    assert booking["people_count"] == 2
    assert booking["fare_share_per_person"] == 450
