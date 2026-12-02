"""Security: every protected route refuses a missing or a bad login token.
Run from the backend folder:  python -m pytest tests/test_auth_required.py -v

The route list is read from the app itself, so a route added later is checked automatically."""
import pytest

from app.main import app

# Routes that anyone may call without logging in.
PUBLIC_ROUTES = {
    ("GET", "/"),
    ("GET", "/health"),
    ("GET", "/health/db"),
    ("POST", "/auth/register"),
    ("POST", "/auth/login"),
    ("POST", "/auth/reset-password"),
}


def protected_routes():
    """Every (method, path) of the app that is not public, read from the app's own OpenAPI list."""
    found = []
    for path, methods in app.openapi()["paths"].items():
        for method in sorted(m.upper() for m in methods):
            if (method, path) not in PUBLIC_ROUTES:
                found.append((method, path))
    return found


def fill_ids(path):
    """/trips/{trip_id}/cancel -> /trips/1/cancel"""
    parts = [("1" if part.startswith("{") else part) for part in path.split("/")]
    return "/".join(parts)


def test_the_route_list_is_not_empty():
    # Guards the test itself: if the list came back empty, the checks below would prove nothing.
    assert len(protected_routes()) >= 25


@pytest.mark.parametrize("method,path", protected_routes())
def test_route_answers_401_without_a_token(client, method, path):
    answer = client.request(method, fill_ids(path), json={})
    assert answer.status_code == 401, f"{method} {path} answered {answer.status_code}"


@pytest.mark.parametrize("method,path", protected_routes())
def test_route_answers_401_with_a_bad_token(client, method, path):
    answer = client.request(method, fill_ids(path), json={}, headers={"Authorization": "Bearer not-a-real-token"})
    assert answer.status_code == 401, f"{method} {path} answered {answer.status_code}"
