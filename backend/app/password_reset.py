"""US10: reset a forgotten password without email.

Why no email: the demo accounts use addresses that are not real inboxes, so a person proves who they are with
two things only the account holder should know: the IBA email AND the phone number saved on the profile.
This is weaker than an emailed link. In production FareShare would send a one-time link by email instead.

To stop guessing, each email gets a small number of wrong tries and is then locked for a while.
The counter lives in memory, so a server restart clears it (acceptable for this project).
"""
import hmac
import math
import time
from typing import Callable

from fastapi import HTTPException

from app.models import User

MAX_WRONG_TRIES = 5
LOCK_MINUTES = 15

# One wording for every way the details can be wrong, so nobody can use the form to find out which emails exist.
DETAILS_DO_NOT_MATCH = "Those details do not match an account. Check your email and phone number, or ask the FareShare team for help."


def phone_digits(phone: str | None) -> str:
    """The phone number as digits only, in local form: '+92 300-1111111' and '0300 1111111' both become '03001111111'."""
    digits = "".join(character for character in (phone or "") if character.isdigit())
    if digits.startswith("92") and len(digits) == 12:
        digits = "0" + digits[2:]
    return digits


class WrongTryLimiter:
    """Counts wrong tries per key (here: the email typed) and locks the key after too many."""

    def __init__(self, max_tries: int = MAX_WRONG_TRIES, lock_minutes: int = LOCK_MINUTES,
                 clock: Callable[[], float] = time.monotonic):
        self.max_tries = max_tries
        self.lock_seconds = lock_minutes * 60
        self.clock = clock
        self._wrong_tries: dict[str, int] = {}
        self._locked_until: dict[str, float] = {}

    def minutes_left(self, key: str) -> int:
        """0 if the key is free to try, otherwise the minutes (rounded up) until it unlocks."""
        unlock_time = self._locked_until.get(key)
        if unlock_time is None:
            return 0
        seconds_left = unlock_time - self.clock()
        if seconds_left <= 0:  # the lock ran out: start fresh
            self.clear(key)
            return 0
        return math.ceil(seconds_left / 60)

    def record_wrong_try(self, key: str) -> None:
        self._wrong_tries[key] = self._wrong_tries.get(key, 0) + 1
        if self._wrong_tries[key] >= self.max_tries:
            self._locked_until[key] = self.clock() + self.lock_seconds

    def clear(self, key: str) -> None:
        self._wrong_tries.pop(key, None)
        self._locked_until.pop(key, None)


reset_limiter = WrongTryLimiter()


def phone_matches(user: User | None, typed_phone: str) -> bool:
    """True only if the account exists, has a phone saved, and it equals the typed one."""
    saved = phone_digits(user.phone) if user else ""
    typed = phone_digits(typed_phone)
    return bool(saved) and bool(typed) and hmac.compare_digest(saved, typed)


def check_may_try(email: str) -> None:
    """Refuse straight away while this email is locked."""
    minutes_left = reset_limiter.minutes_left(email)
    if minutes_left:
        raise HTTPException(429, f"Too many wrong tries. Please wait {minutes_left} minutes and try again.")


def refuse_wrong_details(email: str) -> None:
    """Count the wrong try, then answer with the one wording used for every mismatch."""
    reset_limiter.record_wrong_try(email)
    raise HTTPException(400, DETAILS_DO_NOT_MATCH)
