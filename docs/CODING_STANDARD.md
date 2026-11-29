# FareShare Coding Standard

A short list of rules the whole team follows, so any of us can open any file and explain it in the demo.
It covers both the Flutter app (`app/`) and the FastAPI backend (`backend/`).

## 1. Names say what a thing is
- Variables and functions are full words, not shortcuts: `departureTime`, not `dt` or `t2`.
- Booleans read as a question: `isLoading`, `hasSeatsLeft`, `canRequestTrip`.
- Functions start with a verb: `loadTrips()`, `sendRequest()`, `pakistan_hour_range()`.
- Dart: `lowerCamelCase` for variables and functions, `UpperCamelCase` for classes, `snake_case.dart` for files.
- Python: `snake_case` for variables, functions and files, `UpperCamelCase` for classes, `UPPER_CASE` for constants.
- A magic number gets a named constant (`HOURS_IN_DAY = 24`), never a bare `24`.

## 2. Small functions, one job (OOP)
- A function does one thing and fits on one screen (about 25 lines). If it needs "and" to describe it, split it.
- Group data and the actions on it in a class (`ApiClient`, `AuthState`, `TripCard`). Screens only arrange widgets; they do not hold business rules.
- Rules that the whole backend shares live in `helpers.py` or a small module of their own (`pakistan_time.py`), not inside one endpoint.

## 3. Do not repeat yourself (DRY)
- If the same code appears twice, it moves into one shared function or widget and both places call it.
- Shared widgets live in `app/lib/widgets/`, shared constants in `app/lib/constants/`, shared colours and spacing in `app/lib/theme/`.
- User-facing error text is written once, in `api/friendly_error.dart`.

## 4. Comments explain why
- Every file starts with a one-line comment saying what it is for.
- Every class and public function has a `///` (Dart) or docstring (Python) saying what it does and why.
- Inside a function, comment only what is not obvious from the names (a rule, a trade-off, a surprise).
- Never leave commented-out code; Git remembers it.

## 5. Secrets stay out of code
- Passwords, JWT secrets and database URLs live in `backend/.env` (ignored by Git) or in Render's environment settings.
- `.env.example` shows the variable names with fake values only.
- The only address in the app is `apiBaseUrl` in `config.dart`; it is public.
- If a secret is ever pushed by mistake, it is rotated at once (task T4), because deleting it from Git is not enough.

## 6. Time is stored in UTC, shown in Pakistan time
- The database and API use UTC. Anything the user reads or filters by ("8 AM", "this day") is converted with `pakistan_time.py` (backend) or `pakistan_time.dart` (app).

## 7. Screens follow the design rules
- Use the shared widgets (`AppButton`, `StatusChip`, `TripProgressBar`, `EmptyState`, `ErrorMessage`, `HelpHint`, `AreaPicker`) instead of building a one-off.
- Show lists the user can pick from instead of asking them to type.
- Error messages say what went wrong and how to fix it, in plain words, with no codes.
- Costly actions (cancel a trip, report a user) ask for confirmation first.

## 8. Tests and Git
- A backend change comes with a pytest test; run `python -m pytest` from `backend/` before pushing.
- One user story per branch (`feature/usNN-short-name`), small commits with a clear message, reviewed by a teammate before merging into `main`.
