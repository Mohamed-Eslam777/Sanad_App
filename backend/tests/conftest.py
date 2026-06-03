"""
conftest.py — shared pytest fixtures for the Sanad backend test suite.

Strategy
--------
The auth/help-request routes use ``Session(engine)`` directly (not
``Depends(get_session)``), so overriding the FastAPI dependency is not
sufficient.  Instead we:

1. Create a per-test in-memory SQLite engine with ``StaticPool`` so every
   operation shares the same connection (required for SQLite in-memory).
2. Patch ``app.database.engine`` AND every route-level ``Session`` import so
   they all use the test engine.
3. Patch ``app.routes.auth.validate_and_save_image`` so file-upload tests
   don't need real disk I/O.
4. Disable the SlowAPI rate-limiter so tests aren't throttled.
"""

import io
import pytest
from fastapi.testclient import TestClient
from sqlmodel import SQLModel, create_engine, Session
from sqlalchemy.pool import StaticPool
from unittest.mock import patch, AsyncMock

# ---------------------------------------------------------------------------
# Rate-limiter reset (autouse)
# ---------------------------------------------------------------------------

@pytest.fixture(autouse=True)
def reset_rate_limiter():
    """Reset SlowAPI in-memory rate limit counters before every test.

    SlowAPI's MemoryStorage persists across test functions within the same
    process.  Without this reset, tests that share an endpoint protected by
    e.g. ``@limiter.limit("3/minute")`` accumulate hits across the suite and
    trigger spurious HTTP 429 responses starting from the 4th call.
    """
    from app.limiter import limiter
    limiter._storage.reset()
    yield


# ---------------------------------------------------------------------------
# Test database
# ---------------------------------------------------------------------------

TEST_DATABASE_URL = "sqlite://"  # in-memory


def _make_engine():
    return create_engine(
        TEST_DATABASE_URL,
        connect_args={"check_same_thread": False},
        poolclass=StaticPool,
    )


# ---------------------------------------------------------------------------
# Core client fixture
# ---------------------------------------------------------------------------

@pytest.fixture(name="client", scope="function")
def client_fixture():
    """
    Provides a fresh ``TestClient`` backed by an isolated SQLite in-memory
    database for each test function.
    """
    engine = _make_engine()
    SQLModel.metadata.create_all(engine)

    def _get_test_session():
        with Session(engine) as session:
            yield session

    # Fake image saver so register() doesn't need real files on disk.
    async def _fake_save_image(file, prefix: str) -> str:
        return f"uploads/fake_{prefix}.jpg"

    from main import app
    from app.database import get_session
    from app.security import get_current_user

    app.dependency_overrides[get_session] = _get_test_session

    patches = [
        # Make every Session(engine) call inside routes use our test engine
        patch("app.database.engine", engine),
        patch("app.routes.auth.engine", engine),
        patch("app.routes.help_requests.engine", engine),
        patch("app.routes.admin.engine", engine),
        patch("app.routes.reports.engine", engine, create=True),
        # Skip real disk I/O for image uploads
        patch(
            "app.routes.auth.validate_and_save_image",
            side_effect=_fake_save_image,
        ),
        # Disable rate limiting (SlowAPI checks redis/memory counters)
        patch("app.limiter.limiter.limit", return_value=lambda f: f),
    ]

    started = []
    for p in patches:
        started.append(p.start())

    with TestClient(app, raise_server_exceptions=True) as c:
        yield c

    for p in patches:
        p.stop()

    app.dependency_overrides.clear()
    SQLModel.metadata.drop_all(engine)


# ---------------------------------------------------------------------------
# Reusable user-registration helper
# ---------------------------------------------------------------------------

def _register_user(client: TestClient, *, email: str, password: str, role: str = "needy") -> dict:
    """Register a user and return the JSON response body."""
    fake_image = io.BytesIO(b"fakeimagebytes")
    response = client.post(
        "/register/",
        data={
            "name": "Test User",
            "email": email,
            "password": password,
            "role": role,
            "phone": "01012345678",
            "age": "25",
            "gender": "male",
            "disability_type": "",
        },
        files={
            "id_card": ("id.jpg", fake_image, "image/jpeg"),
            "selfie": ("selfie.jpg", fake_image, "image/jpeg"),
        },
    )
    return response


# ---------------------------------------------------------------------------
# auth_headers fixture — registers + logs in a needy user
# ---------------------------------------------------------------------------

@pytest.fixture(name="auth_headers", scope="function")
def auth_headers_fixture(client: TestClient) -> dict:
    """
    Register and log in a test user, returning an Authorization header dict
    suitable for use in subsequent requests::

        response = client.get("/help-requests/active", headers=auth_headers)
    """
    email = "fixture_user@test.com"
    password = "SecurePass123!"

    reg = _register_user(client, email=email, password=password, role="needy")
    assert reg.status_code == 200, f"Fixture registration failed: {reg.text}"

    login = client.post("/login/", data={"email": email, "password": password})
    assert login.status_code == 200, f"Fixture login failed: {login.text}"

    token = login.json()["access_token"]
    return {"Authorization": f"Bearer {token}"}


# ---------------------------------------------------------------------------
# volunteer_auth_headers fixture — registers + logs in a volunteer user
# ---------------------------------------------------------------------------

@pytest.fixture(name="volunteer_headers", scope="function")
def volunteer_headers_fixture(client: TestClient) -> dict:
    """Same as auth_headers but for a volunteer account."""
    email = "volunteer_fixture@test.com"
    password = "SecurePass123!"

    reg = _register_user(client, email=email, password=password, role="volunteer")
    assert reg.status_code == 200, f"Volunteer fixture registration failed: {reg.text}"

    login = client.post("/login/", data={"email": email, "password": password})
    assert login.status_code == 200, f"Volunteer fixture login failed: {login.text}"

    token = login.json()["access_token"]
    return {"Authorization": f"Bearer {token}"}
