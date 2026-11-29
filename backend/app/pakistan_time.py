"""Pakistan time helpers (T2).

The database stores every time in UTC. Students think in Pakistan time (UTC+5, no daylight
saving), so anything that means "8 AM" or "this day" must be converted here, in one place,
instead of each endpoint doing its own arithmetic.
"""
import datetime as dt

# Pakistan Standard Time is a fixed +5 hours all year, so a plain offset is enough
# (no timezone database needed on the server).
PAKISTAN_TZ = dt.timezone(dt.timedelta(hours=5), name="PKT")

HOURS_IN_DAY = 24


def to_pakistan(moment: dt.datetime) -> dt.datetime:
    """Show a moment in Pakistan time. A naive datetime is treated as UTC (as the database stores it)."""
    if moment.tzinfo is None:
        moment = moment.replace(tzinfo=dt.timezone.utc)
    return moment.astimezone(PAKISTAN_TZ)


def pakistan_hour(moment: dt.datetime) -> int:
    """The hour of the day (0-23) on a Pakistan clock, e.g. 03:00 UTC gives 8."""
    return to_pakistan(moment).hour


def pakistan_day_range(day: dt.date) -> tuple[dt.datetime, dt.datetime]:
    """The start (included) and end (excluded) of a Pakistan calendar day, as UTC moments."""
    start_local = dt.datetime.combine(day, dt.time.min, tzinfo=PAKISTAN_TZ)
    end_local = start_local + dt.timedelta(days=1)
    return start_local.astimezone(dt.timezone.utc), end_local.astimezone(dt.timezone.utc)


def check_hour_window(from_hour: int, to_hour: int) -> None:
    """Raise ValueError (in plain words) unless 0 <= from_hour < to_hour <= 24."""
    if not (0 <= from_hour < to_hour <= HOURS_IN_DAY):
        raise ValueError("Choose a start hour that is before the end hour, between 0 and 24.")


def is_within_hour_window(moment: dt.datetime, from_hour: int, to_hour: int) -> bool:
    """True when the Pakistan clock hour of [moment] is in the window; start included, end excluded.

    The window repeats every day, so 8 to 10 matches 08:00 up to 09:59 on any date.
    """
    check_hour_window(from_hour, to_hour)
    return from_hour <= pakistan_hour(moment) < to_hour


def pakistan_hour_range(day: dt.date, from_hour: int, to_hour: int) -> tuple[dt.datetime, dt.datetime]:
    """A window of whole hours on one Pakistan day, as UTC moments.

    The start hour is included and the end hour is excluded, so 8 to 10 means 08:00 up to 09:59.
    Raises ValueError for hours outside 0-24 or when the window is empty.
    """
    check_hour_window(from_hour, to_hour)
    day_start_utc, _ = pakistan_day_range(day)
    return (
        day_start_utc + dt.timedelta(hours=from_hour),
        day_start_utc + dt.timedelta(hours=to_hour),
    )
