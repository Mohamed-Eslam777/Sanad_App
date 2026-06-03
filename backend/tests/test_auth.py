"""
test_auth.py — tests for user registration, login, and forgot-password.

Endpoints under test
--------------------
POST /register/          — create a new user account
POST /login/             — authenticate and receive a JWT
POST /auth/forgot-password — initiate password reset flow

Notes
-----
- All tests receive a fresh ``client`` fixture (isolated in-memory SQLite DB).
- File uploads are intercepted by the ``validate_and_save_image`` patch in
  conftest.py, so no real files are written to disk.
- The rate-limiter is disabled via the conftest patch.
"""

import io
import pytest
from fastapi.testclient import TestClient

# Imported from conftest automatically by pytest
# - client (TestClient)
# - _register_user helper


# ---------------------------------------------------------------------------
# Helpers local to this module
# ---------------------------------------------------------------------------

def _make_files():
    """Return a fresh multipart files dict for registration calls."""
    buf = io.BytesIO(b"fakeimagebytes")
    return {
        "id_card": ("id.jpg", buf, "image/jpeg"),
        "selfie": ("selfie.jpg", buf, "image/jpeg"),
    }


def _make_form(
    *,
    email: str = "test@example.com",
    password: str = "StrongPass99!",
    phone: str = "01099887766",
    role: str = "needy",
) -> dict:
    return {
        "name": "Ahmed Test",
        "email": email,
        "password": password,
        "role": role,
        "phone": phone,
        "age": "28",
        "gender": "male",
        "disability_type": "",
    }


# ---------------------------------------------------------------------------
# Registration tests
# ---------------------------------------------------------------------------

class TestRegister:
    def test_register_success(self, client: TestClient):
        """A valid registration should return HTTP 200 and include 'user_id'."""
        response = client.post(
            "/register/",
            data=_make_form(),
            files=_make_files(),
        )
        assert response.status_code == 200
        body = response.json()
        assert "user_id" in body, f"Expected 'user_id' in response, got: {body}"
        assert body["user_id"] is not None

    def test_register_duplicate_email(self, client: TestClient):
        """Registering the same email twice should return HTTP 400."""
        form = _make_form(email="duplicate@example.com")

        first = client.post("/register/", data=form, files=_make_files())
        assert first.status_code == 200, f"First registration failed: {first.text}"

        second = client.post("/register/", data=form, files=_make_files())
        assert second.status_code == 400, (
            f"Expected 400 on duplicate email, got {second.status_code}: {second.text}"
        )

    def test_register_missing_required_field(self, client: TestClient):
        """Omitting a required form field should return HTTP 422 (validation error)."""
        incomplete_form = {
            "email": "missing@example.com",
            # 'name', 'password', 'role', etc. are intentionally omitted
        }
        response = client.post("/register/", data=incomplete_form, files=_make_files())
        assert response.status_code == 422


# ---------------------------------------------------------------------------
# Login tests
# ---------------------------------------------------------------------------

class TestLogin:
    def test_login_success(self, client: TestClient):
        """Register then login — response should contain 'access_token'."""
        email = "loginok@example.com"
        password = "MyPass123!"

        reg = client.post(
            "/register/",
            data=_make_form(email=email, password=password),
            files=_make_files(),
        )
        assert reg.status_code == 200, f"Registration step failed: {reg.text}"

        login = client.post("/login/", data={"email": email, "password": password})
        assert login.status_code == 200, f"Login failed: {login.text}"
        body = login.json()
        assert "access_token" in body, f"Expected 'access_token' in response, got: {body}"
        assert body["access_token"]  # non-empty string
        assert body.get("token_type") == "bearer"

    def test_login_wrong_password(self, client: TestClient):
        """Login with an incorrect password should return HTTP 400."""
        email = "wrongpass@example.com"
        password = "CorrectPass99!"

        reg = client.post(
            "/register/",
            data=_make_form(email=email, password=password),
            files=_make_files(),
        )
        assert reg.status_code == 200, f"Registration step failed: {reg.text}"

        login = client.post("/login/", data={"email": email, "password": "WrongPassword!"})
        # The route raises HTTPException(400) for wrong credentials
        assert login.status_code == 400, (
            f"Expected 400 for wrong password, got {login.status_code}: {login.text}"
        )

    def test_login_nonexistent_email(self, client: TestClient):
        """Login with an email that was never registered should return HTTP 400."""
        response = client.post(
            "/login/",
            data={"email": "nobody@nowhere.com", "password": "AnyPass123!"},
        )
        assert response.status_code == 400

    def test_login_returns_user_info(self, client: TestClient):
        """Login response body includes user_id, name, and role."""
        email = "userinfo@example.com"
        password = "InfoPass99!"

        client.post(
            "/register/",
            data=_make_form(email=email, password=password, role="volunteer"),
            files=_make_files(),
        )

        login = client.post("/login/", data={"email": email, "password": password})
        assert login.status_code == 200
        body = login.json()
        assert "user_id" in body
        assert "name" in body
        assert body["role"] == "volunteer"


# ---------------------------------------------------------------------------
# Forgot-password tests
# ---------------------------------------------------------------------------

class TestForgotPassword:
    def test_forgot_password_invalid_phone(self, client: TestClient):
        """
        Submitting an unregistered phone number should return HTTP 404.
        The phone passes format validation (starts with 01, 11 digits) but
        is not found in the DB.
        """
        response = client.post(
            "/auth/forgot-password",
            data={"phone_number": "01000000000"},  # valid format, not registered
        )
        assert response.status_code == 404, (
            f"Expected 404 for unregistered phone, got {response.status_code}: {response.text}"
        )

    def test_forgot_password_invalid_format(self, client: TestClient):
        """A phone number with wrong format should fail validation (422)."""
        response = client.post(
            "/auth/forgot-password",
            data={"phone_number": "12345"},  # too short, wrong prefix
        )
        # validate_phone_or_raise raises HTTPException(400), not 422
        assert response.status_code in (400, 422), (
            f"Expected 400 or 422 for invalid phone format, got {response.status_code}"
        )
