# Chapter: Volunteer Module — Sanad (سند)

---

## Table of Contents

1. [Volunteer Module Overview](#1-volunteer-module-overview)
2. [Volunteer Dashboard Screen: Deep UI Analysis](#2-volunteer-dashboard-screen-deep-ui-analysis)
3. [Volunteer Map Screen & Google Maps Integration](#3-volunteer-map-screen--google-maps-integration)
4. [Voice Commands & Navigation (MapCommandListener)](#4-voice-commands--navigation-mapcommandlistener)
5. [Local Caching Strategy (Hive & SharedPreferences)](#5-local-caching-strategy-hive--sharedpreferences)
6. [VolunteerRepository: Data Access Layer](#6-volunteerrepository-data-access-layer)
7. [State Management: VolunteerDashboardCubit](#7-state-management-volunteerdashboardcubit)
8. [Real-time Synchronization via WebSockets](#8-real-time-synchronization-via-websockets)
9. [Volunteer Registration & Verification Flow](#9-volunteer-registration--verification-flow)
10. [Accepting a Request: Complete Flow](#10-accepting-a-request-complete-flow)
11. [Volunteer Stats & Ratings Engine](#11-volunteer-stats--ratings-engine)
12. [Backend: `volunteer.py` Endpoint Analysis](#12-backend-volunteerpy-endpoint-analysis)
13. [Backend: Volunteer-Specific `help_requests.py` Endpoints](#13-backend-volunteer-specific-help_requestspy-endpoints)

---

## 1. Volunteer Module Overview

The **Volunteer Module** in the Sanad project is the operational core for individuals offering assistance. It provides a real-time, location-aware environment where volunteers can discover, track, and accept incoming requests for help.

Unlike the individual (needy) module, the volunteer module is heavily reliant on **geographic proximity**, **real-time WebSocket streams**, and **optimistic local caching**. It bridges the gap between those needing help and those providing it through an intuitive dashboard and a highly interactive map view.

---

## 2. Volunteer Dashboard Screen: Deep UI Analysis

The `VolunteerDashboard` (`volunteer_dashboard.dart`) serves as the primary hub. It handles live location tracking, request filtering, and status display.

### 2.1 Initialization & Services
- **Location Tracking**: Uses `LocationService` to acquire an immediate position via `getCurrentLocationWithDialog()` and sets up a continuous listener via `startLiveTracking()`. The position stream (`_locationSub`) updates the UI dynamically, enabling accurate distance and ETA calculations.
- **Notification Initialization**: Prepares `NotificationService` to handle background alerts.

### 2.2 App Bar & Header Elements
- **Rating Badge**: Conditionally renders an amber badge at the top right if the volunteer has an `averageRating`.
- **Voice Toggle**: Includes `VoiceToggleButton()` for accessibility mode toggling.
- **Map View Toggle**: An `Icons.map_outlined` button pushes the `VolunteerMapScreen`, injecting a new instance of `VolunteerMapCubit` using the `locator`.

### 2.3 Dashboard Body Components
1. **Stats Card**: `VolunteerStatsCard(volunteerId: widget.user.id)` is pinned at the top using `IntrinsicHeight` to show completed/active counts.
2. **Search & Filter Row**:
   - Contains a local `_searchQuery` state bound to a `TextField`.
   - A horizontal `SingleChildScrollView` renders `ChoiceChip` widgets mapped to `_requestTypes` (`الكل`, `MEDICAL`, `TRANSPORTATION`, `ACCOMPANIMENT`, `OTHER`).
   - The filtering logic executes *client-side* against the `requests` list provided by the Cubit state, evaluating both string containment (on description/location) and type matching.
3. **Request List**:
   - Wrapped in a `RefreshIndicator` mapped to `fetchDashboardData()`.
   - Uses `ListView.builder` to render `HelpRequestCard` widgets.
   - For every card, it dynamically calls `LocationService.calculateDistance` and `LocationService.estimateETA` using the volunteer's live `_myPosition` against the request's coordinates.

### 2.4 Navigation Drawer
The drawer provides access to user settings (`ProfileSettingsScreen`) and a canonical logout function via `AuthRepository.logout()`, guaranteeing local token destruction and redirection to `/login`.

---

## 3. Volunteer Map Screen & Google Maps Integration

The `VolunteerMapScreen` (`volunteer_map_screen.dart`) is a complex geographic UI providing a bird's-eye view of all local requests.

### 3.1 Google Maps Controller & Setup
- Built around the `GoogleMap` widget from `google_maps_flutter`.
- The initial camera defaults to Cairo (`30.0444, 31.2357`) but smoothly animates to `_myPosition` via `CameraUpdate.newLatLngZoom(..., 13)` once `_fetchMyLocation()` completes.
- `myLocationEnabled` and `myLocationButtonEnabled` are activated, offloading the "blue dot" rendering to the native Maps SDK.

### 3.2 Dynamic Marker Rendering
The `_buildMarkers` function dynamically converts the `List<HelpRequestModel>` into a `Set<Marker>`:
- **Hue Coding**: `pending` requests use `BitmapDescriptor.hueRed`, while `accepted` use `BitmapDescriptor.hueOrange`.
- **Click Handling**: Tapping a marker triggers `_showRequestBottomSheet(req)`, passing the specific request model.

### 3.3 The Request Bottom Sheet
A heavily customized `showModalBottomSheet` is used for marker interaction:
- **Individual Profile**: Includes a `UserAvatar` and renders the individual's name, disability type (if present), and status badges.
- **Dynamic Distance**: Re-calculates distance and ETA on the fly.
- **Action Buttons**: 
  - **Voice Announcement**: Triggers `_announceDistance(req)`.
  - **Navigation**: Triggers `_navigate(req)` which constructs a Google Maps URI (`google.com/maps/dir/?api=1&destination=...&travelmode=driving`) and fires `launchUrl`.

---

## 4. Voice Commands & Navigation (MapCommandListener)

Sanad integrates a sophisticated voice command layer specifically tailored for volunteers operating hands-free (e.g., while driving).

### 4.1 MapCommandListener
The map screen instantiates `MapCommandListener _cmdListener`.
- An `IconButton` in the AppBar toggles the microphone (`Icons.mic` vs `Icons.mic_none`), triggering `_cmdListener.startListening()` or `stop()`.
- Upon successful command parsing, the listener emits intents (e.g., `MapIntent.createRequest` mapped for testing, though its primary function is navigation and status checks).

### 4.2 SanadAssistantService Audio Feedback
When a volunteer taps "إعلان صوتي" (Voice Announcement) on the bottom sheet, the system fires `_assistant.announceDistance(...)`.
This service generates text-to-speech (TTS) providing spatial awareness (e.g., "The request is 3 kilometers away, estimated time 10 minutes") without requiring the volunteer to look at the screen.

---

## 5. Local Caching Strategy (Hive & SharedPreferences)

To reduce backend load and allow the app to function in intermittent network conditions, the volunteer module implements a rigorous caching strategy.

### 5.1 VolunteerLocalDataSource
- Operates on a dedicated Hive box: `volunteer_requests_box`.
- Uses a specific key: `active_requests`.
- `cacheActiveRequests`: Encodes the list of `HelpRequestModel` to JSON and writes it via `LocalStorageService.put`.
- `getCachedActiveRequests`: Decodes the JSON string back into Dart objects.

### 5.2 Expiration Policy (SharedPreferences)
The caching mechanism is governed by an expiration policy inside `VolunteerRepository`.
- Every successful network fetch updates the `volunteer_cache_time` key in `SharedPreferences` with `DateTime.now().millisecondsSinceEpoch`.
- If a network request fails (e.g., `SocketException`), the repository checks the cache age.
- **TTL (Time To Live)**: `3600000` milliseconds (exactly 1 hour). If the cache is older than 1 hour, the repository propagates the failure. Otherwise, it transparently yields the cached `VolunteerResult.success`.

---

## 6. VolunteerRepository: Data Access Layer

`VolunteerRepository` is the single source of truth for the volunteer domain, implementing the custom `VolunteerResult<T>` wrapper for standardized error handling.

### 6.1 `getActiveAndAcceptedRequests(int userId)`
A complex orchestrator that merges data from two endpoints:
1. `GET /help-requests/active` (Global pending requests).
2. `GET /help-requests/my-accepted` (Requests currently assigned to this volunteer).
- **Merging Logic**: It processes both responses, iterating through the accepted requests and safely appending them to the active list without duplicating IDs.
- **Persistence**: Upon success, it fires `localDataSource.cacheActiveRequests(allRequests)` and resets the TTL.

### 6.2 `getActiveRequests()`
A lighter variant used specifically by the map screen to fetch only pending requests. Includes a strict 10-second timeout constraint (`.timeout(const Duration(seconds: 10))`) to prevent the map from hanging during bad connectivity.

### 6.3 `acceptRequest(int requestId, int volunteerId)`
Sends a `POST` as a `MultipartRequest` to `/help-requests/{request_id}/accept`. Extracts and maps standard FastAPI HTTP validation errors (`detail`) into user-friendly strings.

---

## 7. State Management: VolunteerDashboardCubit

The dashboard is driven by `VolunteerDashboardCubit`, handling asynchronous operations and WebSocket bridging.

### 7.1 State Definitions (`volunteer_dashboard_state.dart`)
- **VolunteerDashboardLoading**: Initial state.
- **VolunteerDashboardLoaded**: Holds `List<HelpRequestModel> requests`, `averageRating`, and `totalRatings`. Implements `copyWith` for surgical updates (like clearing transient snackbar messages).
- **VolunteerDashboardEmpty**: Distinct state when no requests exist, but still preserves rating metrics.
- **VolunteerDashboardError**: Terminal failure state.

### 7.2 Core Methods
- `fetchDashboardData()`: Uses `Future.wait` to concurrently execute `getActiveAndAcceptedRequests` and `getVolunteerRating`. Evaluates both results and emits either `Loaded` or `Empty`.
- `refreshRequests()`: A lightweight updater that retains current rating stats while hot-swapping the request list.
- `acceptRequest(int id)`: Fires the repository mutation. On success, it injects a `successMessage` into the current state (triggering a green snackbar via `BlocConsumer` listener), then immediately invokes `refreshRequests()` to sync the UI.

---

## 8. Real-time Synchronization via WebSockets

To ensure volunteers never see stale requests, the system utilizes WebSockets (`WebSocketService`).

### 8.1 Cubit Integration
In both `VolunteerDashboardCubit` and `VolunteerMapCubit`, the `_init()` method wires up `_wsService.onMessageReceived`.
- The service connects via `await _wsService.connect(currentUser.id)`.
- Disconnection is guaranteed by overriding the `close()` lifecycle hook of the Cubit (`_wsService.disconnect()`).

### 8.2 Handling `new_help_request` Events
- **Dashboard**: Simply calls `refreshRequests()` to pull the latest truth from the server.
- **Map**: Implements highly optimized inline updating. `_handleNewRequest(HelpRequestModel newReq)` parses the JSON payload, removes the old marker by ID, adds the new one, and emits the updated list.
- **Live Notifications**: The map cubit state includes a `newRequest` field. When populated, the `BlocConsumer` listener detects it and fires a specialized top-down `SnackBar` containing "🆕 طلب جديد" (New Request) with a direct "عرض" (View) action that triggers the bottom sheet immediately.

---

## 9. Volunteer Registration & Verification Flow

Sanad implements a strict gatekeeping mechanism for volunteers to ensure the safety of individuals.

### 9.1 Database Model (`user.py`)
Volunteers have a specific boolean flag:
`is_verified: bool = Field(default=False)  # Admin must verify before volunteer can accept requests`

### 9.2 The Verification Endpoint (`admin.py`)
- Endpoint: `PATCH /admin/volunteers/{volunteer_id}/verify`
- Requires Admin JWT authentication.
- Logic: The admin retrieves the user, toggles the flag (`user.is_verified = not user.is_verified`), and commits to PostgreSQL.

### 9.3 Request Guard
If a volunteer attempts to accept a request while `is_verified` is False (or `is_active` is False due to a ban), the system explicitly rejects the action, raising an `HTTPException(status_code=403, detail="تم حظر حسابك..." / "غير موثق")`.

---

## 10. Accepting a Request: Complete Flow

The sequence of accepting a request is one of the most critical flows in Sanad:

1. **User Action**: The volunteer taps "قبول الطلب" (Accept Request) on the `HelpRequestCard`.
2. **Cubit Execution**: `VolunteerDashboardCubit.acceptRequest(id)` is triggered.
3. **Repository Network Call**: An HTTP POST is sent to `/api/v1/help-requests/{id}/accept`.
4. **Backend Processing (`help_requests.py`)**:
   - Fetches the request. Verifies it is in the `PENDING` state.
   - Verifies the volunteer is active and exists.
   - Mutates the request: Sets `status = HelpRequestStatus.ACCEPTED` and `volunteer_id = current_user_id`.
   - Fires an asynchronous FCM push notification to the individual via `notification_service.send_notification()`.
5. **Cubit Resolution**: Returns `success`, triggering a success snackbar.
6. **UI Sync**: `refreshRequests()` executes, pulling the updated list. The card now renders the "Waiting for Approval" orange banner instead of the accept button.

---

## 11. Volunteer Stats & Ratings Engine

To gamify the experience and maintain quality, volunteers have public statistics.

### 11.1 Backend Calculation (`volunteer.py`)
The `/volunteer/stats` endpoint runs optimized aggregation queries:
- `completed_count`: `SELECT count(id) WHERE volunteer_id = ? AND status = 'completed'`
- `total_incoming`: `SELECT count(id) WHERE volunteer_id = ?`

A secondary public endpoint `/volunteer/stats/{volunteer_id}` also calculates average ratings dynamically by querying the `Rating` table and performing a Python-side average (`sum(ratings) / len(ratings)`), defaulting to `5.0`.

### 11.2 UI Display
The `VolunteerStatsCard` widget consumes these endpoints. The `averageRating` is also bubbled up to the `VolunteerDashboard` app bar, rendering a highly visible golden star badge, serving as a constant indicator of the volunteer's reputation.

---

## 12. Backend: `volunteer.py` Endpoint Analysis

The `volunteer.py` router isolates volunteer-specific logic:

### 12.1 `GET /volunteer/stats`
- **Authentication**: Requires a valid JWT via `get_current_user`.
- **Validation**: Enforces strict Role-Based Access Control (RBAC). If `volunteer.role != "volunteer"`, it raises a `403`. It also checks the `is_active` ban flag.
- **Execution**: Uses raw `func.count` SQLModel executions to prevent loading entire tables into memory. Returns a JSON payload with `completed_count` and `total_incoming`.

### 12.2 `GET /volunteer/stats/{volunteer_id}`
- **Authentication**: Public endpoint (no JWT required) designed for profile viewing by individuals.
- **Data Hydration**: Fetches the `completed_requests`, `active_requests` (requests currently marked as `ACCEPTED`), and the dynamically calculated `rating`.

---

## 13. Backend: Volunteer-Specific `help_requests.py` Endpoints

Volunteers interact with specific slices of the `help_requests` router.

### 13.1 `GET /help-requests/active`
- Designed specifically for the map and dashboard.
- Uses `select(HelpRequest).where(HelpRequest.status == HelpRequestStatus.PENDING)`.
- Joined with the `User` model to return the `individual` profile payload so that the UI can render names and avatars without secondary queries.

### 13.2 `GET /help-requests/my-accepted`
- Custom-tailored for the volunteer's personal queue.
- Query: `where(HelpRequest.volunteer_id == current_user_id, HelpRequest.status.in_([ACCEPTED, CONFIRMED, IN_PROGRESS]))`.
- Crucial for allowing the volunteer to track requests that have moved past the initial pending phase, enabling access to the chat and call buttons.

### 13.3 `POST /help-requests/{request_id}/accept`
- The state mutation endpoint discussed in Section 10. It strictly prevents race conditions by verifying `if help_request.status != HelpRequestStatus.PENDING` before allowing the assignment to proceed.

---
**End of Chapter**
