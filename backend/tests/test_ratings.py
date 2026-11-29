"""US19: rating trip companions. Run from the backend folder:  python -m pytest tests/test_ratings.py -v

Every test name says what it proves; each is listed against a test case ID in the Test Cases sheet."""
from types import SimpleNamespace

import pytest

from app.helpers import rating_summary
from test_api import add_car, post_trip, register

MANAGER_EMAIL = "manager@khi.iba.edu.pk"
RIDER_EMAIL = "rider@khi.iba.edu.pk"
SECOND_RIDER_EMAIL = "rider2@khi.iba.edu.pk"


# ---------- helpers that build a trip step by step, the way the real app does ----------
def add_accepted_rider(client, manager, trip_id, email, name="Rider"):
    """A rider requests the trip and the manager accepts. Returns (rider headers, request id)."""
    rider = register(client, name, email, "female", "0300 9999999")
    request_id = client.post(f"/trips/{trip_id}/requests", json={}, headers=rider).json()["request_id"]
    assert client.post(f"/requests/{request_id}/accept", headers=manager).status_code == 200
    return rider, request_id


def user_id_of(client, headers):
    return client.get("/me", headers=headers).json()["user_id"]


def complete_trip(client, manager, trip_id, rider_ids):
    """Confirm the pickup and mark the trip completed with the given riders ticked."""
    assert client.post(f"/trips/{trip_id}/confirm", json={"pickup_point": "Gate 2"}, headers=manager).status_code == 200
    done = client.post(f"/trips/{trip_id}/complete", json={"rider_ids": rider_ids}, headers=manager)
    assert done.status_code == 200, done.text


def rider_answers(client, rider, request_id, travelled):
    answer = client.post(f"/requests/{request_id}/confirm-travel", json={"travelled": travelled}, headers=rider)
    assert answer.status_code == 200, answer.text


def give_stars(client, headers, trip_id, rated_user_id, stars):
    return client.post(f"/trips/{trip_id}/ratings", json={"rated_user_id": rated_user_id, "stars": stars}, headers=headers)


@pytest.fixture()
def finished_trip(client):
    """A completed trip with a manager and two riders who both confirmed they travelled."""
    manager = register(client, "Manager", MANAGER_EMAIL, "female", "0311 7654321")
    trip_id = post_trip(client, manager, add_car(client, manager))
    rider, rider_request = add_accepted_rider(client, manager, trip_id, RIDER_EMAIL, "Rider One")
    rider_two, rider_two_request = add_accepted_rider(client, manager, trip_id, SECOND_RIDER_EMAIL, "Rider Two")
    ids = {"manager": user_id_of(client, manager), "rider": user_id_of(client, rider), "rider_two": user_id_of(client, rider_two)}
    complete_trip(client, manager, trip_id, [ids["rider"], ids["rider_two"]])
    rider_answers(client, rider, rider_request, True)
    rider_answers(client, rider_two, rider_two_request, True)
    return {"trip_id": trip_id, "manager": manager, "rider": rider, "rider_two": rider_two, "ids": ids}


# ---------- who can be rated ----------
def test_rider_can_rate_the_manager_and_the_other_rider(client, finished_trip):
    people = client.get(f"/trips/{finished_trip['trip_id']}/ratings/pending", headers=finished_trip["rider"]).json()
    assert {p["user_id"] for p in people} == {finished_trip["ids"]["manager"], finished_trip["ids"]["rider_two"]}


def test_manager_can_rate_every_rider_who_travelled(client, finished_trip):
    people = client.get(f"/trips/{finished_trip['trip_id']}/ratings/pending", headers=finished_trip["manager"]).json()
    assert {p["user_id"] for p in people} == {finished_trip["ids"]["rider"], finished_trip["ids"]["rider_two"]}


def test_nobody_can_be_rated_before_the_trip_is_completed(client):
    manager = register(client, "Manager", MANAGER_EMAIL, "female", "0311 7654321")
    trip_id = post_trip(client, manager, add_car(client, manager))
    rider, _ = add_accepted_rider(client, manager, trip_id, RIDER_EMAIL)
    assert client.get(f"/trips/{trip_id}/ratings/pending", headers=rider).json() == []
    attempt = give_stars(client, rider, trip_id, user_id_of(client, manager), 5)
    assert attempt.status_code == 409
    assert "after the trip is completed" in attempt.json()["detail"]


def test_a_rider_who_said_they_did_not_travel_cannot_rate_or_be_rated(client):
    manager = register(client, "Manager", MANAGER_EMAIL, "female", "0311 7654321")
    trip_id = post_trip(client, manager, add_car(client, manager))
    rider, rider_request = add_accepted_rider(client, manager, trip_id, RIDER_EMAIL)
    rider_id = user_id_of(client, rider)
    complete_trip(client, manager, trip_id, [rider_id])
    rider_answers(client, rider, rider_request, False)
    assert give_stars(client, rider, trip_id, user_id_of(client, manager), 4).status_code == 403
    assert give_stars(client, manager, trip_id, rider_id, 4).status_code == 422


def test_a_rider_the_manager_did_not_tick_cannot_rate(client):
    manager = register(client, "Manager", MANAGER_EMAIL, "female", "0311 7654321")
    trip_id = post_trip(client, manager, add_car(client, manager))
    rider, _ = add_accepted_rider(client, manager, trip_id, RIDER_EMAIL)
    complete_trip(client, manager, trip_id, [])        # nobody ticked
    assert give_stars(client, rider, trip_id, user_id_of(client, manager), 5).status_code == 403


def test_a_stranger_who_was_not_on_the_trip_cannot_rate(client, finished_trip):
    stranger = register(client, "Stranger", "stranger@khi.iba.edu.pk", "male", "0300 5555555")
    attempt = give_stars(client, stranger, finished_trip["trip_id"], finished_trip["ids"]["manager"], 5)
    assert attempt.status_code == 403
    assert client.get(f"/trips/{finished_trip['trip_id']}/ratings/pending", headers=stranger).json() == []


def test_a_rider_who_has_not_answered_yet_is_not_ratable(client):
    manager = register(client, "Manager", MANAGER_EMAIL, "female", "0311 7654321")
    trip_id = post_trip(client, manager, add_car(client, manager))
    rider, _ = add_accepted_rider(client, manager, trip_id, RIDER_EMAIL)
    complete_trip(client, manager, trip_id, [user_id_of(client, rider)])   # the rider has not confirmed yet
    assert client.get(f"/trips/{trip_id}/ratings/pending", headers=manager).json() == []


# ---------- the rating rules ----------
def test_rating_is_saved(client, finished_trip):
    saved = give_stars(client, finished_trip["rider"], finished_trip["trip_id"], finished_trip["ids"]["manager"], 5)
    assert saved.status_code == 201
    assert saved.json()["stars"] == 5 and saved.json()["rated_user_id"] == finished_trip["ids"]["manager"]


def test_cannot_rate_yourself(client, finished_trip):
    attempt = give_stars(client, finished_trip["rider"], finished_trip["trip_id"], finished_trip["ids"]["rider"], 5)
    assert attempt.status_code == 422
    assert "yourself" in attempt.json()["detail"]


def test_cannot_rate_the_same_person_twice_on_one_trip(client, finished_trip):
    give_stars(client, finished_trip["rider"], finished_trip["trip_id"], finished_trip["ids"]["manager"], 5)
    again = give_stars(client, finished_trip["rider"], finished_trip["trip_id"], finished_trip["ids"]["manager"], 1)
    assert again.status_code == 409
    assert "already rated" in again.json()["detail"]


@pytest.mark.parametrize("bad_stars", [0, 6, -1, 100])
def test_stars_must_be_between_one_and_five(client, finished_trip, bad_stars):
    attempt = give_stars(client, finished_trip["rider"], finished_trip["trip_id"], finished_trip["ids"]["manager"], bad_stars)
    assert attempt.status_code == 422
    assert "between 1 and 5" in attempt.json()["detail"]


@pytest.mark.parametrize("good_stars", [1, 5])
def test_the_lowest_and_highest_stars_are_accepted(client, finished_trip, good_stars):
    saved = give_stars(client, finished_trip["rider"], finished_trip["trip_id"], finished_trip["ids"]["manager"], good_stars)
    assert saved.status_code == 201


def test_cannot_rate_someone_who_is_not_on_the_trip(client, finished_trip):
    outsider = register(client, "Outsider", "outsider@khi.iba.edu.pk", "male", "0300 4444444")
    attempt = give_stars(client, finished_trip["rider"], finished_trip["trip_id"], user_id_of(client, outsider), 3)
    assert attempt.status_code == 422


def test_rating_an_unknown_trip_is_not_found(client, finished_trip):
    assert give_stars(client, finished_trip["rider"], 99999, finished_trip["ids"]["manager"], 5).status_code == 404


def test_login_is_required(client, finished_trip):
    assert client.get(f"/trips/{finished_trip['trip_id']}/ratings/pending").status_code in (401, 403)


# ---------- pending list shrinks as people are rated ----------
def test_rated_person_leaves_the_pending_list(client, finished_trip):
    give_stars(client, finished_trip["rider"], finished_trip["trip_id"], finished_trip["ids"]["manager"], 4)
    people = client.get(f"/trips/{finished_trip['trip_id']}/ratings/pending", headers=finished_trip["rider"]).json()
    assert [p["user_id"] for p in people] == [finished_trip["ids"]["rider_two"]]


def test_trips_with_people_to_rate_drops_off_when_everyone_is_rated(client, finished_trip):
    pending = client.get("/ratings/pending", headers=finished_trip["rider"]).json()
    assert pending == [{"trip_id": finished_trip["trip_id"], "people_to_rate": 2}]
    give_stars(client, finished_trip["rider"], finished_trip["trip_id"], finished_trip["ids"]["manager"], 4)
    give_stars(client, finished_trip["rider"], finished_trip["trip_id"], finished_trip["ids"]["rider_two"], 5)
    assert client.get("/ratings/pending", headers=finished_trip["rider"]).json() == []


# ---------- the average everyone sees ----------
def test_new_user_has_no_rating_yet(client, finished_trip):
    me = client.get("/me", headers=finished_trip["manager"]).json()
    assert me["rating_average"] is None and me["rating_count"] == 0


def test_average_and_count_of_two_ratings(client, finished_trip):
    manager_id = finished_trip["ids"]["manager"]
    give_stars(client, finished_trip["rider"], finished_trip["trip_id"], manager_id, 5)
    give_stars(client, finished_trip["rider_two"], finished_trip["trip_id"], manager_id, 4)
    me = client.get("/me", headers=finished_trip["manager"]).json()
    assert me["rating_average"] == 4.5 and me["rating_count"] == 2


def test_average_is_rounded_to_one_decimal():
    """5 + 4 + 4 = 13, and 13 / 3 = 4.333..., which is shown as 4.3."""
    person = SimpleNamespace(ratings_received=[SimpleNamespace(stars=stars) for stars in (5, 4, 4)])
    assert rating_summary(person) == (4.3, 3)


def test_summary_of_a_person_with_no_ratings():
    assert rating_summary(SimpleNamespace(ratings_received=[])) == (None, 0)


def test_rating_shows_on_other_people_screens_but_phone_stays_private(client, finished_trip):
    give_stars(client, finished_trip["rider"], finished_trip["trip_id"], finished_trip["ids"]["manager"], 5)
    trip = client.get(f"/trips/{finished_trip['trip_id']}", headers=finished_trip["rider_two"]).json()
    assert trip["manager"]["rating_average"] == 5.0 and trip["manager"]["rating_count"] == 1
    assert "0311 7654321" not in str(trip)
