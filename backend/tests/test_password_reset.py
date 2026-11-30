"""US10: resetting a forgotten password with email + phone. Run from the backend folder:
    python -m pytest tests/test_password_reset.py -v

Every test name says what it proves; each is listed against a test case ID in the Test Cases sheet."""
import pytest

from app.password_reset import DETAILS_DO_NOT_MATCH, LOCK_MINUTES, MAX_WRONG_TRIES, WrongTryLimiter, phone_digits, reset_limiter
from test_api import PW

EMAIL = "forgetful@khi.iba.edu.pk"
PHONE = "0300 1111111"
NEW_PASSWORD = "BrandNew99"


@pytest.fixture(autouse=True)
def fresh_limiter():
    """Every test starts with nobody locked out."""
    reset_limiter._wrong_tries.clear()
    reset_limiter._locked_until.clear()


@pytest.fixture()
def account(client):
    answer = client.post(
        "/auth/register",
        json={"full_name": "Forgetful", "email": EMAIL, "password": PW, "gender": "female", "phone": PHONE},
    )
    assert answer.status_code == 201, answer.text


def reset(client, email=EMAIL, phone=PHONE, new_password=NEW_PASSWORD):
    return client.post("/auth/reset-password", json={"email": email, "phone": phone, "new_password": new_password})


def can_log_in(client, password):
    return client.post("/auth/login", json={"email": EMAIL, "password": password}).status_code == 200


# ---------- the happy path ----------
def test_correct_email_and_phone_set_a_new_password(client, account):
    answer = reset(client)
    assert answer.status_code == 200, answer.text
    assert can_log_in(client, NEW_PASSWORD)
    assert not can_log_in(client, PW)  # the old password stops working


def test_reset_needs_no_login_and_returns_no_private_data(client, account):
    answer = reset(client)
    assert set(answer.json()) == {"detail"}  # no token, no hash, no phone


@pytest.mark.parametrize("typed_phone", ["03001111111", "0300-1111111", "+92 300 1111111", "923001111111", " 0300 1111111 "])
def test_phone_is_accepted_in_any_common_format(client, account, typed_phone):
    assert reset(client, phone=typed_phone).status_code == 200


def test_email_is_not_case_or_space_sensitive(client, account):
    assert reset(client, email="  FORGETFUL@khi.iba.edu.pk ").status_code == 200


# ---------- wrong details ----------
def test_wrong_phone_is_refused_and_the_password_is_unchanged(client, account):
    answer = reset(client, phone="0311 9999999")
    assert answer.status_code == 400
    assert answer.json()["detail"] == DETAILS_DO_NOT_MATCH
    assert can_log_in(client, PW)


def test_unknown_email_gets_exactly_the_same_answer_as_a_wrong_phone(client, account):
    """Nobody can use the form to find out which emails have an account."""
    wrong_phone = reset(client, phone="0311 9999999")
    unknown_email = reset(client, email="nobody@khi.iba.edu.pk")
    assert (unknown_email.status_code, unknown_email.json()) == (wrong_phone.status_code, wrong_phone.json())


def test_account_without_a_phone_cannot_be_reset_this_way(client):
    client.post("/auth/register", json={"full_name": "No Phone", "email": "nophone@khi.iba.edu.pk", "password": PW, "gender": "male"})
    answer = reset(client, email="nophone@khi.iba.edu.pk", phone="")
    assert answer.status_code == 400
    assert answer.json()["detail"] == DETAILS_DO_NOT_MATCH


def test_weak_new_password_is_refused_with_the_password_rule(client, account):
    answer = reset(client, new_password="short1")
    assert answer.status_code == 422
    assert "8 characters" in answer.json()["detail"]
    assert can_log_in(client, PW)


def test_missing_fields_are_refused(client, account):
    assert client.post("/auth/reset-password", json={"email": EMAIL}).status_code == 422


# ---------- guessing is limited ----------
def test_email_is_locked_after_too_many_wrong_tries_even_for_the_right_phone(client, account):
    for _ in range(MAX_WRONG_TRIES):
        assert reset(client, phone="0311 9999999").status_code == 400
    locked = reset(client)  # the correct phone, but the email is locked now
    assert locked.status_code == 429
    assert f"{LOCK_MINUTES} minutes" in locked.json()["detail"]
    assert can_log_in(client, PW)


def test_a_lock_on_one_email_does_not_affect_another(client, account):
    client.post("/auth/register", json={"full_name": "Other", "email": "other@khi.iba.edu.pk", "password": PW, "gender": "male", "phone": "0322 5555555"})
    for _ in range(MAX_WRONG_TRIES):
        reset(client, phone="0311 9999999")
    assert reset(client, email="other@khi.iba.edu.pk", phone="0322 5555555").status_code == 200


def test_a_successful_reset_clears_the_wrong_try_count(client, account):
    for _ in range(MAX_WRONG_TRIES - 1):
        reset(client, phone="0311 9999999")
    assert reset(client).status_code == 200
    for _ in range(MAX_WRONG_TRIES - 1):  # a fresh allowance, not locked
        assert reset(client, phone="0311 9999999").status_code == 400


# ---------- the helpers ----------
def test_limiter_unlocks_after_the_lock_time():
    now = [0.0]
    limiter = WrongTryLimiter(max_tries=2, lock_minutes=15, clock=lambda: now[0])
    limiter.record_wrong_try("a@x")
    assert limiter.minutes_left("a@x") == 0
    limiter.record_wrong_try("a@x")
    assert limiter.minutes_left("a@x") == 15
    now[0] = 14 * 60
    assert limiter.minutes_left("a@x") == 1
    now[0] = 15 * 60 + 1
    assert limiter.minutes_left("a@x") == 0


@pytest.mark.parametrize("typed, expected", [("0300 1111111", "03001111111"), ("+92 300-1111111", "03001111111"), ("", ""), (None, "")])
def test_phone_digits_gives_one_local_form(typed, expected):
    assert phone_digits(typed) == expected
