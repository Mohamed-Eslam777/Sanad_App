# Chapter: System Administration & Governance — Sanad (سند)

---

## Table of Contents

1. [Architecture & Governance Overview](#1-architecture--governance-overview)
2. [Role-Based Access Control (RBAC) & Security](#2-role-based-access-control-rbac--security)
3. [Backend: Administration Endpoints (`admin.py`)](#3-backend-administration-endpoints-adminpy)
4. [Backend: System Statistics Aggregation](#4-backend-system-statistics-aggregation)
5. [Backend: Abuse Reporting System (`reports.py`)](#5-backend-abuse-reporting-system-reportspy)
6. [Data Layer: `AdminRepository` & `ReportRepository`](#6-data-layer-adminrepository--reportrepository)
7. [State Management: Admin Cubits Architecture](#7-state-management-admin-cubits-architecture)
8. [UI/UX: The Admin Dashboard Screen](#8-uiux-the-admin-dashboard-screen)
9. [UI/UX: User List, Search & Filtering](#9-uiux-user-list-search--filtering)
10. [UI/UX: Admin User Details & Document Verification](#10-uiux-admin-user-details--document-verification)
11. [Workflow: Verifying a Volunteer](#11-workflow-verifying-a-volunteer)
12. [Workflow: Banning / Unbanning a User](#12-workflow-banning--unbanning-a-user)
13. [Workflow: Managing Abuse Reports](#13-workflow-managing-abuse-reports)
14. [Document Viewing: Interactive Media Sandbox](#14-document-viewing-interactive-media-sandbox)

---

## 1. Architecture & Governance Overview

The Admin Panel in the Sanad (سند) platform serves as the central command center for platform governance, quality control, and security. Unlike the Individual and Volunteer modules—which focus on transactional flows (requesting and providing help)—the Admin module focuses on **macro-level oversight**. 

The architecture is cleanly separated into:
- **Backend (FastAPI)**: Dedicated `/admin` and `/reports` route prefixes, heavily guarded by JWT role checks, serving highly optimized SQL aggregation queries.
- **Frontend (Flutter)**: A distinct feature directory (`lib/features/admin/`) utilizing the BLoC/Cubit pattern for state management, completely isolated from user-facing UI to prevent accidental role-leaking.

---

## 2. Role-Based Access Control (RBAC) & Security

To ensure that malicious actors cannot spoof admin requests, the system implements a strict, non-bypassable middleware-style check.

### The `_require_admin` Interceptor
Every single endpoint inside `admin.py` and the admin-facing endpoints in `reports.py` begin with a strict assertion:
```python
def _require_admin(current_user: dict) -> None:
    if current_user.get("role") != "admin":
        raise HTTPException(status_code=403, detail="Admin privileges required")
```
Because `current_user` is injected via FastAPI's `Depends(get_current_user)`, the JWT signature is cryptographically verified before this function is even called. If a standard user attempts to curl an admin endpoint, the server safely aborts with a `403 Forbidden` response.

---

## 3. Backend: Administration Endpoints (`admin.py`)

The `admin.py` router exposes several highly specialized endpoints to manage users.

### `GET /admin/volunteers-with-ratings`
Instead of performing an `N+1` query loop (fetching all volunteers, then iterating to fetch ratings for each), the endpoint performs exactly **two** database round-trips:
1. Fetches all `User` rows where `role == "volunteer"`.
2. Executes a single aggregate query using `func.count` and `func.avg` grouped by `volunteer_id`.
The backend then zips these results together in Python memory into a list of dictionaries, sorting them ascending by average rating, resulting in `O(1)` database scaling relative to the number of users.

### `GET /admin/individuals`
Similarly, this endpoint fetches all users with `role == "needy"` and executes a grouped aggregate query counting total `HelpRequest` rows per individual, returning a flattened DTO.

### Mutation Endpoints
- `POST /admin/toggle-user-status/{user_id}`: Flips the boolean `user.is_active = not user.is_active`.
- `PATCH /admin/volunteers/{volunteer_id}/verify`: Explicitly sets `user.is_verified = True`.
- `DELETE /admin/reviews/{review_id}`: Allows an admin to permanently drop a fraudulent or abusive rating from the database via `session.delete(review)`.

---

## 4. Backend: System Statistics Aggregation

The `GET /admin/statistics` endpoint is responsible for powering the dashboard's top banner. It executes six highly optimized SQL `COUNT` queries in a single session:
- `total_users`
- `total_volunteers` (`role == "volunteer"`)
- `total_individuals` (`role == "needy"`)
- `total_requests`
- `completed_requests` (`status == "completed"`)
- `banned_users` (`is_active == False`)

By utilizing `session.exec(select(func.count(User.id))).one()`, the database counts the rows internally using index metadata (where applicable) rather than pulling actual row data across the network, ensuring sub-millisecond response times even with thousands of users.

---

## 5. Backend: Abuse Reporting System (`reports.py`)

The platform includes a whistleblowing system where users can report each other.

### Submission (`POST /reports/`)
A standard user submits a report with a `reported_user_id` and `reason`. The backend validates that `reporter_id != reported_user_id` (preventing self-reporting) and ensures the reported user exists before creating a `Report` row with `status = pending`.

### Admin Retrieval & Pagination (`GET /reports/`)
Admins fetch reports using `skip` and `limit` query parameters, mapping directly to SQL `.offset().limit()`. This guarantees stable memory consumption regardless of report volume.

### Resolution & Dismissal Endpoints
- `PATCH /{id}/resolve`: Updates `status = ReportStatus.resolved`.
- `PATCH /{id}/dismiss`: Updates `status = ReportStatus.dismissed`.
Both endpoints accept a JSON body containing optional `admin_notes` to log *why* the decision was made, updating the `resolved_at` timestamp simultaneously.

---

## 6. Data Layer: `AdminRepository` & `ReportRepository`

On the Flutter client, networking is handled by two repositories that wrap HTTP calls in a custom `AdminResult<T>` monad, ensuring the UI never has to write `try/catch` blocks.

### `AdminRepository`
The most complex operation is `fetchDashboardData()`. To minimize loading screen time, it utilizes Dart's `Future.wait`:
```dart
final results = await Future.wait([
  _client.get(Uri.parse(ApiConstants.adminVolunteersWithRatingsUrl)),
  _client.get(Uri.parse(ApiConstants.adminIndividualsUrl)),
  _client.get(Uri.parse(ApiConstants.adminStatisticsUrl)),
]);
```
This executes all three HTTP requests in parallel. If all return `200 OK`, it constructs a composite `AdminDashboardData` model.

### `ReportRepository`
Handles encoding/decoding for the reports system. It ensures that `adminNotes` are properly serialized into JSON (`jsonEncode({'admin_notes': adminNotes})`) when resolving or dismissing reports.

---

## 7. State Management: Admin Cubits Architecture

The Admin module employs a multi-cubit architecture to separate concerns.

### `AdminDashboardCubit`
Manages the global dashboard state (`AdminDashboardState`), holding lists of volunteers, individuals, and the global statistics map.
- `fetchData()`: Triggers the parallel repository call.
- `toggleUserStatus()` / `deleteUser()`: Executes the mutation and automatically calls `fetchData()` afterward to refresh the UI with the latest truth from the server, eliminating local state desync.

### `AdminUserDetailsCubit`
Scoped specifically to a single user profile being viewed.
- `fetchUserDetails(int userId)`: Loads deep analytics (e.g., total accepted vs completed requests).
- `verifyVolunteer()`: Calls the repository and triggers a refresh upon success, mutating the state to show `is_verified: true`.

---

## 8. UI/UX: The Admin Dashboard Screen

The `AdminDashboardScreen` acts as the root navigation hub for administrators.

### Layout Hierarchy
1. **App Bar**: A dark teal (`#00695C`) header with a flags icon (`admin/reports`) and a logout button.
2. **Statistics Section**: A horizontally scrolling elevated card powered by `_StatsSection`. It renders three distinct chips: Total Users (Teal), Total Requests (Orange), and Banned Users (Red).
3. **TabBar**: A `TabController` splits the remaining screen space into "Volunteers" and "Individuals".
4. **TabBarView**: Renders the respective list of users based on the selected tab.

### The Logout Sequence
Tapping the logout button triggers a sophisticated dialogue. If confirmed, it calls `locator<AuthRepository>().logout()`. This wipes the JWT from `FlutterSecureStorage` instantly (forcing the app into an unauthenticated state) and routes to `/login` via `go_router`, while firing a fire-and-forget network request to the server to blacklist the token.

---

## 9. UI/UX: User List, Search & Filtering

Inside the TabBarView, the system renders `AdminUserListTile` widgets. However, because user lists can be long, a local search mechanism is implemented.

### Stateful Search Architecture
A `StatefulBuilder` wraps the list and search bar. 
```dart
final query = searchController.text.trim().toLowerCase();
final filtered = query.isEmpty ? users : users.where((u) => ...).toList();
```
Because the list is already loaded into RAM by the Cubit, filtering is instantaneous (`O(N)`) and does not require a network debounce.

### `AdminUserListTile` Design
Each tile provides high-density information:
- **Leading**: CircleAvatar with the user's selfie. If the user is banned, a small red `Icons.block` badge is overlaid in the bottom right corner using a `Stack`.
- **Title**: User Name. For volunteers, a custom `_VerifiedBadge` (green checkmark) is appended next to the name if `is_verified` is true.
- **Subtitle**: Phone number and, for volunteers, a star icon with `avg_rating (ratings_count)`.
- **Trailing Action**: A quick-action padlock button to instantly ban/unban the user without needing to open their full profile.

---

## 10. UI/UX: Admin User Details & Document Verification

When an admin taps a user tile, `AdminUserDetailsScreen` is pushed. This screen is a dense data aggregation view.

### The Header Card
Renders a large `Hero`-animated avatar. Beside it, wrap-flow badges display the Role (Volunteer/Individual), Status (Active/Banned), and Verification Status (Verified/Unverified).
It also includes a "Public Profile" button that pushes `PublicProfileScreen` in "admin mode", allowing the admin to see exactly what other users see when looking at this profile.

### The Information Card
A vertical list of `_InfoTile` widgets rendering immutable PII (Personally Identifiable Information): Email, Phone, Age, Gender, and Disability Type (if applicable).

### The Statistics Grid
A 2x2 grid (`GridView.count`) tailored to the user's role:
- **Volunteer**: Displays Average Rating, Total Ratings, Accepted Requests, and Completed Requests.
- **Individual**: Displays Total Requests, Accepted Requests, Completed Requests, and Cancelled Requests.

---

## 11. Workflow: Verifying a Volunteer

One of the most critical administrative tasks is validating government IDs against selfies to authorize a volunteer.

1. **Viewing Documents**: The admin scrolls to the "Documents and Images" section, which uses `Image.network` to fetch the `id_card_path` and `selfie_path`.
2. **Review**: The admin taps the ID card to open the [Interactive Media Sandbox](#14-document-viewing-interactive-media-sandbox) to check for forgeries or mismatches.
3. **Action**: If unverified, a massive green `ElevatedButton` labeled "توثيق المتطوع" (Verify Volunteer) sits at the bottom of the screen.
4. **Execution**: Tapping it opens a confirmation dialog. Upon approval, `AdminUserDetailsCubit.verifyVolunteer()` fires a `PATCH` request.
5. **Result**: The UI automatically refreshes, the green button vanishes, and the header badge shifts from grey "Unverified" to green "Verified".

---

## 12. Workflow: Banning / Unbanning a User

To protect the community from malicious actors, admins have instant ban capabilities.

1. **Trigger**: The admin taps the padlock icon on a list tile or the "Ban User" button in the details screen.
2. **Confirmation**: An alert dialog demands explicit confirmation.
3. **Execution**: `AdminDashboardCubit.toggleUserStatus(userId, isActive)` fires a `POST` request to `/admin/toggle-user-status/{user_id}`.
4. **DB Mutation**: The backend flips `is_active` to `False`.
5. **Middleware Enforcement**: The moment `is_active` becomes `False`, the global `get_current_active_user` dependency in `security.py` (which guards *all* standard endpoints) will raise an `HTTP 400 Inactive User` error on the banned user's next network request, effectively bricking their app instantly.
6. **UI Reflection**: The admin's dashboard refreshes, turning the padlock red and appending a banned overlay to the user's avatar.

---

## 13. Workflow: Managing Abuse Reports

The `AdminReportsScreen` acts as the triage center for user complaints.

### The Reporting UI
The screen fetches reports via `ReportRepository.getReports()`. It renders a `ListView` of `Card` widgets.
Each card displays:
- The Report ID (`#14`).
- A dynamically colored status badge (Orange = Pending, Green = Resolved, Grey = Dismissed).
- The Reporter ID and the Accused ID (with distinct icons).
- The text reason for the report.

### Resolution Flow
If a report is `pending`, two outlined buttons appear: "Resolve" (Green) and "Dismiss" (Grey).
1. Tapping either button triggers `_showAdminNotesDialog()`, prompting the admin for optional internal notes (e.g., "User was banned for this violation").
2. The UI fires the respective `PATCH` request with the notes JSON payload.
3. Upon HTTP `200 OK`, a snackbar confirms the action, the list refreshes, the buttons disappear, and the status chip updates. If admin notes were provided, they render in a yellow sticky-note style container on the card.

---

## 14. Document Viewing: Interactive Media Sandbox

Because admins must verify high-resolution national ID cards, a thumbnail is insufficient.

When an admin taps a document in the `_buildImageCard` widget, it triggers `_showFullScreenImage()`.
This method pushes a full-screen `Dialog` containing an `InteractiveViewer`.
- **Pan & Zoom**: The `InteractiveViewer` is configured with `panEnabled: true`, `minScale: 0.5`, and `maxScale: 4.0`, allowing the admin to pinch-to-zoom and physically inspect micro-text on ID cards.
- **Loading State**: A `CircularProgressIndicator` utilizes `loadingProgress.expectedTotalBytes` to render a deterministic loading circle for large, high-res images.
- **Contextual Framing**: The dialog operates against a pure black background with an absolute-positioned top-left label (e.g., "ID Card Photo") and a top-right close button, ensuring an immersive, distraction-free analysis environment.

---
**End of Chapter**
