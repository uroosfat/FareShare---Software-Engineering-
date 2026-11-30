"""US16 tests: the trip History list (completed and cancelled trips, newest first, with my role).
Each test name says what it proves, so it can be matched to a row in the Test Cases sheet."""
from test_api import add_car, post_trip, register, setup_trip
from test_extended import M, accepted_rider, rider_with_request, user_id


def history(client, headers):
    return client.get("/trips/history", headers=headers).json()


def complete(client, manager, trip_id, rider_ids=()):
    """Takes a trip through confirm pickup and complete, the only way a trip becomes completed.
    Confirming needs at least one accepted rider, so the caller accepts one first."""
    assert client.post(f"/trips/{trip_id}/confirm", json={"pickup_point": "Gate 2"}, headers=manager).status_code == 200
    assert client.post(f"/trips/{trip_id}/complete", json={"rider_ids": list(rider_ids)},
                       headers=manager).status_code == 200


def cancel(client, manager, trip_id):
    assert client.post(f"/trips/{trip_id}/cancel", headers=manager).status_code == 200


def test_history_shows_completed_and_cancelled_trips_i_managed(client):
    manager = register(client, "Manager", M)
    car = add_car(client, manager)
    completed_trip = post_trip(client, manager, car, hours=24)
    cancelled_trip = post_trip(client, manager, car, hours=48)
    accepted_rider(client, manager, completed_trip)
    complete(client, manager, completed_trip)
    cancel(client, manager, cancelled_trip)
    entries = history(client, manager)
    assert {(entry["trip_id"], entry["status"], entry["role"]) for entry in entries} == {
        (completed_trip, "completed", "manager"), (cancelled_trip, "cancelled", "manager")}


def test_history_shows_completed_trips_i_joined_as_rider(client):
    manager, trip_id = setup_trip(client)
    rider, _ = accepted_rider(client, manager, trip_id)
    complete(client, manager, trip_id, [user_id(client, rider)])
    [entry] = history(client, rider)
    assert (entry["trip_id"], entry["status"], entry["role"]) == (trip_id, "completed", "rider")
    assert entry["origin_area"] and entry["destination_area"] and entry["departure_time"]   # route and date for the list


def test_open_and_confirmed_trips_are_not_in_history(client):
    manager = register(client, "Manager", M)
    car = add_car(client, manager)
    post_trip(client, manager, car, hours=24)                                   # stays open
    confirmed_trip = post_trip(client, manager, car, hours=48)
    accepted_rider(client, manager, confirmed_trip)
    assert client.post(f"/trips/{confirmed_trip}/confirm", json={"pickup_point": "Gate 2"},
                       headers=manager).status_code == 200
    assert history(client, manager) == []


def test_history_is_newest_first(client):
    manager = register(client, "Manager", M)
    car = add_car(client, manager)
    earlier_trip = post_trip(client, manager, car, hours=24)
    later_trip = post_trip(client, manager, car, hours=72)
    cancel(client, manager, earlier_trip)
    cancel(client, manager, later_trip)
    assert [entry["trip_id"] for entry in history(client, manager)] == [later_trip, earlier_trip]


def test_trips_i_did_not_join_are_not_in_history(client):
    manager, trip_id = setup_trip(client)
    accepted_rider(client, manager, trip_id)   # needed to confirm; a pending request is closed at confirm
    pending_rider, _ = rider_with_request(client, trip_id, email="pending@khi.iba.edu.pk")
    declined_rider, declined_request = rider_with_request(client, trip_id, email="declined@khi.iba.edu.pk")
    client.post(f"/requests/{declined_request}/decline", headers=manager)
    complete(client, manager, trip_id)
    assert history(client, pending_rider) == [] and history(client, declined_rider) == []


def test_cancelled_trip_is_shown_to_its_manager_only(client):
    # Known limit (option C): once a trip is cancelled, the database cannot tell its riders apart
    # from people who cancelled their own request, so riders do not see cancelled trips.
    manager, trip_id = setup_trip(client)
    rider, _ = accepted_rider(client, manager, trip_id)
    cancel(client, manager, trip_id)
    assert [entry["role"] for entry in history(client, manager)] == ["manager"]
    assert history(client, rider) == []


def test_history_is_empty_for_a_new_user(client):
    assert history(client, register(client, "New", "new@khi.iba.edu.pk")) == []


def test_history_needs_login(client):
    assert client.get("/trips/history").status_code == 401
