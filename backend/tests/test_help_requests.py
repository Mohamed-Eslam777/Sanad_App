"""
test_help_requests.py — tests for the help-request endpoints.

Endpoints under test
--------------------
POST /help-requests/       — create a new help request (needy users only)
GET  /help-requests/active — list pending requests (authenticated)

Notes
-----
- ``client`` fixture provides an isolated in-memory SQLite DB per test.
- ``auth_headers`` fixture registers + logs in a **needy** user; its JWT is
  passed as the Authorization header.
- ``volunteer_headers`` fixture registers + logs in a **volunteer** user.
- The routes use ``Session(engine)`` directly, so conftest patches
  ``app.routes.help_requests.engine`` to point at the test engine.
"""

import pytest
from fastapi.testclient import TestClient


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

_VALID_REQUEST_FORM = {
    "request_type": "medical",
    "description": "Need help getting to the hospital",
    "location": "Cairo, Egypt",
    "latitude": "30.0444",
    "longitude": "31.2357",
}


# ---------------------------------------------------------------------------
# Help request creation
# ---------------------------------------------------------------------------

class TestCreateHelpRequest:
    def test_create_help_request_success(self, client: TestClient, auth_headers: dict):
        """
        An authenticated needy user should be able to create a help request.
        Response must be HTTP 200 and contain 'request_id'.
        """
        response = client.post(
            "/help-requests/",
            data=_VALID_REQUEST_FORM,
            headers=auth_headers,
        )
        assert response.status_code == 200, (
            f"Expected 200, got {response.status_code}: {response.text}"
        )
        body = response.json()
        assert "request_id" in body, f"Expected 'request_id' in response, got: {body}"
        assert isinstance(body["request_id"], int)
        assert body["request_id"] > 0

    def test_create_help_request_unauthenticated(self, client: TestClient):
        """
        Posting without an Authorization header should return HTTP 401.
        FastAPI's OAuth2PasswordBearer returns 401 when no token is provided.
        """
        response = client.post(
            "/help-requests/",
            data=_VALID_REQUEST_FORM,
            # No 'headers' argument → no Authorization header
        )
        assert response.status_code == 401, (
            f"Expected 401 for missing token, got {response.status_code}: {response.text}"
        )

    def test_create_help_request_volunteer_forbidden(
        self, client: TestClient, volunteer_headers: dict
    ):
        """
        A volunteer (role != 'needy') must be rejected with HTTP 403.
        """
        response = client.post(
            "/help-requests/",
            data=_VALID_REQUEST_FORM,
            headers=volunteer_headers,
        )
        assert response.status_code == 403, (
            f"Expected 403 for volunteer creating a request, got {response.status_code}: {response.text}"
        )

    def test_create_help_request_missing_field(self, client: TestClient, auth_headers: dict):
        """Omitting a required form field should return HTTP 422."""
        incomplete = {k: v for k, v in _VALID_REQUEST_FORM.items() if k != "description"}
        response = client.post(
            "/help-requests/",
            data=incomplete,
            headers=auth_headers,
        )
        assert response.status_code == 422

    def test_create_multiple_requests(self, client: TestClient, auth_headers: dict):
        """The same user can create multiple help requests; each gets a unique id."""
        ids = []
        for i in range(3):
            form = {**_VALID_REQUEST_FORM, "description": f"Request {i}"}
            r = client.post("/help-requests/", data=form, headers=auth_headers)
            assert r.status_code == 200
            ids.append(r.json()["request_id"])

        assert len(set(ids)) == 3, "Each request must receive a unique id"


# ---------------------------------------------------------------------------
# Active requests listing
# ---------------------------------------------------------------------------

class TestGetActiveRequests:
    def test_get_active_requests_returns_list(
        self, client: TestClient, auth_headers: dict
    ):
        """
        GET /help-requests/active should return HTTP 200 and a JSON array
        (possibly empty).
        """
        response = client.get("/help-requests/active", headers=auth_headers)
        assert response.status_code == 200, (
            f"Expected 200, got {response.status_code}: {response.text}"
        )
        assert isinstance(response.json(), list)

    def test_get_active_requests_unauthenticated(self, client: TestClient):
        """No token → HTTP 401."""
        response = client.get("/help-requests/active")
        assert response.status_code == 401

    def test_created_request_appears_in_active_list(
        self, client: TestClient, auth_headers: dict
    ):
        """
        After a needy user creates a request it should appear in the active list
        (assuming a volunteer is also authenticated to view it — here we use the
        same token since the endpoint only requires authentication, not a specific role).
        """
        # Create a request
        create_resp = client.post(
            "/help-requests/",
            data=_VALID_REQUEST_FORM,
            headers=auth_headers,
        )
        assert create_resp.status_code == 200
        new_id = create_resp.json()["request_id"]

        # Active list should contain it
        list_resp = client.get("/help-requests/active", headers=auth_headers)
        assert list_resp.status_code == 200
        ids_in_list = [item["id"] for item in list_resp.json()]
        assert new_id in ids_in_list, (
            f"Newly created request {new_id} not found in active list: {ids_in_list}"
        )

    def test_active_list_item_structure(
        self, client: TestClient, auth_headers: dict
    ):
        """Each item in the active list should have the expected fields."""
        client.post("/help-requests/", data=_VALID_REQUEST_FORM, headers=auth_headers)

        resp = client.get("/help-requests/active", headers=auth_headers)
        assert resp.status_code == 200
        items = resp.json()
        assert len(items) >= 1

        item = items[0]
        for field in ("id", "request_type", "description", "location", "individual"):
            assert field in item, f"Expected field '{field}' missing from active request item"

        # individual sub-object should include name and phone
        individual = item["individual"]
        assert "name" in individual
        assert "phone" in individual
