# Chapter: Authentication & Security System — Sanad (سند)

---

## Table of Contents

1. [Complete Auth Flow Overview](#1-complete-auth-flow-overview)
2. [Registration Screen — Detailed Analysis](#2-registration-screen--detailed-analysis)
3. [Login Screen — Detailed Analysis](#3-login-screen--detailed-analysis)
4. [Forgot Password Flow — Three-Step Walkthrough](#4-forgot-password-flow--three-step-walkthrough)
5. [JWT System — Access & Refresh Token Lifecycle](#5-jwt-system--access--refresh-token-lifecycle)
6. [Password Security — SHA-256 + bcrypt Pipeline](#6-password-security--sha-256--bcrypt-pipeline)
7. [Middleware — Banned User Enforcement](#7-middleware--banned-user-enforcement)
8. [Rate Limiting — SlowAPI Configuration](#8-rate-limiting--slowapi-configuration)
9. [Input Validation — Phone & Password Rules](#9-input-validation--phone--password-rules)
10. [Flutter Secure Storage — Token Persistence](#10-flutter-secure-storage--token-persistence)
11. [Backend API Endpoints — Complete Specification](#11-backend-api-endpoints--complete-specification)
12. [WebSocket Authentication — Token-as-First-Message](#12-websocket-authentication--token-as-first-message)

---

## 1. Complete Auth Flow Overview

The Sanad authentication system implements a **stateless JWT-based architecture** with refresh token rotation. The system spans 16 source files across the Flutter client and FastAPI backend. The complete lifecycle is:

```
┌─────────────────────────────────────────────────────────────────────────────────┐
│                          SANAD AUTHENTICATION LIFECYCLE                         │
│                                                                                 │
│  REGISTER ──► LOGIN ──► USE APP ──► TOKEN EXPIRES ──► AUTO-REFRESH ──► LOGOUT  │
│     │            │          │              │                │             │      │
│  POST /register  │   Bearer JWT        401 response   POST /auth/refresh │      │
│  (multipart)     │   on every       ───────────────►  (rotate tokens)    │      │
│     │            │   request              │                │             │      │
│     ▼            ▼          ▼              ▼                ▼             ▼      │
│  DB: User    DB: RefreshToken  Middleware     ApiClient      New tokens   Revoke │
│  created     created          ban-check      intercepts     stored in    refresh│
│              tokens stored    on every req   401 silently    SecureStorage token │
│              in SecureStorage                                              │    │
└─────────────────────────────────────────────────────────────────────────────────┘
```

### 1.1 Architectural Layers

The auth system is divided into clean architectural layers on the Flutter side:

| Layer | File(s) | Responsibility |
|-------|---------|----------------|
| **UI** | [login_screen.dart](file:///c:/Projects/Sanad_Project/mobile_app/lib/features/auth/ui/screens/login_screen.dart), [register_screen.dart](file:///c:/Projects/Sanad_Project/mobile_app/lib/features/auth/ui/screens/register_screen.dart), forgot_password_*.dart | Renders forms, handles ephemeral state (text controllers, visibility toggles), reacts to Cubit state changes |
| **Logic (Cubit)** | [login_cubit.dart](file:///c:/Projects/Sanad_Project/mobile_app/lib/features/auth/logic/cubit/login_cubit.dart), [register_cubit.dart](file:///c:/Projects/Sanad_Project/mobile_app/lib/features/auth/logic/cubit/register_cubit.dart), [forgot_password_cubit.dart](file:///c:/Projects/Sanad_Project/mobile_app/lib/features/auth/logic/cubit/forgot_password_cubit.dart) | Manages operation status (initial → loading → success/failure/banned), client-side validation, delegates to repository |
| **Data (Repository)** | [auth_repository.dart](file:///c:/Projects/Sanad_Project/mobile_app/lib/features/auth/data/repositories/auth_repository.dart) | Executes HTTP requests, parses responses, stores tokens, wraps results in `AuthResult<T>` |
| **Core (ApiClient)** | [api_service.dart](file:///c:/Projects/Sanad_Project/mobile_app/lib/core/services/api_service.dart) | JWT injection interceptor, automatic 401→refresh→retry cycle, ban detection |

---

## 2. Registration Screen — Detailed Analysis

### 2.1 UI Structure — Multi-Page Wizard

The registration screen ([register_screen.dart](file:///c:/Projects/Sanad_Project/mobile_app/lib/features/auth/ui/screens/register_screen.dart), 763 lines) implements a **4-page wizard** using `PageView` with `NeverScrollableScrollPhysics` (user cannot swipe between pages — must use buttons). A `LinearProgressIndicator` shows completion as `(_currentPage + 1) / 4`.

#### Page 1 — Personal Data (`_buildPage1`)
| Field | Controller | Type | Validation | Required |
|-------|-----------|------|------------|----------|
| Full Name | `_nameCtrl` | `TextInputType.text` | Not empty | Yes |
| Age | `_ageCtrl` | `TextInputType.number` | Not empty | Yes |
| Gender | `_gender` (dropdown) | `DropdownButtonFormField` | Defaults to `'male'` | Yes |
| Phone | `_phoneCtrl` | `TextInputType.phone` | Not empty (further validated in Cubit) | Yes |

This page also includes a **voice registration card** — a deep purple gradient banner that allows visually impaired users to fill the form by speaking. The `VoiceFlowMixin` drives a state machine with states: `idle → speakingQuestion → speakingCountdown → listening → confirming → done`.

#### Page 2 — Login Data (`_buildPage2`)
| Field | Controller | Type | Validation |
|-------|-----------|------|------------|
| Email | `_emailCtrl` | `TextInputType.emailAddress` | Not empty, must contain `@` |
| Password | `_passwordCtrl` | obscured | Length ≥ 6 characters (client-side); server enforces full complexity |
| Confirm Password | `_confirmCtrl` | obscured | Must match `_passwordCtrl.text` |

A grey hint below the password field reads: *"Min 8 chars, uppercase, lowercase, number & special character"*.

#### Page 3 — Account Type (`_buildPage3`)
| Field | Widget | Options |
|-------|--------|---------|
| Role | `DropdownButtonFormField` | `'needy'` (individual with disability) or `'volunteer'` |
| Disability Type | Conditional dropdown (shown only when role=needy) | Physical, Visual, Hearing, Mental, Learning Difficulties, Other |
| Custom Disability | `_customDisCtrl` (shown only when disability='other') | Free text |

The `RegisterCubit.resolveDisabilityValue()` static method maps the English key to the Arabic label stored in the database (e.g., `'physical'` → `'حركية'`).

#### Page 4 — Required Documents (`_buildPage4`)
| Upload | Variable | Source | Purpose |
|--------|----------|--------|---------|
| ID Card | `_idCardImage` | `ImagePicker.pickImage(source: ImageSource.gallery)` | Identity verification by admin |
| Selfie | `_selfieImage` | `ImagePicker.pickImage(source: ImageSource.gallery)` | Face-match verification by admin |

Both images are **compressed** before upload using `ImageUtils.compressImage()` → `flutter_image_compress`. If compression fails, the original bytes are sent. The compressed file extension is always `.jpg`.

### 2.2 Client-Side Validation (RegisterCubit)

Before the HTTP request is dispatched, [register_cubit.dart](file:///c:/Projects/Sanad_Project/mobile_app/lib/features/auth/logic/cubit/register_cubit.dart) performs two critical checks:

1. **Phone validation** — `isValidPhone()` uses regex `^01[0-2,5]{1}[0-9]{8}$` (Egyptian format). On failure, emits `RegisterStatus.failure` with `errorMessage: 'invalid_phone'`.
2. **Media validation** — If either `idCardImage` or `selfieImage` is null, emits failure with `errorMessage: 'media_required'`.

### 2.3 Server-Side Processing (POST /register/)

The backend [auth.py](file:///c:/Projects/Sanad_Project/backend/app/routes/auth.py) `register()` function executes these steps in order:

1. **Phone validation** — `validate_phone_or_raise(phone)` — raises HTTP 400 if format is invalid.
2. **Password complexity** — `validate_password_strength(password)` — raises HTTP 400 with Arabic messages for each rule violation.
3. **Duplicate email check** — Queries `User.email == email`; raises HTTP 400 `"البريد الإلكتروني مسجل بالفعل"`.
4. **File upload** — `validate_and_save_image()` for both `id_card` and `selfie`:
   - Validates MIME type: only `image/jpeg`, `image/png`, `image/webp` allowed (HTTP 415).
   - Validates extension: only `.jpg`, `.jpeg`, `.png`, `.webp` (HTTP 415).
   - Enforces **5MB size limit** — reads in 1MB chunks, raises HTTP 413 if exceeded.
   - Generates a unique filename: `{prefix}_{timestamp}_{uuid}{ext}`.
   - **Writes to disk off the event loop** via `asyncio.to_thread()` to avoid blocking async workers.
   - On write failure, cleans up partial files.
5. **Password hashing** — `hash_password(password)` (SHA-256 + bcrypt — see §6).
6. **Database insert** — Creates `User` record. On failure, rolls back transaction AND deletes uploaded files.
7. **Response** — `{"status": "success", "user_id": <int>}`.

### 2.4 Atomicity Guarantees

The registration implements **manual two-phase cleanup**:
- A `saved_files: list[str]` tracks every file written to disk.
- If the selfie upload fails after the ID card was saved, the ID card file is deleted.
- If the DB commit fails after both files are saved, both files are deleted and the session is rolled back.

---

## 3. Login Screen — Detailed Analysis

### 3.1 UI Structure

The [login_screen.dart](file:///c:/Projects/Sanad_Project/mobile_app/lib/features/auth/ui/screens/login_screen.dart) (329 lines) is a single-page `Form` with two fields:

| Field | Key | Controller | Validation |
|-------|-----|-----------|------------|
| Email | `login_email_field` | `_emailCtrl` | Not empty, must contain `@` |
| Password | `login_password_field` | `_passwordCtrl` | Not empty |

The password field has a **visibility toggle** (`_isPasswordHidden`) — an `IconButton` suffix that alternates between `Icons.visibility_off` and `Icons.visibility`.

### 3.2 State Machine (LoginCubit → LoginState)

[login_state.dart](file:///c:/Projects/Sanad_Project/mobile_app/lib/features/auth/logic/cubit/login_state.dart) defines five statuses:

```
enum LoginStatus { initial, loading, success, failure, banned }
```

The `LoginState` class (Equatable) carries:
- `status` — current operation phase
- `user` — `UserModel?` populated on success
- `errorMessage` — `String?` populated on failure

### 3.3 BlocConsumer Listener — State Reactions

The `BlocConsumer` listener in the login screen handles each state transition:

| Status | UI Action |
|--------|-----------|
| `loading` | Shows a **modal dialog** with `WaveLoader` animation and localized "Logging in..." text. The dialog is non-dismissible (`barrierDismissible: false`). |
| `success` | Dismisses the dialog, shows a green SnackBar `"Welcome, {name}"`, then navigates to the role-appropriate dashboard: `admin` → `AdminDashboardScreen`, `volunteer` → `VolunteerDashboard` (with WebSocket service), `needy` → `IndividualDashboard`. |
| `failure` | Dismisses the dialog, shows a red SnackBar with either `errorServerDown` (for connection_error) or `errorLoginFailed`. |
| `banned` | Dismisses the dialog, navigates to `AppRouter.banned` (the `BannedScreen`). |

### 3.4 Accessibility

On `initState`, the login screen:
1. Requests **microphone permission** via `Permission.microphone.request()`.
2. If `VoiceCubit.isEnabled`, speaks via TTS: *"مرحبًا بك في شاشة سند. شاشة تسجيل الدخول. يرجى إدخال البريد الإلكتروني وكلمة المرور للمتابعة."*

### 3.5 Server-Side Login Logic (POST /login/)

1. Query user by `email`.
2. If user not found OR `verify_password()` fails → HTTP 400 `"الإيميل أو كلمة المرور غير صحيحة"` (generic error — does not reveal whether the email exists).
3. If `user.is_active == False` → returns `{"status": "banned", "message": "..."}` (HTTP 200, not 403 — the client checks `status`).
4. Creates **access token** via `create_access_token(data={"sub": str(user.id), "role": user.role})`.
5. Creates **refresh token**: `create_refresh_token()` → `secrets.token_urlsafe(48)`.
6. Hashes the refresh token with SHA-256 before storing in DB: `hash_token(raw_refresh)`.
7. Stores `RefreshToken(user_id, token_hash, expires_at)` — expires in `REFRESH_TOKEN_EXPIRE_DAYS` (default: 7 days).
8. Returns the **raw** refresh token to the client (the hashed version stays in the DB; the client never sees the hash).

---

## 4. Forgot Password Flow — Three-Step Walkthrough

The forgot password system uses a **single shared `ForgotPasswordCubit`** instance across all three screens. This instance is passed via `BlocProvider.value` during navigation, preserving state (phone number, OTP code) across the flow.

### 4.1 Step 1 — Enter Phone Number

**Screen**: [forgot_password_phone_screen.dart](file:///c:/Projects/Sanad_Project/mobile_app/lib/features/auth/ui/screens/forgot_password_phone_screen.dart)

| Field | Validation |
|-------|------------|
| Phone Number | Not empty; must match `^01[0-2,5]{1}[0-9]{8}$` (Egyptian format) |

**Flow**:
1. User enters phone → taps "Send Code".
2. Cubit calls `AuthRepository.sendOtp(phone: phone)`.
3. Repository sends `POST /auth/forgot-password` with `phone_number` form field.
4. **Backend** ([auth.py L250-282](file:///c:/Projects/Sanad_Project/backend/app/routes/auth.py#L250-L282)):
   - Validates Egyptian phone format.
   - Queries `User.phone == phone_number`; raises HTTP 404 if unregistered.
   - Deletes **expired** OTPs for this phone from the `PasswordReset` table.
   - Generates a 6-digit OTP: `secrets.randbelow(900000) + 100000` (guarantees 100000–999999 range).
   - Sets `expires_at = now + 5 minutes`.
   - Stores OTP in `PasswordReset(phone_number, otp_code, expires_at)`.
   - Calls `send_otp_sms(phone_number, otp_code)` via the Twilio SMS service.
   - If `SMS_ENABLED=false` (development mode), the OTP is logged to console instead of actually sent.
5. On `ForgotPasswordStatus.otpSent`, the screen navigates to the OTP screen, passing the same Cubit instance via `BlocProvider.value`.

### 4.2 Step 2 — Enter OTP Code

**Screen**: [forgot_password_otp_screen.dart](file:///c:/Projects/Sanad_Project/mobile_app/lib/features/auth/ui/screens/forgot_password_otp_screen.dart)

| Field | Validation |
|-------|------------|
| OTP Code | Exactly 6 digits, numeric keyboard, `maxLength: 6`, `letterSpacing: 8.0` for visual separation |

**Flow**:
1. User enters 6-digit code → taps "Verify".
2. Cubit calls `AuthRepository.verifyOtp(phone, otpCode)`.
3. Repository sends `POST /auth/verify-otp` with `phone_number` and `otp_code`.
4. **Backend** ([auth.py L284-301](file:///c:/Projects/Sanad_Project/backend/app/routes/auth.py#L284-L301)):
   - Queries `PasswordReset` for matching `phone_number` + `otp_code`, ordered by descending `id` (most recent first).
   - If no match → HTTP 400 `"رمز التحقق غير صحيح"`.
   - If `datetime.now() > reset_entry.expires_at` → HTTP 400 `"انتهت صلاحية رمز التحقق"`.
   - On success → `{"status": "success"}`.
5. On `ForgotPasswordStatus.otpVerified`, navigates to the reset screen, passing `phone` and `otpCode` as constructor arguments.

### 4.3 Step 3 — Set New Password

**Screen**: [forgot_password_reset_screen.dart](file:///c:/Projects/Sanad_Project/mobile_app/lib/features/auth/ui/screens/forgot_password_reset_screen.dart)

| Field | Validation |
|-------|------------|
| New Password | Not empty, length ≥ 6 (client-side); full complexity rules (server-side) |
| Confirm Password | Not empty, must match new password |

**Flow**:
1. User enters new password + confirmation → taps "Change".
2. Client validates password match. If mismatch → red SnackBar (no API call).
3. Cubit calls `AuthRepository.resetPassword(phone, otpCode, newPassword)`.
4. **Backend** ([auth.py L303-341](file:///c:/Projects/Sanad_Project/backend/app/routes/auth.py#L303-L341)):
   - Enforces `validate_password_strength(new_password)` — full complexity rules.
   - Re-verifies OTP (same query as step 2 — prevents replay if the OTP was invalidated between screens).
   - Checks expiry again.
   - Looks up user by phone → updates `user.password = hash_password(new_password)`.
   - **Cleans up all OTPs** for this phone number: `DELETE FROM passwordreset WHERE phone_number = ?`.
5. On `ForgotPasswordStatus.passwordReset`, navigates directly to `/login` via `context.go('/login')`.

---

## 5. JWT System — Access & Refresh Token Lifecycle

### 5.1 Access Token

| Property | Value |
|----------|-------|
| Algorithm | HS256 (HMAC-SHA256) |
| Library | `python-jose[cryptography]` |
| Secret Key | Loaded from `SECRET_KEY` env var; raises `ValueError` if missing or set to a known placeholder |
| Default Expiry | 15 minutes (`ACCESS_TOKEN_EXPIRE_MINUTES` env var) |
| Payload Claims | `sub` (user ID as string), `role` (user role string), `exp` (expiry timestamp) |
| Created by | [security.py → create_access_token()](file:///c:/Projects/Sanad_Project/backend/app/security.py#L61-L69) |

### 5.2 Refresh Token

| Property | Value |
|----------|-------|
| Format | `secrets.token_urlsafe(48)` — 48 bytes of cryptographic randomness, base64url-encoded (64 characters) |
| DB Storage | SHA-256 hash of the raw token (`hash_token()`) — the raw token is **never** stored server-side |
| DB Column | `RefreshToken.token_hash` — `VARCHAR(64)`, unique constraint |
| Expiry | Configurable via `REFRESH_TOKEN_EXPIRE_DAYS` env var, default: 7 days |
| Revocation | `is_revoked: bool` column — set to `True` on logout or rotation |

### 5.3 Refresh Token Rotation

When a client exchanges a refresh token for new tokens via `POST /auth/refresh` ([auth.py L206-247](file:///c:/Projects/Sanad_Project/backend/app/routes/auth.py#L206-L247)):

1. Hash the incoming raw token → look up `RefreshToken` where `token_hash` matches, `is_revoked == False`, and `expires_at > now`.
2. If not found → HTTP 401.
3. Check that the associated user exists and `is_active == True` → HTTP 401 if inactive.
4. **Revoke the old token** — `db_token.is_revoked = True`.
5. **Issue a new refresh token** — `create_refresh_token()` → new hash → new DB row.
6. **Issue a new access token** — `create_access_token({"sub": str(user.id), "role": user.role})`.
7. Return both new tokens to the client.

This "rotate-on-use" pattern means **each refresh token can only be used once**. If an attacker steals and uses a refresh token, the legitimate user's next refresh attempt will fail (old token revoked), signaling a compromise.

### 5.4 Client-Side Auto-Refresh (ApiClient)

The [ApiClient](file:///c:/Projects/Sanad_Project/mobile_app/lib/core/services/api_service.dart) implements a **transparent 401-intercept-refresh-retry** mechanism at two levels:

#### Level 1: `send()` override (BaseClient interceptor)

```
Request → inject Bearer token → send → 401?
  ├── Public endpoint? → pass through (don't touch tokens)
  ├── _tryRefreshViaPlainHttp() ──► raw http.post to /auth/refresh
  │     ├── Success → store new tokens → clone & retry original request ONCE
  │     └── Failure → clearTokens() → logout → redirect to login
  └── Non-401 → return response
```

**Critical design decision**: `_tryRefreshViaPlainHttp()` uses **raw `http.post()`** — NOT `this` (the `ApiClient`) or `_inner` — to completely bypass the `send()` interceptor. This prevents an infinite recursive loop: if the refresh endpoint itself returned 401, a naïve implementation would trigger another refresh, which would trigger another, ad infinitum.

#### Level 2: `postJson()` method

The `postJson()` helper wraps calls in `_withRefresh()`, which:
1. Executes the HTTP call.
2. If 401 and `_onTokenRefresh` is set → calls the callback (which invokes `AuthRepository.refreshAccessToken()`).
3. If refresh succeeds → retries the original call exactly once.

The `_onTokenRefresh` callback is wired in [locator.dart](file:///c:/Projects/Sanad_Project/mobile_app/lib/core/di/locator.dart#L62-L64) after both `ApiClient` and `AuthRepository` singletons are registered, avoiding a circular dependency.

---

## 6. Password Security — SHA-256 + bcrypt Pipeline

### 6.1 The Problem

bcrypt has a **72-byte input limit** (defined by the Blowfish cipher block size). Passwords longer than 72 bytes are silently truncated. Furthermore, `passlib` (a popular Python wrapper) triggers an internal error when it detects this limit during backend checks.

### 6.2 The Solution

[security.py](file:///c:/Projects/Sanad_Project/backend/app/security.py#L10-L24) implements a **two-stage pipeline**:

```
User Password (arbitrary length)
    │
    ▼
SHA-256 hash (hexdigest) ──► 64 hex characters (fixed length, always < 72 bytes)
    │
    ▼
bcrypt hash (with salt) ──► stored in database
```

#### Function: `_prepare(password: str) → bytes`
1. Encode password to UTF-8 bytes.
2. Compute SHA-256 hash → hexadecimal digest (64 characters).
3. Encode hex string to UTF-8 bytes → return.

#### Function: `hash_password(password: str) → str`
1. `_prepare(password)` → 64-byte hex string.
2. `bcrypt.hashpw(prepared, bcrypt.gensalt())` → bcrypt hash.
3. Decode to string for database storage.

#### Function: `verify_password(plain_password: str, hashed_password: str) → bool`
1. `_prepare(plain_password)` → 64-byte hex string.
2. `bcrypt.checkpw(prepared, hashed_password.encode("utf-8"))` → bool.

### 6.3 Security Analysis

- **No truncation**: SHA-256 always produces exactly 64 hex chars, well under bcrypt's 72-byte limit.
- **Entropy preservation**: SHA-256 has 256 bits of output entropy — more than bcrypt's effective key schedule entropy (~184 bits for the 72-byte input).
- **No raw password in memory longer than necessary**: `_prepare()` immediately replaces the raw password with a fixed-length derived value.
- **Salt handled by bcrypt**: `bcrypt.gensalt()` generates a cryptographically random 16-byte salt embedded in the hash output.

---

## 7. Middleware — Banned User Enforcement

### 7.1 Implementation

[middleware.py](file:///c:/Projects/Sanad_Project/backend/app/middleware.py) registers a single HTTP middleware function `ban_check_middleware` on every request:

```python
app.middleware("http")(ban_check_middleware)
```

### 7.2 Logic Flow

```
Incoming HTTP Request
    │
    ▼
Path starts with SAFE_PATHS? ──► YES → pass through (no check)
    │                            (/uploads, /docs, /openapi, /auth, /login, /register)
    NO
    │
    ▼
Authorization header present and starts with "Bearer "?
    │
    NO → pass through (route dependencies will handle auth)
    │
    YES
    │
    ▼
Decode JWT → extract user_id from "sub" claim
    │
    ▼
Query database: session.get(User, user_id)
    │
    ▼
user.is_active == False? ──► YES → Return HTTP 403
    │                         body: {"detail": "لقد تم حظر حسابك لسوء سلوكك"}
    NO
    │
    ▼
Pass through to route handler
```

### 7.3 Client-Side Ban Handling

[ApiService.handleBanCheck()](file:///c:/Projects/Sanad_Project/mobile_app/lib/core/services/api_service.dart#L193-L208) is called after every API response. If it detects a 403 with the ban message (or any response body containing `'حظر'`), it:

1. Shows a **non-dismissible AlertDialog** with the localized ban message.
2. On "OK" tap, navigates to `BannedScreen` and **clears the entire navigation stack** (`pushAndRemoveUntil(..., (route) => false)`).

---

## 8. Rate Limiting — SlowAPI Configuration

### 8.1 Setup

[limiter.py](file:///c:/Projects/Sanad_Project/backend/app/limiter.py) creates a shared `Limiter` singleton keyed by `get_remote_address` (client IP). The limiter is attached to the FastAPI app in [main.py](file:///c:/Projects/Sanad_Project/backend/main.py#L40-L42):

```python
app.state.limiter = limiter
app.add_exception_handler(RateLimitExceeded, _rate_limit_exceeded_handler)
app.add_middleware(SlowAPIMiddleware)
```

### 8.2 Protected Endpoints

| Endpoint | Limit | Justification |
|----------|-------|---------------|
| `POST /register/` | **3/minute** | Prevents automated mass account creation |
| `POST /login/` | **5/minute** | Mitigates brute-force password guessing |
| `POST /auth/forgot-password` | **3/minute** | Prevents OTP flooding (each OTP costs an SMS) |
| `POST /auth/verify-otp` | **5/minute** | Mitigates brute-force OTP guessing (10⁶ combinations / 5 per minute = 200,000 minutes to exhaust) |
| `POST /auth/reset-password` | **3/minute** | Prevents password-reset abuse |

### 8.3 Behavior on Rate Limit Exceeded

When a client exceeds the rate limit, SlowAPI returns HTTP **429 Too Many Requests** with a `Retry-After` header. The `_rate_limit_exceeded_handler` produces a standardized JSON error response.

---

## 9. Input Validation — Phone & Password Rules

### 9.1 Egyptian Phone Number Validation

[validators.py → validate_phone()](file:///c:/Projects/Sanad_Project/backend/app/validators.py#L4-L7):

**Regex**: `^01[0-2,5]{1}[0-9]{8}$`

| Position | Rule | Explanation |
|----------|------|-------------|
| 0-1 | `01` | All Egyptian mobile numbers start with `01` |
| 2 | `[0-2,5]` | Third digit must be 0, 1, 2, or 5 — corresponding to Vodafone (010), Etisalat (011), Orange (012), WE (015) |
| 3-10 | `[0-9]{8}` | Remaining 8 digits are any number |
| Total | 11 digits | Standard Egyptian mobile phone length |

The same regex is duplicated on the **client side** in `RegisterCubit.isValidPhone()` and in the `ForgotPasswordPhoneScreen` form validator, providing instant feedback before the request reaches the server.

### 9.2 Password Complexity Enforcement

[validators.py → validate_password_strength()](file:///c:/Projects/Sanad_Project/backend/app/validators.py#L17-L35):

| Rule | Regex | Error Message (Arabic) |
|------|-------|----------------------|
| Minimum 8 characters | `len(password) < 8` | كلمة المرور يجب أن تتكون من 8 أحرف على الأقل |
| At least 1 uppercase letter | `[A-Z]` | كلمة المرور يجب أن تحتوي على حرف كبير واحد على الأقل |
| At least 1 lowercase letter | `[a-z]` | كلمة المرور يجب أن تحتوي على حرف صغير واحد على الأقل |
| At least 1 digit | `[0-9]` | كلمة المرور يجب أن تحتوي على رقم واحد على الأقل |
| At least 1 special character | `[!@#$%^&*(),.?":{}|<>]` | كلمة المرور يجب أن تحتوي على رمز خاص واحد على الأقل |

Each rule is checked independently. The **first** failing rule raises an `HTTPException(status_code=400)` with the corresponding Arabic message — only one error is reported per attempt.

---

## 10. Flutter Secure Storage — Token Persistence

### 10.1 Storage Mechanism

The project uses `flutter_secure_storage` (version ^9.2.2) which provides platform-native encrypted storage:

| Platform | Underlying Mechanism |
|----------|---------------------|
| Android | **Android Keystore** — hardware-backed encryption on supported devices. Keys are stored in the TEE (Trusted Execution Environment) and never leave it. Values are AES-CBC encrypted with a master key derived from the Keystore. |
| iOS | **iOS Keychain** — Apple's secure enclave-backed credential storage. Data is encrypted at rest and protected by the device passcode. |

### 10.2 Keys Used

| Key | Written by | Read by | Deleted by |
|-----|-----------|---------|-----------|
| `access_token` | `AuthRepository.login()`, `AuthRepository.refreshAccessToken()`, `ApiClient._tryRefreshViaPlainHttp()` | `ApiClient.send()` (every HTTP request), `WebSocketService._connectInternal()` (WebSocket auth) | `ApiClient.clearTokens()`, `AuthRepository.logout()` |
| `refresh_token` | `AuthRepository.login()`, `AuthRepository.refreshAccessToken()`, `ApiClient._tryRefreshViaPlainHttp()` | `AuthRepository.refreshAccessToken()`, `ApiClient._tryRefreshViaPlainHttp()` | `ApiClient.clearTokens()`, `AuthRepository.logout()` |

### 10.3 Singleton Instance

Both `AuthRepository` and `ApiClient` declare `static const _storage = FlutterSecureStorage()`. Since `FlutterSecureStorage` is stateless (all operations delegate to platform channels), multiple instances are safe — they all read/write the same platform-native keystore.

### 10.4 Token Deletion on Logout

[AuthRepository.logout()](file:///c:/Projects/Sanad_Project/mobile_app/lib/features/auth/data/repositories/auth_repository.dart#L320-L357) implements a carefully ordered shutdown:

1. **Step 1 (awaited)**: `Future.wait([_storage.delete('access_token'), _storage.delete('refresh_token')])` — both deletions run in parallel and are awaited. This is local I/O and completes in milliseconds.
2. **Step 2 (fire-and-forget)**: `WebSocketService.disconnect(shouldReconnect: false)` — closes the WebSocket connection. Intentionally NOT awaited; errors are swallowed via `.catchError((_) {})`.
3. **Step 3 (fire-and-forget + timeout)**: `ApiClient.postJson('/auth/logout', {})` — revokes the refresh token server-side. Wrapped in `unawaited()` with a **3-second hard timeout** so a slow/unreachable server can never block the UI.

---

## 11. Backend API Endpoints — Complete Specification

### 11.1 POST /register/

| Property | Value |
|----------|-------|
| Rate Limit | 3/minute |
| Content-Type | `multipart/form-data` |
| Auth Required | No |

**Request Form Fields**:

| Field | Type | Required | Validation |
|-------|------|----------|------------|
| `name` | string | Yes | — |
| `email` | string | Yes | Unique in DB |
| `password` | string | Yes | 8+ chars, upper, lower, digit, special |
| `role` | string | Yes | `'needy'` or `'volunteer'` |
| `phone` | string | Yes | Egyptian format `01[0-2,5]XXXXXXXX` |
| `age` | string | Yes | — |
| `gender` | string | Yes | — |
| `disability_type` | string | No | Empty string if not applicable |
| `id_card` | file | Yes | JPEG/PNG/WebP, ≤5MB |
| `selfie` | file | Yes | JPEG/PNG/WebP, ≤5MB |

**Responses**:

| Status | Body | Condition |
|--------|------|-----------|
| 200 | `{"status": "success", "user_id": <int>}` | Account created |
| 400 | `{"detail": "البريد الإلكتروني مسجل بالفعل"}` | Duplicate email |
| 400 | `{"detail": "<Arabic validation message>"}` | Phone or password validation failure |
| 413 | `{"detail": "حجم ملف ... يتجاوز 5 ميجابايت"}` | File exceeds 5MB |
| 415 | `{"detail": "نوع الملف غير مدعوم..."}` | Invalid file MIME type or extension |
| 429 | Rate limit exceeded | More than 3 requests/minute from same IP |

---

### 11.2 POST /login/

| Property | Value |
|----------|-------|
| Rate Limit | 5/minute |
| Content-Type | `multipart/form-data` (uses `Form(...)`) |
| Auth Required | No |

**Request Fields**: `email` (string), `password` (string)

**Responses**:

| Status | Body | Condition |
|--------|------|-----------|
| 200 | `{"status": "success", "user_id": <int>, "name": "...", "role": "...", "phone": "...", "selfie_path": "...", "is_active": true, "access_token": "...", "refresh_token": "...", "token_type": "bearer"}` | Valid credentials, active account |
| 200 | `{"status": "banned", "message": "..."}` | Valid credentials, banned account |
| 400 | `{"detail": "الإيميل أو كلمة المرور غير صحيحة"}` | Invalid email or password |
| 429 | Rate limit exceeded | More than 5 requests/minute |

---

### 11.3 POST /auth/refresh

| Property | Value |
|----------|-------|
| Rate Limit | None |
| Content-Type | `application/json` |
| Auth Required | No (the refresh token itself is the credential) |

**Request Body**: `{"refresh_token": "<raw_token>"}`

**Responses**:

| Status | Body | Condition |
|--------|------|-----------|
| 200 | `{"access_token": "...", "refresh_token": "...", "token_type": "bearer"}` | Valid, non-revoked, non-expired refresh token |
| 401 | `{"detail": "رمز التحديث غير صالح أو منتهي الصلاحية"}` | Token not found, revoked, or expired |
| 401 | `{"detail": "الحساب غير نشط"}` | Associated user is banned |
| 422 | `{"detail": "refresh_token مطلوب"}` | Missing refresh_token in body |

---

### 11.4 POST /auth/logout

| Property | Value |
|----------|-------|
| Auth Required | Yes (Bearer token) |
| Content-Type | `application/json` |

**Request Body**: `{"refresh_token": "<raw_token>"}` (optional — if provided, revokes the token)

**Response**: `{"message": "تم تسجيل الخروج بنجاح"}` (always 200)

**Behavior**: Sets `RefreshToken.is_revoked = True` for the matching token+user combination. If the refresh token is missing or invalid, the endpoint still returns success (logout is idempotent).

---

### 11.5 POST /auth/forgot-password

| Property | Value |
|----------|-------|
| Rate Limit | 3/minute |
| Content-Type | `multipart/form-data` |

**Request Field**: `phone_number` (string)

**Responses**:

| Status | Body | Condition |
|--------|------|-----------|
| 200 | `{"status": "success", "message": "تم إرسال رمز التحقق"}` | OTP sent |
| 400 | Phone validation error | Invalid format |
| 404 | `{"detail": "رقم الهاتف غير مسجل"}` | Phone not in DB |
| 503 | `{"detail": "Failed to send OTP. Please try again."}` | SMS service failure |

---

### 11.6 POST /auth/verify-otp

| Property | Value |
|----------|-------|
| Rate Limit | 5/minute |

**Request Fields**: `phone_number`, `otp_code`

**Responses**:

| Status | Body | Condition |
|--------|------|-----------|
| 200 | `{"status": "success", "message": "تم التحقق بنجاح"}` | OTP valid and not expired |
| 400 | `{"detail": "رمز التحقق غير صحيح"}` | Wrong OTP |
| 400 | `{"detail": "انتهت صلاحية رمز التحقق"}` | OTP expired (>5 minutes) |

---

### 11.7 POST /auth/reset-password

| Property | Value |
|----------|-------|
| Rate Limit | 3/minute |

**Request Fields**: `phone_number`, `otp_code`, `new_password`

**Responses**:

| Status | Body | Condition |
|--------|------|-----------|
| 200 | `{"status": "success", "message": "تم تغيير كلمة المرور بنجاح"}` | Password updated, all OTPs for phone deleted |
| 400 | Password complexity error | New password doesn't meet rules |
| 400 | OTP invalid or expired | Same as verify-otp |
| 404 | `{"detail": "المستخدم غير موجود"}` | Phone not found |

---

## 12. WebSocket Authentication — Token-as-First-Message

### 12.1 Why Not URL Query Parameters?

Traditional WebSocket auth passes the token in the URL: `ws://host/ws?token=<JWT>`. This is **insecure** because:
- The URL (including query parameters) is logged in server access logs, proxy logs, and browser history.
- CDN/reverse proxy logs would contain the JWT in plaintext.
- The token could leak via the `Referer` header in subsequent HTTP requests.

### 12.2 Token-as-First-Message Protocol

Sanad implements a **post-handshake authentication** pattern:

```
CLIENT                                      SERVER
  │                                           │
  │ ─── WebSocket CONNECT ───────────────────►│  (URL: ws://host/ws/notifications/{userId})
  │                                           │  websocket.accept()
  │◄── ACCEPT (101 Switching Protocols) ──── │
  │                                           │
  │ ─── TEXT: "<raw JWT token>" ─────────────►│  (first message, within 10 seconds)
  │                                           │  jwt.decode(token, SECRET_KEY)
  │                                           │  verify sub == userId
  │                                           │  verify role ∈ {volunteer, individual, needy}
  │                                           │
  │◄── MESSAGES (normal operation) ────────── │
```

### 12.3 Server-Side Implementation

In [main.py → websocket_notifications()](file:///c:/Projects/Sanad_Project/backend/main.py#L63-L118):

1. **Accept** the WebSocket connection immediately.
2. **Wait for the first text message** with a **10-second timeout**: `asyncio.wait_for(websocket.receive_text(), timeout=10.0)`.
   - If timeout → close with code **4001** and reason `"Auth timeout"`.
   - If empty token → close with code **4001** and reason `"Token required"`.
3. **Decode JWT** — verify signature with `SECRET_KEY` using HS256.
4. **Validate identity** — `token_user_id` must match the `user_id` URL parameter. If mismatch → close with **1008** (WS_1008_POLICY_VIOLATION).
5. **Validate role** — must be `"volunteer"`, `"individual"`, or `"needy"`. If not → close with **1008**.
6. On success, register the connection with the `ConnectionManager`.

### 12.4 Client-Side Implementation

In [websocket_service.dart → _connectInternal()](file:///c:/Projects/Sanad_Project/mobile_app/lib/core/services/websocket_service.dart#L70-L139):

1. Read `access_token` from `FlutterSecureStorage`.
2. Build WS URL via `ApiConstants.getWebSocketUrl()` — replaces `http://` with `ws://` or `https://` with `wss://`.
3. `WebSocketChannel.connect(Uri.parse(wsUrl))`.
4. **Await `_channel!.ready`** — this is critical. On Android physical devices, `connect()` returns before the TCP/TLS+WS handshake completes. Without `await ready`, the token would be sent before the server's receiver is active, causing a `JWTError` and a 1008 close.
5. **Send the raw JWT** (no `Bearer` prefix) as the first text frame: `_channel!.sink.add(token)`.
6. Start listening to the stream + begin heartbeat (ping every 15 seconds).

### 12.5 Error Handling & Reconnection

The WebSocket service implements **exponential backoff reconnection**:

| Attempt | Delay | Max |
|---------|-------|-----|
| 1 | 1 second | — |
| 2 | 2 seconds | — |
| 3 | 4 seconds | — |
| 4 | 8 seconds | — |
| 5 | 16 seconds | Maximum attempts reached |

**Auth-related close codes disable reconnection**:
- Code **4001** (custom: auth timeout/missing token) → `_shouldReconnect = false`.
- Code **1008** (RFC 6455 policy violation: JWT invalid or user_id mismatch) → `_shouldReconnect = false`.
- Code **1011** (server error / ping timeout) → `_reconnectAttempts` reset to 0, reconnection allowed.

---

> **Document generated**: June 2026
> **Project**: Sanad (سند) — Authentication & Security Subsystem
> **Files analyzed**: 16 source files (8 Flutter, 8 Python)
> **Total lines of auth-related code**: ~2,700 lines
