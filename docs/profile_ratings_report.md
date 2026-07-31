# Chapter: Profile Management & Rating System — Sanad (سند)

---

## Table of Contents

1. [Architectural Overview of Profile Management](#1-architectural-overview-of-profile-management)
2. [Data Layer: Rating Model (Database Schema)](#2-data-layer-rating-model-database-schema)
3. [Business Logic: Rating Rules and Enforcement](#3-business-logic-rating-rules-and-enforcement)
4. [Backend: `ratings.py` Endpoints](#4-backend-ratingspy-endpoints)
5. [Backend: `users.py` Endpoints](#5-backend-userspy-endpoints)
6. [Average Rating Calculation Engine](#6-average-rating-calculation-engine)
7. [Privacy Architecture: Private vs Public Data](#7-privacy-architecture-private-vs-public-data)
8. [Data Layer: `ProfileRepository`](#8-data-layer-profilerepository)
9. [State Management: Profile Cubits](#9-state-management-profile-cubits)
10. [UI/UX: Profile Settings Screen](#10-uiux-profile-settings-screen)
11. [Workflow: Avatar Upload Pipeline](#11-workflow-avatar-upload-pipeline)
12. [Workflow: Phone Number Update](#12-workflow-phone-number-update)
13. [UI/UX: Public Profile Screen](#13-uiux-public-profile-screen)
14. [UI/UX: The `RatingDialog`](#14-uiux-the-ratingdialog)

---

## 1. Architectural Overview of Profile Management

The Profile and Ratings module in Sanad acts as the digital identity and reputation engine for the platform. It enables users to customize their personal information while exposing a controlled, public-facing version of that data to build trust between volunteers and individuals needing help.

The system is highly decoupled:
- **Backend Models**: SQLAlchemy/SQLModel abstractions mapping exactly to PostgreSQL tables with strict constraints (`User`, `Rating`).
- **Backend Routers**: FastAPI endpoints separated by domain (`users.py` for identity, `ratings.py` for feedback).
- **Client Networking**: `ProfileRepository` abstracts HTTP `multipart/form-data` logic for image uploads.
- **Client State**: Split into `ProfileSettingsCubit` (mutations) and `PublicProfileCubit` (queries).
- **Client UI**: Separation of concerns between `ProfileSettingsScreen` (ephemeral editing state) and `PublicProfileScreen` (presentation).

---

## 2. Data Layer: Rating Model (Database Schema)

The `Rating` model in `backend/app/models/rating.py` maps to the `rating` table in PostgreSQL. It is designed to ensure data integrity and prevent orphaned records.

### Columns and Constraints
- **`id`**: `Integer` (Primary Key, Auto-increment).
- **`request_id`**: `Integer` (Foreign Key referencing `helprequest.id`). 
  - **Constraint**: `unique=True`. This enforce a strict 1-to-1 relationship; a single help request can only be rated exactly once.
  - **Cascade**: `ondelete="CASCADE"`. If a request is purged, its rating is automatically destroyed.
- **`volunteer_id`**: `Integer` (Foreign Key referencing `user.id`). Indexed for fast querying to compute average ratings.
- **`individual_id`**: `Integer` (Foreign Key referencing `user.id`). Identifies the author of the rating.
- **`rating`**: `Integer`. 
  - **Constraint**: A raw database-level constraint `CheckConstraint("rating >= 1 AND rating <= 5", name="ck_rating_value_range")` absolutely guarantees that corrupt or malicious API calls cannot insert invalid values like 0 or 6.
- **`comment`**: `String | None`. Optional text feedback.
- **`created_at`**: ISO-8601 formatted string, default-generated upon insertion.

---

## 3. Business Logic: Rating Rules and Enforcement

The system implements a rigid set of business rules governing *who* can rate *whom*. These are enforced in the `POST /ratings/` endpoint.

1. **Rating Range Validation**: The rating integer must strictly be between 1 and 5.
2. **Request Existence**: The referenced `request_id` must map to an existing `HelpRequest`.
3. **Completion Rule**: `help_request.status == HelpRequestStatus.COMPLETED`. Volunteers cannot be rated proactively or during a canceled request.
4. **Ownership Rule**: `current_user["sub"] == help_request.individual_id`. A user cannot forge a rating for someone else's request.
5. **Assignment Verification**: `volunteer_id == help_request.volunteer_id`. The user must submit the rating against the exact volunteer who successfully fulfilled the request.
6. **Idempotency Rule**: The database is queried for `Rating.request_id == request_id`. If a record exists, a `400 Bad Request` is thrown ("تم تقييم هذا الطلب مسبقاً" / "Request already rated"), acting as a secondary shield to the SQL `unique=True` constraint.

---

## 4. Backend: `ratings.py` Endpoints

This router manages the lifecycle of reputation data.

### `POST /ratings/`
Receives `Form(...)` data for `request_id`, `volunteer_id`, `rating`, and `comment`. It applies the six business rules detailed above, constructs a new `Rating` object, commits it to the database, and returns a success JSON.

### `GET /ratings/volunteer` (Authenticated)
Fetches the currently logged-in volunteer's ratings.
- Uses `aliased(User)` to execute an SQL `JOIN` between the `Rating` table and the `User` table (representing the individual who left the rating).
- Returns the computed `average_rating`, `total_ratings`, and a list of parsed reviews containing the `individual_name`.

### `GET /ratings/volunteer/{volunteer_id}` (Public)
An identical functional clone of the authenticated route, but accepts a generic `volunteer_id` path parameter, allowing any user (or admin) to fetch a specific volunteer's reviews.

### `GET /ratings/check/{request_id}`
A lightweight polling endpoint returning a boolean `{"exists": True/False}` to allow the client UI to know whether it should render a "Rate Volunteer" button for a completed request.

---

## 5. Backend: `users.py` Endpoints

This router is the heart of identity management.

### `GET /users/me/{user_id}`
Requires authentication and ensures the JWT `sub` matches `user_id`. Returns the comprehensive, private PII (Personally Identifiable Information) profile, including email, phone, age, gender, disability type, and raw paths to highly sensitive documents like `id_card_path` and `selfie_path`.

### `PUT /users/me/{user_id}`
Handles profile mutations.
- **Content-Type Routing**: It intelligently checks the `content-type` header. If it's `application/json`, it parses text updates. If it's `multipart/form-data`, it handles text *and* binary file streams simultaneously.
- Updates phone, password (with BCrypt hashing), and delegates to the [Avatar Upload Pipeline](#11-workflow-avatar-upload-pipeline).

### `POST /users/me/fcm-token`
Saves the Firebase Cloud Messaging device token to the database, enabling targeted push notifications.

### `GET /users/{user_id}/public_profile`
Returns the sanitized, public version of a user's data (see [Privacy Architecture](#7-privacy-architecture-private-vs-public-data)). Includes a highly optimized aggregation query to bundle ratings alongside the profile.

### `DELETE /users/{user_id}`
Executes a "right to be forgotten" cascade.
- **Authorization**: Ensures the caller is the account owner *or* a global admin.
- **Graceful Reversion**: If the deleted user is a volunteer with `accepted` requests, those requests are reverted back to `pending`, unassigned, and a Firebase push notification is fired to the affected individuals.
- **SQL Cascade**: The `session.delete(user)` triggers PostgreSQL foreign-key `CASCADE` rules, instantly wiping their chat messages, ratings, and tokens.

---

## 6. Average Rating Calculation Engine

Unlike some enterprise systems that rely on asynchronous cron-jobs to recalculate ratings, Sanad calculates them **On-The-Fly (in-memory) via Python**.

In `users.py` (`get_user_public_profile_v2`) and `ratings.py`:
1. The backend queries all `Rating` rows associated with a volunteer.
2. It initializes `total_score = 0`.
3. It iterates through the SQL rows, applying `total_score += r.rating`.
4. It performs `average = total_score / len(ratings)`.
5. Finally, it uses `round(average, 1)` (or `.2` depending on the route) to format it to a precise floating point.

**Why this approach?**
By doing the math in Python rather than writing an SQL `AVG()` aggregation, the backend can hit the database exactly once to fetch all rows, use those rows to build the array of text comments for the JSON response, *and* calculate the average simultaneously. This minimizes database round-trips to `O(1)`.

---

## 7. Privacy Architecture: Private vs Public Data

Sanad strictly partitions user data to prevent PII leakage.

**Private Data (`GET /users/me/{user_id}`)**:
- `email`, `age`, `gender`, `disability_type`, `id_card_path`, `is_active`.
- Accessible *only* to the account owner and admins.

**Public Data (`GET /users/{user_id}/public_profile`)**:
- `id`, `name`, `phone`, `role`, `selfie_path`.
- Appended Reputational Data: `average_rating`, `total_reviews`, and an array of `reviews` (containing comment text and reviewer names).
- Note: Phone numbers are considered public on this platform because calling is the primary fallback communication method between volunteers and individuals.

---

## 8. Data Layer: `ProfileRepository`

The `ProfileRepository` in Dart is a pure data class wrapping HTTP transactions into a `ProfileResult<T>` monad, shielding the UI from raw Exceptions.

- **`updateProfile`**: Uses `http.MultipartRequest` if a `selfieFile` (type `XFile`) is provided. It dynamically branches based on the platform:
  - `kIsWeb`: Converts the file to a byte array (`readAsBytes()`) to comply with browser sandbox restrictions.
  - Native (iOS/Android): Uses `MultipartFile.fromPath()` for efficient direct-to-disk streaming.
  - If no image is provided, it falls back to a standard JSON `PUT`.
- **`fetchPublicProfile`**: Calls the API and gracefully handles `HTTP 403`. If the JSON detail contains "حظر" (Ban), it yields a `ProfileResult.banned()` signal, causing the UI to trigger a global logout sequence.
- **`deleteAccount`** & **`deleteReview`**: Execute HTTP `DELETE` requests with appropriate token injection.

---

## 9. State Management: Profile Cubits

### `ProfileSettingsCubit`
Handles the volatile state of editing a profile (`ProfileSettingsStatus.loading`, `success`, `failure`, `accountDeleted`).
- **Client-Side Validation**: Executes synchronous regex checks `isValidPhone(newPhone)` and length checks `isPasswordValid(password)` *before* issuing network requests to save server bandwidth.

### `PublicProfileCubit`
Manages the presentation state of a public profile.
- Initiates `fetchProfile()` upon initialization.
- **`expandedReviewIds` Set**: Maintains a local state cache of `reviewId` integers. If a review has a comment longer than 3 lines, the UI shows a "Read More" button. Clicking it adds the ID to this `Set`, forcing a widget rebuild to expand the text.
- Supports admin review deletion, automatically triggering a data re-fetch upon success to recalculate averages.

---

## 10. UI/UX: Profile Settings Screen

The `ProfileSettingsScreen` is a comprehensive settings hub utilizing Material 3 components.

- **Avatar Stack**: A `CircleAvatar` displaying the user's current network image. A positioned `Icons.camera_alt` button in the bottom right acts as the image picker trigger.
- **Identity Fields**: Renders the user's name and localized role text immutably below the avatar.
- **Phone Input**: A customized `TextField` with `keyboardType: TextInputType.phone`, a maximum length of 11, and a phone icon prefix.
- **Password Form**: Two TextFields (New Password, Confirm Password) bound to local state toggles (`_isPasswordVisible`, `_isConfirmPasswordVisible`) switching between `Icons.visibility` and `visibility_off`.
- **Theme & Language**: Integrated widgets firing `ThemeCubit.setDark()` and `LocaleCubit.setLocale()` to mutate the global app shell instantly without network requests.
- **Destructive Actions**: The "Delete Account" button pushes a critical `AlertDialog` requiring explicit confirmation before calling the Cubit to nuke the database records.

---

## 11. Workflow: Avatar Upload Pipeline

1. **Trigger**: User taps the camera icon in `ProfileSettingsScreen`.
2. **Capture**: The `image_picker` library opens the native gallery UI, constrained to `maxWidth: 800`, `maxHeight: 800`, and `imageQuality: 85`. This performs heavy client-side JPEG compression, saving bandwidth and backend storage.
3. **Local Preview**: The UI calls `setState` to cache the `Uint8List` byte array into `_webImage` and renders it immediately via `Image.memory`, providing instant visual feedback.
4. **Network**: `ProfileRepository.updateProfile` binds the file to a multi-part form boundary.
5. **Backend Validation (`users.py`)**: Uses `validate_upload_file` to inspect the magic bytes (preventing users from uploading `.exe` files renamed to `.jpg`) and enforces a strict 5MB limit.
6. **Disk IO**: The backend uses `asyncio.to_thread` to write the file chunk to the server's filesystem asynchronously without blocking the FastAPI event loop.
7. **Cleanup**: It deletes the old avatar from the disk to prevent orphaned files from consuming server capacity over time.

---

## 12. Workflow: Phone Number Update

1. User inputs a new string into `_phoneController`.
2. The user taps "Save".
3. `ProfileSettingsCubit` executes `RegExp(r'^01[0-2,5]{1}[0-9]{8}$').hasMatch(phone)`. This regex strictly enforces Egyptian mobile number formats (11 digits starting with 010, 011, 012, or 015).
4. If valid, the PUT request is fired.
5. The backend (`users.py`) intercepts the value and passes it through `validate_phone_or_raise(phone)` to ensure uniqueness against the `User` database table. If a duplicate exists, it throws a `400 Bad Request`.
6. Upon success, the UI flashes a green `SnackBar` and clears the password input fields.

---

## 13. UI/UX: Public Profile Screen

The `PublicProfileScreen` renders the read-only presentation layer.

- **Header Layer**: A `SliverToBoxAdapter` rendering the profile picture, name, and role.
- **Quick Action**: An `InkWell` wrapping the phone number. Tapping it invokes the `url_launcher` package with the `tel:` scheme, instantly opening the device's native phone dialer application.
- **Statistics**: For volunteers, it renders custom `_buildStatBox` widgets showing the average rating with a gold star icon and the total review count.
- **Review List**: A `SliverList` rendering custom `Card` widgets. Each card displays:
  - Reviewer name and localized date.
  - A dynamic 5-star row (e.g., 4 filled `Icons.star` and 1 empty `Icons.star_border`).
  - The text comment. If truncated, a localized "Read More/Less" button is appended.
- **Admin Superpowers**: If `currentUserRole == 'admin'`, the screen dynamically injects a red `Icons.delete_forever` icon next to the date of every review. Tapping it invokes a confirmation dialog, executing `ProfileRepository.deleteReview()` to purge fraudulent feedback.
- **Abuse Reporting**: If the viewer is not looking at their own profile, a flag icon appears in the `AppBar`. Tapping it mounts an `AlertDialog` wired to `ReportRepository.submitReport()`, capturing a text reason to send to the admin dashboard.

---

## 14. UI/UX: The `RatingDialog`

When a request reaches `COMPLETED` status, the individual is prompted with the `RatingDialog`.

### UI Composition
- **Modal Wrapper**: A styled Material `Dialog` with rounded corners.
- **Header**: Contains a gold star graphic and the string "Rate [Volunteer Name]".
- **Interactive Stars**: A `FittedBox` containing a row of five `Icons.star_border`. Tapping a star calls `setState(() => selectedRating = index + 1)`, instantly turning that star and all preceding stars into solid `Icons.star`. The `FittedBox` protects against `RenderFlex` overflow exceptions on very narrow mobile screens.
- **Comment Form**: A 3-line `TextField` capturing optional text feedback.

### Submission Logic
- Validates that `selectedRating > 0` locally, throwing an orange `SnackBar` if the user tries to submit 0 stars.
- Constructs an `http.MultipartRequest` targeting `/ratings/`.
- Injects the JWT bearer token via the `locator<ApiClient>()` singleton.
- Manages an `isSubmitting` boolean state to disable the "Submit" button and render a `CircularProgressIndicator` during the network request, preventing double-submissions.
- Upon an HTTP `200` response, the dialog issues `Navigator.pop(context, true)`, returning control to the parent screen (which subsequently removes the "Rate Volunteer" button from the Help Request card).

---
**End of Chapter**
