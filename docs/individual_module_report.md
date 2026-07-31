# Chapter: Individual (Needy) Module — Sanad (سند)

---

## Table of Contents

1. [HelpRequest Model & Lifecycle Overview](#1-helprequest-model--lifecycle-overview)
2. [Database Schema: HelpRequest Model](#2-database-schema-helprequest-model)
3. [Individual Dashboard UI — State and Widget Analysis](#3-individual-dashboard-ui--state-and-widget-analysis)
4. [Creating a Help Request](#4-creating-a-help-request)
5. [Receiving & Managing Volunteer Offers](#5-receiving--managing-volunteer-offers)
6. [Chat Unlock Mechanism](#6-chat-unlock-mechanism)
7. [IndividualRepository Analysis](#7-individualrepository-analysis)
8. [IndividualDashboardCubit Analysis](#8-individualdashboardcubit-analysis)
9. [Real-time Updates via WebSockets](#9-real-time-updates-via-websockets)
10. [Backend API Endpoints: `help_requests.py`](#10-backend-api-endpoints-help_requestspy)
11. [Auto-Expiry Scheduler](#11-auto-expiry-scheduler)

---

## 1. HelpRequest Model & Lifecycle Overview

The `HelpRequest` is the core entity that drives the entire Sanad application. It connects an "Individual" (the person needing help) with a "Volunteer".

### 1.1 Status Enum (`HelpRequestStatus`)
The lifecycle of a help request is strictly governed by the following states defined in `backend/app/models/help_request.py`:
- `pending`: The initial state upon creation. The request is visible to all active volunteers.
- `accepted`: A volunteer has offered to help. The request is bound to that volunteer, but the individual must still approve.
- `confirmed`: The individual has accepted the volunteer's offer. At this stage, contact mechanisms (phone and chat) are unlocked. *(Note: The system jumps directly from confirmed to completed; there is no intermediate `in_progress` state stored in the DB).*
- `completed`: The individual has confirmed that the help was successfully provided.
- `cancelled`: The request was aborted either manually by the individual, automatically by the system due to expiry, or rejected without falling back to pending.

### 1.2 Status Transition Diagram

```
[Create] ──► PENDING 
                │
                ├──► [Volunteer Accepts] ──► ACCEPTED
                │                                │
                │                                ├──► [Individual Rejects] ──► PENDING (Volunteer detached)
                │                                │
                │                                ├──► [Individual Accepts] ──► CONFIRMED
                │                                │                                │
                │                                │                                └──► [Individual Completes] ──► COMPLETED
                │                                │
                │                                └──► [Individual Cancels] ──► CANCELLED (Active Cancel)
                │
                ├──► [Individual Cancels] ──► CANCELLED (Silent Cancel)
                │
                └──► [24h Timeout] ─────────► CANCELLED (System Cancel)
```

### 1.3 Client-Side Model (`help_request_model.dart`)
The Flutter client maps this entity via `HelpRequestModel`. It includes:
- **Core fields**: `id`, `requestType`, `description`, `location`, `latitude`, `longitude`, `status`, `createdAt`.
- **Relationships**: Nested `IndividualInfo` and `VolunteerInfo` objects.
- **Computed getters**: `hasCoordinates` (`latitude != null && longitude != null`).
- **Conversion utility**: `VolunteerInfo.toUserModel()` which transforms a partial volunteer object into a full `UserModel` (stubbing out non-essential fields like email) specifically to satisfy the Chat Module's dependency requirements.

---

## 2. Database Schema: HelpRequest Model

The `HelpRequest` SQLModel in `backend/app/models/help_request.py` defines the exact structure stored in PostgreSQL:

| Column | Type | Constraints / Indexes | Description |
|--------|------|-----------------------|-------------|
| `id` | `int` | Primary Key | Unique identifier. |
| `individual_id` | `int` | Foreign Key (`user.id`), `ON DELETE CASCADE`, Non-nullable | The needy user who created the request. If the user is deleted, their requests are cascade-deleted. |
| `volunteer_id` | `int` | Foreign Key (`user.id`), `ON DELETE SET NULL`, Nullable, Indexed | The assigned volunteer. If the volunteer deletes their account, the request remains but `volunteer_id` becomes NULL. |
| `request_type` | `str` | Non-nullable | Short category or title (e.g., "Medical assistance"). |
| `description` | `str` | Non-nullable | Detailed text describing the required help. |
| `location` | `str` | Non-nullable | Human-readable address or landmark. |
| `latitude` | `float` | Nullable | GPS Latitude. |
| `longitude` | `float` | Nullable | GPS Longitude. |
| `status` | `HelpRequestStatus` | Default: `pending`, Indexed | The current lifecycle state. |
| `created_at` | `str` | Default: `datetime.now().isoformat()` | ISO-8601 timestamp string. |
| `updated_at` | `str` | Default: `datetime.now().isoformat()` | ISO-8601 timestamp string, updated on every mutation. |

**Performance Consideration**: Both `volunteer_id` and `status` are indexed. This heavily optimizes the background scheduler (which queries `status == PENDING`) and the volunteer's dashboard queries.

---

## 3. Individual Dashboard UI — State and Widget Analysis

The Individual Dashboard (`individual_dashboard.dart`) is the primary screen for the needy user. It utilizes a `BlocConsumer` to reactively render UI based on `IndividualDashboardState`.

### 3.1 State to UI Mapping

| State | UI Rendered |
|-------|-------------|
| `IndividualDashboardLoading` | A centered `CircularProgressIndicator`. |
| `IndividualDashboardEmpty` | An empty state view featuring an `Icons.inbox_outlined` (opacity 0.3) and localized text indicating "No requests yet. Click to create." |
| `IndividualDashboardLoaded` | A `RefreshIndicator` wrapping a `ListView.builder` of `IndividualRequestCard` widgets. |
| `IndividualDashboardError` | An error screen with a red `Icons.error_outline` and a "Retry" (`إعادة المحاولة`) button. |

### 3.2 Ephemeral UI Reactions (Listener)
The `BlocConsumer` listener handles transient messages:
- If `state.errorMessage != null`: Renders a red `SnackBar`.
- If `state.successMessage != null`: Renders a green `SnackBar` with bold Cairo font.
- Immediately after showing the SnackBar, `context.read<IndividualDashboardCubit>().clearMessages()` is fired to prevent the SnackBar from re-triggering on rebuilds.

### 3.3 IndividualRequestCard Analysis
The `IndividualRequestCard` is a complex, multi-action widget that adapts its UI completely based on the request's `status`:

**Visual Indicators**:
- **Elevation**: Active requests (`pending` or `accepted`) have elevation 4 and a colored border. Inactive requests (`confirmed`, `completed`, `cancelled`) drop to elevation 1 with a faint grey border.
- **Status Badge**: A pill-shaped container top-left. Orange for pending, Blue for accepted, Green for confirmed.

**Conditional Actions (Buttons)**:
- **If `pending` or `accepted`**: Shows a red "Cancel Request" (`OutlinedButton.icon`).
- **If `volunteer != null` (Accepted or Confirmed)**: Shows the volunteer's avatar, name, and phone number in a distinct blue-tinted container.
- **If `accepted`**: Shows 3 buttons for the individual: "Call" (green), "Accept" (blue), and "Reject" (red).
- **If `confirmed`**: Shows 3 buttons: "Chat" (blue), "Call" (green), and "Complete" (purple).

---

## 4. Creating a Help Request

The creation flow is triggered by a Floating Action Button (FAB) on the Dashboard.

### 4.1 UI Flow
1. **TTS Announcement**: When opened, the `CreateRequestDialog` fires `TtsService().speak()` to announce its purpose to visually impaired users.
2. **Form Fields**: 
   - `requestType` (AccessibleTextField, prefix: `Icons.help_outline`)
   - `location` (AccessibleTextField, prefix: `Icons.location_on`)
   - `description` (AccessibleTextField, prefix: `Icons.description`, 4 max lines)
3. **Validation**: Standard `not-empty` validation on all fields via a `GlobalKey<FormState>`.
4. **GPS Attachment**: Upon clicking "Send", the dashboard intercepts the submission and calls `LocationService().getCurrentLocationWithDialog(context)`. This asks for GPS permissions and retrieves latitude/longitude before making the API call.

### 4.2 Backend Processing (`POST /help-requests/`)
1. **Auth & Role Check**: Extracts `individual_id` from the JWT. Rejects if role is not `"needy"`. Rejects if user is inactive (banned).
2. **Database Insert**: Creates a `HelpRequest` with `status=PENDING`.
3. **Notification Offload**: After `session.commit()`, it fires a background asynchronous task: `asyncio.create_task(notify_volunteers_new_request(saved_request_id, request_data))`. This ensures the HTTP response is instantaneous, while volunteers are notified via WebSockets/FCM asynchronously.

---

## 5. Receiving & Managing Volunteer Offers

### 5.1 The Volunteer Offer
When a volunteer clicks "Accept" on their app, the request status changes to `ACCEPTED`. The Individual is notified in real-time via WebSockets (event: `volunteer_offered`), which triggers the Cubit to `fetchDashboardData()`.

### 5.2 Individual's Response UI
The `IndividualRequestCard` now displays the volunteer's profile picture and details.
- **Profile Navigation**: Tapping the volunteer's details routes to `PublicProfileScreen`.
- **Call**: Taps the green phone icon. Triggers `launchUrl(Uri(scheme: 'tel', path: volunteer.phone))`.
- **Accept/Reject**: Triggers `onRespondToVolunteer(requestId, action)`.

### 5.3 Backend Processing (`POST /help-requests/{id}/individual-response`)
- **State Guard**: Rejects the request if the status is not exactly `ACCEPTED`. This strictly prevents individuals from bypassing the flow.
- **If Action == "accept"**: 
  - Status becomes `CONFIRMED`.
  - Dispatches WebSocket message `offer_accepted` to the specific volunteer.
  - Fires an FCM push notification (Firebase Cloud Messaging) as a fallback in case the volunteer's app is backgrounded.
- **If Action == "reject"**: 
  - `volunteer_id` is nulled out (`None`).
  - Status reverts to `PENDING` (putting it back in the global pool for other volunteers).
  - Dispatches WebSocket message `offer_rejected` to the rejected volunteer.

---

## 6. Chat Unlock Mechanism

Chat is fiercely guarded by the system architecture to prevent abuse.

1. **When does Chat unlock?** The Chat button is **only rendered** on the `IndividualRequestCard` when `request.status == "confirmed"`.
2. **How is it accessed?** Clicking the Chat button pushes the `ChatScreen` route.
3. **Dependency Injection**: The `ChatCubit` requires a `UserModel` for the other party. The `IndividualRequestCard` dynamically constructs this using `request.volunteer!.toUserModel()`, mapping the limited `VolunteerInfo` data into a valid `UserModel` shell so the chat subsystem can operate without a redundant API fetch.
4. **Backend Enforcement**: The Chat WebSocket endpoint validates that both users are explicitly linked via a `CONFIRMED` or `COMPLETED` HelpRequest before allowing messages to pass.

---

## 7. IndividualRepository Analysis

Located in `individual_repository.dart`, this class wraps all HTTP interactions in an `IndividualResult<T>` monad (containing either `data` or `error`). It utilizes the `ApiClient` which handles JWT injection and 401 token refresh automatically.

| Method | Endpoint | HTTP Method | Payload Format |
|--------|----------|-------------|----------------|
| `fetchMyRequests` | `/help-requests/my-requests` | GET | None |
| `createHelpRequest` | `/help-requests/` | POST | `multipart/form-data` (includes `latitude`/`longitude` if present) |
| `cancelRequest` | `/help-requests/{id}/cancel` | PATCH | `multipart/form-data` (empty body) |
| `respondToVolunteer`| `/help-requests/{id}/individual-response` | POST | `multipart/form-data` (`action` = accept/reject) |
| `completeRequest` | `/help-requests/{id}/complete` | POST | `multipart/form-data` (empty body) |

All methods parse HTTP 200 as success and return stringified Arabic error messages for UI consumption upon failure.

---

## 8. IndividualDashboardCubit Analysis

The Cubit manages the global state of the Individual's view.

**Initial Setup**:
1. In the constructor, it instantly calls `_initWebSocket()` and `fetchDashboardData()`.
2. It emits `IndividualDashboardLoading`.

**Methods**:
- `fetchDashboardData()`: Fetches list from repo. Emits `IndividualDashboardEmpty` if length is 0, else `IndividualDashboardLoaded`.
- `createHelpRequest()`, `cancelRequest()`, `respondToVolunteer()`, `completeRequest()`:
  - All follow the exact same pattern: Emit Loading → Call Repository → If success: call `fetchDashboardData()` and append a `successMessage` to the loaded/empty state → If fail: emit `IndividualDashboardError` and re-fetch data to ensure UI sync.

**Edge Case Resolution (Completion & Rating)**:
In `individual_dashboard.dart`, when an individual clicks "Complete", the system **bypasses the Cubit entirely** and calls `locator<IndividualRepository>().completeRequest()`. 
*Why?* Because upon completion, a `RatingDialog` must be shown *immediately* via a blocking `showDialog`. If done via Cubit state listeners, race conditions occur between the UI rebuild and the dialog overlay. Calling the repository directly ensures synchronous control flow: `await repo -> fetch data -> show Rating Dialog`.

---

## 9. Real-time Updates via WebSockets

The Individual Dashboard leverages `WebSocketService` to keep data perfectly synchronized without manual pull-to-refresh.

**Initialization (`_initWebSocket`)**:
- Sets `onConnected` callback: Updates the Cubit state with a success message `"تم تفعيل الإشعارات المباشرة"` (Live notifications enabled).
- Calls `_wsService.connect(currentUser.id)`.

**Message Handling**:
The `onMessageReceived` callback listens for 4 specific event types:
1. `volunteer_offered`
2. `request_status_changed`
3. `request_accepted`
4. `request_completed`

If any of these events arrive, the Cubit silently triggers `fetchDashboardData()` in the background. The UI will seamlessly rebuild with the updated list of requests, feeling instantaneous to the user.

---

## 10. Backend API Endpoints: `help_requests.py`

### 10.1 `POST /help-requests/`
- **Auth**: Required (`needy` role only).
- **Request**: Form data (type, description, location, lat, lng).
- **Response**: `{"status": "success", "request_id": int}`.
- **Side Effect**: Dispatches global WebSocket notification to all active volunteers.

### 10.2 `GET /help-requests/my-requests`
- **Auth**: Required.
- **Logic**: Performs a `LEFT OUTER JOIN` between `HelpRequest` and `User` (Volunteer) to avoid N+1 queries. Orders results by custom SQL logic: `PENDING` (0) -> `ACCEPTED` (1) -> Others (2), then by descending `created_at`.
- **Response**: List of nested JSON objects representing the requests and their volunteers.

### 10.3 `PATCH /help-requests/{id}/cancel`
- **Auth**: Required (must be the owner).
- **Guards**: Can only cancel if status is `PENDING` or `ACCEPTED`.
- **Logic**: 
  - If `ACCEPTED`: Termed an "Active Cancel". The `volunteer_id` is set to `None`, status to `CANCELLED`, and a direct WebSocket message (`request_cancelled`) is sent to the disappointed volunteer.
  - If `PENDING`: Termed a "Silent Cancel".
- **Response**: `{"status": "success", "cancel_type": str}`.

### 10.4 `POST /help-requests/{id}/individual-response`
- **Auth**: Required (must be the owner).
- **Guards**: Status must exactly be `ACCEPTED`. Action must be `accept` or `reject`.
- **Side Effect**: Updates status to `CONFIRMED` or `PENDING` (reject). Fires async task for WebSockets and FCM pushes.

### 10.5 `POST /help-requests/{id}/complete`
- **Auth**: Required.
- **Guards**: Status must be exactly `CONFIRMED`.
- **Side Effect**: Status changed to `COMPLETED`. Notifies volunteer via WS and FCM.

---

## 11. Auto-Expiry Scheduler

To ensure that unfulfilled requests don't clog the global volunteer feed indefinitely, Sanad implements an asynchronous cleanup job.

**File**: `backend/app/services/scheduler.py`
**Function**: `cancel_expired_requests_job()`

**Timing & Execution**:
- Runs in an infinite `while True` loop via `asyncio`.
- Sleeps for 3600 seconds (1 hour) between executions.

**Logic**:
1. Calculates a `cutoff_time = datetime.utcnow() - timedelta(hours=24)`.
2. Queries the database for all requests where:
   - `status == HelpRequestStatus.PENDING`
   - `sa.cast(HelpRequest.created_at, sa.DateTime) <= cutoff_time` (Critical casting because SQLite/SQLModel sometimes treats ISO strings purely lexicographically).
3. Loops through all results, marking `status = HelpRequestStatus.CANCELLED`.
4. Performs a bulk `session.commit()` and logs the exact number of auto-cancelled requests.

This guarantees that no request sits on the volunteer dashboard for more than 24 hours, ensuring high relevancy and urgency in the system.

---
> **Document Generated**: June 2026
> **Focus Area**: Individual (Needy) Module Subsystem
> **Platform**: Flutter Mobile App & FastAPI Backend
