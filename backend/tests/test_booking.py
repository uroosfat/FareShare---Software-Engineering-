"""US14: booking note and fare split on InDrive group trips. Run from the backend folder:
    python -m pytest tests/test_booking.py -v

Every test name says what it proves; each is listed against a test case ID in the Test Cases sheet."""
import pytest

from test_api import add_car, future, post_trip, register
from test_ratings import add_accepted_rider, complete_trip, user_id_of

MANAGER_EMAIL = "manager@khi.iba.edu.pk"
NOTE = "Book InDrive from IBA main gate, pick Intercity, 4 seats"


def post_indrive_trip(client, manager, seats=3):
    """A group trip with no vehicle: the group books an InDrive together."""
    answer = client.post(
        "/trips",
        json={
            "origin_area": "Clifton", "destination_area": "IBA City Campus", "departure_time": future(24),
            "seats": seats, "cost_per_person": 0, "gender_filter": "any", "ride_type": "indrive_group",
        },
        headers=manager,
    )
    assert answer.status_code == 201, answer.text
    return answer.json()["trip_id"]


def set_booking(client, headers, trip_id, note=NOTE, fare=900):
    return client.put(f"/trips/{trip_id}/booking", json={"booking_note": note, "total_fare": fare}, headers=headers)


def booking_seen_by(client, headers, trip_id):
    return client.get(f"/trips/{trip_id}", headers=headers).json()["booking"]


@pytest.fixture()
def group(client):
    """A manager with an InDrive group trip and nobody accepted yet."""
    manager = register(client, "Manager", MANAGER_EMAIL, "female", "0311 7654321")
    return {"manager": manager, "trip_id": post_indrive_trip(client, manager)}


# ---------- the manager shares the note and the fare ----------
def test_manager_can_set_note_and_total_fare(client, group):
    answer = set_booking(client, group["manager"], group["trip_id"])
    assert answer.status_code == 200, answer.text
    assert answer.json()["booking"]["note"] == NOTE
    assert answer.json()["booking"]["total_fare"] == 900


def test_booking_is_empty_until_the_manager_adds_it(client, group):
    booking = booking_seen_by(client, group["manager"], group["trip_id"])
    assert booking["note"] is None and booking["total_fare"] is None and booking["fare_share_per_person"] is None


def test_note_of_exactly_the_limit_is_accepted_and_one_more_is_refused(client, group):
    assert set_booking(client, group["manager"], group["trip_id"], note="a" * 200).status_code == 200
    too_long = set_booking(client, group["manager"], group["trip_id"], note="a" * 201)
    assert too_long.status_code == 422
    assert "200 characters" in too_long.json()["detail"]


@pytest.mark.parametrize("bad_fare", [0, -50, 1_000_000])
def test_fare_must_be_above_zero_and_within_the_limit(client, group, bad_fare):
    answer = set_booking(client, group["manager"], group["trip_id"], fare=bad_fare)
    assert answer.status_code == 422
    assert "fare" in answer.json()["detail"].lower()


def test_empty_note_and_missing_fare_clear_the_values(client, group):
    set_booking(client, group["manager"], group["trip_id"])
    cleared = set_booking(client, group["manager"], group["trip_id"], note="   ", fare=None)
    assert cleared.status_code == 200
    assert cleared.json()["booking"]["note"] is None
    assert cleared.json()["booking"]["total_fare"] is None


# ---------- each person's share ----------
def test_share_is_the_fare_divided_by_everyone_riding_including_the_manager(client, group):
    set_booking(client, group["manager"], group["trip_id"], fare=900)
    assert booking_seen_by(client, group["manager"], group["trip_id"])["fare_share_per_person"] == 900  # manager alone
    add_accepted_rider(client, group["manager"], group["trip_id"], "rider@khi.iba.edu.pk", "Rider One")
    assert booking_seen_by(client, group["manager"], group["trip_id"])["fare_share_per_person"] == 450  # 2 people
    add_accepted_rider(client, group["manager"], group["trip_id"], "rider2@khi.iba.edu.pk", "Rider Two")
    booking = booking_seen_by(client, group["manager"], group["trip_id"])
    assert booking["people_count"] == 3
    assert booking["fare_share_per_person"] == 300


def test_share_is_rounded_to_two_decimals(client, group):
    set_booking(client, group["manager"], group["trip_id"], fare=100)
    add_accepted_rider(client, group["manager"], group["trip_id"], "rider@khi.iba.edu.pk")
    add_accepted_rider(client, group["manager"], group["trip_id"], "rider2@khi.iba.edu.pk")
    assert booking_seen_by(client, group["manager"], group["trip_id"])["fare_share_per_person"] == 33.33


# ---------- who sees it ----------
def test_accepted_rider_sees_the_note_and_the_share(client, group):
    set_booking(client, group["manager"], group["trip_id"], fare=600)
    rider, _ = add_accepted_rider(client, group["manager"], group["trip_id"], "rider@khi.iba.edu.pk")
    booking = booking_seen_by(client, rider, group["trip_id"])
    assert booking["note"] == NOTE
    assert booking["fare_share_per_person"] == 300


def test_pending_rider_and_outsiders_do_not_see_the_booking(client, group):
    set_booking(client, group["manager"], group["trip_id"])
    waiting = register(client, "Waiting", "waiting@khi.iba.edu.pk", "female", "0333 1234567")
    client.post(f"/trips/{group['trip_id']}/requests", json={}, headers=waiting)
    outsider = register(client, "Outsider", "outsider@khi.iba.edu.pk", "male", "0322 1234567")
    assert booking_seen_by(client, waiting, group["trip_id"]) is None
    assert booking_seen_by(client, outsider, group["trip_id"]) is None


def test_trip_list_never_shows_the_booking_to_other_people(client, group):
    set_booking(client, group["manager"], group["trip_id"])
    outsider = register(client, "Outsider", "outsider@khi.iba.edu.pk", "male", "0322 1234567")
    listed = client.get("/trips", headers=outsider).json()
    assert listed, "the trip should be listed"
    assert all(trip["booking"] is None for trip in listed)
    assert NOTE not in client.get("/trips", headers=outsider).text


# ---------- who can change it ----------
def test_accepted_rider_cannot_change_the_booking(client, group):
    rider, _ = add_accepted_rider(client, group["manager"], group["trip_id"], "rider@khi.iba.edu.pk")
    assert set_booking(client, rider, group["trip_id"]).status_code == 403


def test_unknown_trip_gives_not_found(client, group):
    assert set_booking(client, group["manager"], 999999).status_code == 404


def test_changing_the_booking_needs_a_signed_in_user(client, group):
    answer = client.put(f"/trips/{group['trip_id']}/booking", json={"booking_note": NOTE, "total_fare": 900})
    assert answer.status_code in (401, 403)


# ---------- own-car trips are not affected ----------
def test_own_car_trip_cannot_have_a_booking_and_shows_none(client):
    manager = register(client, "Car Manager", MANAGER_EMAIL, "female", "0311 7654321")
    trip_id = post_trip(client, manager, add_car(client, manager))
    refused = set_booking(client, manager, trip_id)
    assert refused.status_code == 409
    assert "InDrive" in refused.json()["detail"]
    assert booking_seen_by(client, manager, trip_id) is None


# ---------- editable until completed ----------
def test_booking_can_be_edited_again_while_the_trip_is_open_and_confirmed(client, group):
    rider, _ = add_accepted_rider(client, group["manager"], group["trip_id"], "rider@khi.iba.edu.pk")
    set_booking(client, group["manager"], group["trip_id"], note="First note", fare=500)
    client.post(f"/trips/{group['trip_id']}/confirm", json={"pickup_point": "Gate 2"}, headers=group["manager"])
    again = set_booking(client, group["manager"], group["trip_id"], note="Second note", fare=700)
    assert again.status_code == 200
    assert booking_seen_by(client, rider, group["trip_id"])["note"] == "Second note"


def test_booking_cannot_be_changed_after_the_trip_is_completed(client, group):
    rider, _ = add_accepted_rider(client, group["manager"], group["trip_id"], "rider@khi.iba.edu.pk")
    set_booking(client, group["manager"], group["trip_id"])
    complete_trip(client, group["manager"], group["trip_id"], [user_id_of(client, rider)])
    late = set_booking(client, group["manager"], group["trip_id"], note="Too late")
    assert late.status_code == 409
    assert "completed" in late.json()["detail"]
    assert booking_seen_by(client, group["manager"], group["trip_id"])["note"] == NOTE  # unchanged


def test_booking_cannot_be_changed_on_a_cancelled_trip(client, group):
    client.post(f"/trips/{group['trip_id']}/cancel", headers=group["manager"])
    assert set_booking(client, group["manager"], group["trip_id"]).status_code == 409


# ---------- the app records the split, it never takes payment ----------
def test_no_payment_information_is_stored_or_returned(client, group):
    booking = set_booking(client, group["manager"], group["trip_id"]).json()["booking"]
    assert set(booking) == {"note", "total_fare", "people_count", "fare_share_per_person"}


# ---------- the app and the server agree on the limit ----------
def test_app_note_limit_matches_the_server_limit():
    """app/lib/widgets/booking_card.dart must use the same note limit as the server."""
    import re
    from pathlib import Path

    from app.booking_rules import MAX_NOTE_LENGTH

    dart_file = Path(__file__).resolve().parents[2] / "app" / "lib" / "widgets" / "booking_card.dart"
    app_limit = int(re.search(r"maxBookingNoteLength = (\d+);", dart_file.read_text()).group(1))
    assert app_limit == MAX_NOTE_LENGTH
