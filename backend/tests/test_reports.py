"""US11: reporting a user. Run from the backend folder:  python -m pytest tests/test_reports.py -v

Every test name says what it proves; each is listed against a test case ID in the Test Cases sheet."""
import pytest

from app.models import Report
from app.report_rules import MAX_NOTE_LENGTH, REPORT_REASONS
from test_api import add_car, post_trip, register
from test_ratings import add_accepted_rider, complete_trip, user_id_of

GOOD_REASON = REPORT_REASONS[0]


def send_report(client, headers, trip_id, reported_user_id, reason=GOOD_REASON, note=None):
    body = {"reported_user_id": reported_user_id, "reason": reason}
    if note is not None:
        body["note"] = note
    return client.post(f"/trips/{trip_id}/reports", json=body, headers=headers)


@pytest.fixture()
def group_trip(client):
    """An open trip with a manager and one accepted rider (nobody has to be completed to report)."""
    manager = register(client, "Manager", "manager@khi.iba.edu.pk", "female", "0311 7654321")
    trip_id = post_trip(client, manager, add_car(client, manager))
    rider, _ = add_accepted_rider(client, manager, trip_id, "rider@khi.iba.edu.pk", "Rider One")
    return {
        "trip_id": trip_id,
        "manager": manager,
        "rider": rider,
        "manager_id": user_id_of(client, manager),
        "rider_id": user_id_of(client, rider),
    }


# ---------- who can report whom ----------
def test_accepted_rider_can_report_the_manager(client, group_trip):
    answer = send_report(client, group_trip["rider"], group_trip["trip_id"], group_trip["manager_id"])
    assert answer.status_code == 201, answer.text


def test_manager_can_report_an_accepted_rider(client, group_trip):
    answer = send_report(client, group_trip["manager"], group_trip["trip_id"], group_trip["rider_id"])
    assert answer.status_code == 201, answer.text


def test_report_does_not_need_the_trip_to_be_completed(client, group_trip):
    """Unsafe behaviour can happen before the trip ends, so reporting is open from acceptance onwards."""
    assert client.get(f"/trips/{group_trip['trip_id']}", headers=group_trip["rider"]).json()["status"] != "completed"
    assert send_report(client, group_trip["rider"], group_trip["trip_id"], group_trip["manager_id"]).status_code == 201


def test_cannot_report_yourself(client, group_trip):
    answer = send_report(client, group_trip["rider"], group_trip["trip_id"], group_trip["rider_id"])
    assert answer.status_code == 422
    assert "yourself" in answer.json()["detail"]


def test_outsider_cannot_report_anyone_on_the_trip(client, group_trip):
    outsider = register(client, "Outsider", "outsider@khi.iba.edu.pk", "male", "0322 1234567")
    answer = send_report(client, outsider, group_trip["trip_id"], group_trip["manager_id"])
    assert answer.status_code == 403


def test_rider_whose_request_is_still_pending_cannot_report(client, group_trip):
    waiting = register(client, "Waiting", "waiting@khi.iba.edu.pk", "female", "0333 1234567")
    client.post(f"/trips/{group_trip['trip_id']}/requests", json={}, headers=waiting)
    answer = send_report(client, waiting, group_trip["trip_id"], group_trip["manager_id"])
    assert answer.status_code == 403


def test_cannot_report_someone_who_is_not_on_the_trip(client, group_trip):
    outsider = register(client, "Outsider", "outsider@khi.iba.edu.pk", "male", "0322 1234567")
    answer = send_report(client, group_trip["rider"], group_trip["trip_id"], user_id_of(client, outsider))
    assert answer.status_code == 422
    assert "on this trip" in answer.json()["detail"]


def test_unknown_trip_gives_not_found(client, group_trip):
    assert send_report(client, group_trip["rider"], 999999, group_trip["manager_id"]).status_code == 404


def test_report_needs_a_signed_in_user(client, group_trip):
    answer = client.post(
        f"/trips/{group_trip['trip_id']}/reports",
        json={"reported_user_id": group_trip["manager_id"], "reason": GOOD_REASON},
    )
    assert answer.status_code in (401, 403)


# ---------- the same report cannot be sent twice ----------
def test_same_report_twice_is_refused(client, group_trip):
    args = (client, group_trip["rider"], group_trip["trip_id"], group_trip["manager_id"])
    assert send_report(*args).status_code == 201
    second = send_report(*args)
    assert second.status_code == 409
    assert "already reported" in second.json()["detail"]


def test_same_pair_can_be_reported_again_on_another_trip(client, group_trip):
    """One report per reporter, user AND trip: a new trip is a new report."""
    first_trip = group_trip["trip_id"]
    assert send_report(client, group_trip["rider"], first_trip, group_trip["manager_id"]).status_code == 201
    # A rider may have only one active request, so finish the first trip before joining the second.
    complete_trip(client, group_trip["manager"], first_trip, [group_trip["rider_id"]])
    second_trip = post_trip(client, group_trip["manager"], add_car(client, group_trip["manager"]), hours=48)
    request_id = client.post(f"/trips/{second_trip}/requests", json={}, headers=group_trip["rider"]).json()["request_id"]
    client.post(f"/requests/{request_id}/accept", headers=group_trip["manager"])
    assert send_report(client, group_trip["rider"], second_trip, group_trip["manager_id"]).status_code == 201


def test_the_other_person_can_report_back(client, group_trip):
    assert send_report(client, group_trip["rider"], group_trip["trip_id"], group_trip["manager_id"]).status_code == 201
    assert send_report(client, group_trip["manager"], group_trip["trip_id"], group_trip["rider_id"]).status_code == 201


# ---------- reason and note ----------
@pytest.mark.parametrize("reason", REPORT_REASONS)
def test_every_listed_reason_is_accepted(client, group_trip, reason):
    assert send_report(client, group_trip["rider"], group_trip["trip_id"], group_trip["manager_id"], reason).status_code == 201


def test_reason_outside_the_list_is_refused(client, group_trip):
    answer = send_report(client, group_trip["rider"], group_trip["trip_id"], group_trip["manager_id"], reason="Smelly car")
    assert answer.status_code == 422
    assert "reason" in answer.json()["detail"]


def test_note_of_exactly_the_limit_is_accepted(client, group_trip):
    note = "a" * MAX_NOTE_LENGTH
    assert send_report(client, group_trip["rider"], group_trip["trip_id"], group_trip["manager_id"], note=note).status_code == 201


def test_note_over_the_limit_is_refused(client, group_trip):
    note = "a" * (MAX_NOTE_LENGTH + 1)
    answer = send_report(client, group_trip["rider"], group_trip["trip_id"], group_trip["manager_id"], note=note)
    assert answer.status_code == 422
    assert "characters" in answer.json()["detail"]


# ---------- what is saved, and what is kept private ----------
def test_report_is_saved_with_every_field(client, db_session, group_trip):
    send_report(client, group_trip["rider"], group_trip["trip_id"], group_trip["manager_id"], "Did not turn up", "  Waited 20 minutes  ")
    saved = db_session.query(Report).one()
    assert saved.trip_id == group_trip["trip_id"]
    assert saved.reporter_id == group_trip["rider_id"]
    assert saved.reported_id == group_trip["manager_id"]
    assert saved.reason == "Did not turn up"
    assert saved.note == "Waited 20 minutes"  # spaces around the note are trimmed
    assert saved.created_at is not None


def test_blank_note_is_saved_as_no_note(client, db_session, group_trip):
    send_report(client, group_trip["rider"], group_trip["trip_id"], group_trip["manager_id"], note="   ")
    assert db_session.query(Report).one().note is None


def test_reported_person_cannot_see_who_reported_them(client, group_trip):
    """The reply to the reporter and everything the reported person can read must not point to the reporter's report."""
    answer = send_report(client, group_trip["rider"], group_trip["trip_id"], group_trip["manager_id"], note="secret note")
    assert set(answer.json()) == {"report_id", "trip_id", "reported_user_id"}
    for path in ("/me", f"/trips/{group_trip['trip_id']}", f"/trips/{group_trip['trip_id']}/riders"):
        seen_by_reported = client.get(path, headers=group_trip["manager"]).text.lower()
        assert "secret note" not in seen_by_reported
        assert "report" not in seen_by_reported


# ---------- the app and the server agree on the list ----------
def test_app_reason_list_matches_the_server_list():
    """app/lib/constants/report_reasons.dart must hold exactly the reasons the server accepts, in the same order."""
    from pathlib import Path
    import re

    dart_file = Path(__file__).resolve().parents[2] / "app" / "lib" / "constants" / "report_reasons.dart"
    list_text = re.search(r"reportReasons = \[(.*?)\];", dart_file.read_text(), re.S).group(1)
    assert re.findall(r"'([^']+)'", list_text) == REPORT_REASONS
