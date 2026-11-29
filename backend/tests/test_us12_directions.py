"""US12 tests: trips run to campus, from campus, or between the two campuses.
Each test name says what it proves, so it can be matched to a row in the Test Cases sheet."""
from app.helpers import BETWEEN_CAMPUSES, FROM_CAMPUS, TO_CAMPUS, trip_direction
from test_api import add_car, post_trip, register
from test_extended import M, trip_body

CITY = "IBA City Campus"
MAIN = "IBA Main Campus"
RIDER = "rider@khi.iba.edu.pk"


def manager_with_car(client):
    """A registered manager and the id of their car, the starting point of most tests here."""
    manager = register(client, "Manager", M)
    return manager, add_car(client, manager)


def directions_found(client, headers, **filters):
    """Directions of the trips a search returns, sorted so the order of posting does not matter."""
    trips = client.get("/trips", params=filters, headers=headers).json()
    return sorted(trip["direction"] for trip in trips)


def routes_found(client, headers, **filters):
    """(pickup, drop-off) pairs of the trips a search returns, sorted."""
    trips = client.get("/trips", params=filters, headers=headers).json()
    return sorted((trip["origin_area"], trip["destination_area"]) for trip in trips)


# ---------- direction helper ----------

def test_direction_helper_to_and_from_campus():
    for campus in (CITY, MAIN):
        assert trip_direction("Clifton", campus) == TO_CAMPUS
        assert trip_direction(campus, "Clifton") == FROM_CAMPUS


def test_direction_helper_between_campuses():
    assert trip_direction(CITY, MAIN) == BETWEEN_CAMPUSES
    assert trip_direction(MAIN, CITY) == BETWEEN_CAMPUSES


# ---------- posting ----------

def test_post_from_campus_trip_ok(client):
    manager, car = manager_with_car(client)
    response = client.post("/trips", json=trip_body(car, origin_area=MAIN, destination_area="Gulshan-e-Iqbal"),
                           headers=manager)
    assert response.status_code == 201
    assert response.json()["direction"] == FROM_CAMPUS


def test_post_to_campus_trip_has_direction(client):
    manager, car = manager_with_car(client)
    response = client.post("/trips", json=trip_body(car, origin_area="Clifton", destination_area=CITY),
                           headers=manager)
    assert response.status_code == 201
    assert response.json()["direction"] == TO_CAMPUS


def test_post_allows_campus_to_campus_both_ways(client):
    manager, car = manager_with_car(client)
    for origin, destination in ((MAIN, CITY), (CITY, MAIN)):
        response = client.post("/trips", json=trip_body(car, origin_area=origin, destination_area=destination),
                               headers=manager)
        assert response.status_code == 201
        assert response.json()["direction"] == BETWEEN_CAMPUSES


def test_post_rejects_same_place_both_ends(client):
    manager, car = manager_with_car(client)
    same_place_pairs = ((MAIN, MAIN), ("  iba city campus ", CITY), ("clifton", " Clifton  "))
    for origin, destination in same_place_pairs:
        response = client.post("/trips", json=trip_body(car, origin_area=origin, destination_area=destination),
                               headers=manager)
        assert response.status_code == 422
        assert response.json()["detail"] == "Pickup and drop-off cannot be the same place."


def test_post_rejects_no_campus_end(client):
    manager, car = manager_with_car(client)
    response = client.post("/trips", json=trip_body(car, origin_area="Clifton", destination_area="Saddar"),
                           headers=manager)
    assert response.status_code == 422
    assert response.json()["detail"] == "Either the pickup or the drop-off must be an IBA campus."


# ---------- browsing ----------

def test_browse_direction_filter(client):
    manager, car = manager_with_car(client)
    post_trip(client, manager, car, origin="Clifton", campus=CITY)   # to campus
    post_trip(client, manager, car, origin=MAIN, campus="Saddar")    # from campus
    post_trip(client, manager, car, origin=CITY, campus=MAIN)        # between campuses
    rider = register(client, "Rider", RIDER)
    assert directions_found(client, rider, direction=TO_CAMPUS) == [TO_CAMPUS]
    assert directions_found(client, rider, direction=FROM_CAMPUS) == [FROM_CAMPUS]
    assert directions_found(client, rider, direction=BETWEEN_CAMPUSES) == [BETWEEN_CAMPUSES]
    every_direction = sorted([TO_CAMPUS, FROM_CAMPUS, BETWEEN_CAMPUSES])
    assert directions_found(client, rider) == every_direction
    assert directions_found(client, rider, direction="sideways") == every_direction   # unknown value is ignored


def test_browse_campus_filter_matches_either_end(client):
    manager, car = manager_with_car(client)
    post_trip(client, manager, car, origin="Clifton", campus=CITY)
    post_trip(client, manager, car, origin=CITY, campus="Saddar")
    post_trip(client, manager, car, origin="Malir", campus=MAIN)
    post_trip(client, manager, car, origin=MAIN, campus=CITY)
    rider = register(client, "Rider", RIDER)
    assert routes_found(client, rider, campus=CITY) == sorted(
        [("Clifton", CITY), (CITY, "Saddar"), (MAIN, CITY)])
    assert routes_found(client, rider, campus=MAIN) == sorted([("Malir", MAIN), (MAIN, CITY)])


def test_browse_area_filter_matches_non_campus_end(client):
    manager, car = manager_with_car(client)
    post_trip(client, manager, car, origin="Clifton", campus=CITY)
    post_trip(client, manager, car, origin=MAIN, campus="Clifton")
    post_trip(client, manager, car, origin="Saddar", campus=CITY)
    post_trip(client, manager, car, origin=MAIN, campus=CITY)   # no area end, never matches an area
    rider = register(client, "Rider", RIDER)
    assert routes_found(client, rider, area="clifton") == sorted([("Clifton", CITY), (MAIN, "Clifton")])
    assert routes_found(client, rider, area="main") == []


def test_browse_filters_combine(client):
    manager, car = manager_with_car(client)
    post_trip(client, manager, car, origin="Clifton", campus=CITY)
    post_trip(client, manager, car, origin=MAIN, campus="Clifton")
    rider = register(client, "Rider", RIDER)
    assert routes_found(client, rider, area="clifton", direction=FROM_CAMPUS) == [(MAIN, "Clifton")]
    assert routes_found(client, rider, area="clifton", campus=CITY) == [("Clifton", CITY)]


# ---------- editing ----------

def test_edit_trip_can_flip_direction(client):
    manager, car = manager_with_car(client)
    trip_id = post_trip(client, manager, car, origin="Clifton", campus=CITY)
    flipped = client.put(f"/trips/{trip_id}", json=trip_body(car, origin_area=CITY, destination_area="Clifton"),
                         headers=manager)
    assert flipped.status_code == 200
    body = flipped.json()
    assert body["direction"] == FROM_CAMPUS
    assert (body["origin_area"], body["destination_area"]) == (CITY, "Clifton")


def test_edit_trip_can_become_between_campuses(client):
    manager, car = manager_with_car(client)
    trip_id = post_trip(client, manager, car, origin="Clifton", campus=CITY)
    edited = client.put(f"/trips/{trip_id}", json=trip_body(car, origin_area=MAIN, destination_area=CITY),
                        headers=manager)
    assert edited.status_code == 200
    assert edited.json()["direction"] == BETWEEN_CAMPUSES


def test_edit_trip_uses_the_same_route_rules(client):
    manager, car = manager_with_car(client)
    trip_id = post_trip(client, manager, car, origin="Clifton", campus=CITY)
    edited = client.put(f"/trips/{trip_id}", json=trip_body(car, origin_area=CITY, destination_area=CITY),
                        headers=manager)
    assert edited.status_code == 422
