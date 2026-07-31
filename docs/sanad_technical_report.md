# Sanad (سند) — Comprehensive Technical Report

---

## Table of Contents

1. [What is Sanad?](#1-what-is-sanad)
2. [System Architecture](#2-system-architecture)
3. [Folder Structure Explanation](#3-folder-structure-explanation)
4. [Technology Stack](#4-technology-stack)
5. [Application Flow — User Journeys](#5-application-flow--user-journeys)
6. [pubspec.yaml — Dependency Analysis](#6-pubspecyaml--dependency-analysis)
7. [docker-compose.yml — Deployment Setup](#7-docker-composeyml--deployment-setup)
8. [firebase_options.dart — Firebase Services](#8-firebase_optionsdart--firebase-services)

---

## 1. What is Sanad?

### 1.1 Purpose

**Sanad** (Arabic: سند, meaning "support" or "backing") is a mobile-first platform designed to bridge the gap between **people with disabilities** — particularly visually impaired individuals — and **volunteers** willing to offer real-time, on-demand assistance. The application serves as a humanitarian technology solution within the Egyptian context, connecting those who need help with those who can provide it, instantly and geographically.

### 1.2 Problem Statement

People with disabilities in Egypt face daily challenges that require immediate, on-the-ground assistance — navigating unfamiliar locations, reading printed documents, handling errands, or getting through situations that require sighted or physical help. The traditional model relies on family availability or pure chance encounters with willing strangers. There is no scalable, reliable, technology-driven system to:

- **Match** a person in need with a verified, nearby volunteer in real time.
- **Communicate** safely between the two parties with text, audio, and voice-guided interfaces.
- **Verify** volunteer identities to prevent abuse.
- **Track** and moderate the quality of interactions.
- **Provide accessibility-first** interfaces that a visually impaired person can operate independently.

### 1.3 Target Users

The system defines **three distinct user roles**, each with a dedicated experience:

| Role | Arabic Term | Description |
|------|-------------|-------------|
| **Individual (Needy)** | المحتاج | A person with a disability who creates help requests. They see a simplified, accessibility-first interface with voice guidance. |
| **Volunteer** | المتطوع | A verified volunteer who receives, accepts, and fulfills help requests. They see a dashboard with a map, active requests, and statistics. |
| **Admin** | المشرف | A platform administrator who verifies volunteers, moderates reports, bans abusive accounts, and monitors system-wide statistics. |

---

## 2. System Architecture

### 2.1 High-Level Overview

Sanad follows a **client-server architecture** with four major components:

```
┌─────────────────┐       HTTPS / WSS        ┌─────────────────────┐
│  Flutter Mobile  │◄────────────────────────►│  FastAPI Backend    │
│  (Android / iOS) │                          │  (Python 3.11)      │
└────────┬────────┘                          └──────┬──────────────┘
         │                                          │
         │  FCM Push                                │  SQLAlchemy ORM
         │                                          │
┌────────▼────────┐                          ┌──────▼──────────────┐
│  Firebase Cloud  │                          │  PostgreSQL 15      │
│  Messaging (FCM) │                          │  (Docker Container) │
└─────────────────┘                          └─────────────────────┘
```

### 2.2 Component Interactions

#### 2.2.1 Flutter Mobile App → FastAPI Backend
- **Protocol**: HTTPS for all REST API calls; WSS (WebSocket Secure) for real-time notifications and chat.
- **Authentication**: Every HTTP request includes a JWT `Bearer` token in the `Authorization` header. The mobile app stores tokens in `flutter_secure_storage` (Android Keystore / iOS Keychain). A custom `ApiClient` (extending Dart's `http.BaseClient`) **automatically intercepts 401 responses**, silently refreshes the access token using the stored refresh token, and retries the original request — all transparent to calling code.
- **WebSocket Authentication**: The client connects to `ws://<host>/ws/notifications/{userId}` and sends the JWT token as the **first text message** after connection (never in the URL query string, to avoid token leakage in server logs).

#### 2.2.2 FastAPI Backend → PostgreSQL
- **ORM**: SQLModel (built atop SQLAlchemy 2.0) provides both Pydantic validation and SQLAlchemy table mapping in a single class definition.
- **Connection Pooling**: The engine is configured with `pool_size=10`, `max_overflow=20`, `pool_timeout=30s`, `pool_recycle=1800s`, and `pool_pre_ping=True` to detect stale connections.
- **Migrations**: Alembic handles schema migrations, allowing incremental database evolution without data loss.

#### 2.2.3 Firebase Cloud Messaging (FCM)
- **Direction**: Backend → Firebase → Mobile Device.
- **Purpose**: When a volunteer offers help on a request, the backend sends an FCM push notification to the individual's device, ensuring they are alerted even if the app is backgrounded or killed.
- **Implementation**: The backend uses the `firebase-admin` Python SDK. FCM is a best-effort fallback — the primary real-time channel is the WebSocket; FCM catches the case when the user is offline.

#### 2.2.4 Real-Time WebSocket System
- A global `ConnectionManager` singleton in the backend manages all active WebSocket connections.
- **Per-user limit**: Maximum 3 concurrent connections per user (oldest is evicted).
- **Server-wide limit**: Maximum 1,000 total connections to prevent memory exhaustion.
- **Event types handled**: `new_help_request`, `request_accepted`, `volunteer_offered`, `typing`, `message_read`, `ping/pong` keepalive.

### 2.3 Security Architecture

| Layer | Mechanism |
|-------|-----------|
| Password Storage | SHA-256 pre-hash → bcrypt (bypasses bcrypt's 72-byte limit safely) |
| Access Tokens | JWT (HS256), 15-minute expiry, auto-refresh on 401 |
| Refresh Tokens | Cryptographically random (`secrets.token_urlsafe(48)`), SHA-256 hashed before DB storage |
| Banned User Check | HTTP middleware intercepts every authenticated request, queries the DB for `is_active=False` |
| Rate Limiting | SlowAPI (based on client IP) protects auth endpoints against brute force |
| Input Validation | Egyptian phone format validation, password complexity enforcement (8+ chars, upper+lower+digit+special) |
| CORS | Whitelist-based origin checking via environment variable |
| OTP Delivery | Twilio SMS for password reset (with console fallback in development) |

---

## 3. Folder Structure Explanation

### 3.1 Project Root (`Sanad_Project/`)

| Path | Purpose |
|------|---------|
| `mobile_app/` | The Flutter application — all client-side code |
| `backend/` | The FastAPI server — all server-side code |
| `docs/` | Project documentation (feature docs, security guide, setup guide, WebSocket protocol guide, changelog) |
| `scripts/` | Utility scripts for development and deployment automation |
| `docker-compose.yml` | Container orchestration definition for the backend and database |
| `.env` | Root-level environment variables shared by Docker services (Postgres credentials) |
| `AGENTS.md` | AI agent skill routing configuration |

### 3.2 Mobile App — `mobile_app/lib/`

The Flutter app uses **feature-first architecture** with a **layered internal structure** (UI → Logic → Data) inside each feature:

#### 3.2.1 `lib/main.dart`
Application entry point. Initializes (in order): Flutter bindings → dotenv environment config → Hive local storage → Firebase → FCM notifications → GetIt service locator → launches `SanadApp` widget.

#### 3.2.2 `lib/app.dart`
Root `MaterialApp.router` widget. Wraps the entire tree with `MultiBlocProvider` for three global cubits (`LocaleCubit`, `ThemeCubit`, `VoiceCubit`). Configures bilingual localization (Arabic + English), light/dark theming, and GoRouter navigation.

#### 3.2.3 `lib/core/`

| Subfolder | Contents |
|-----------|----------|
| `config/` | `app_config.dart` — loads dotenv variables; `api_constants.dart` — all API endpoint URLs as constants |
| `cubits/` | `locale_cubit.dart` — persists language choice; `theme_cubit.dart` — persists light/dark mode; `voice_cubit.dart` — toggles voice guidance on/off |
| `di/` | `locator.dart` — GetIt service locator setup; registers all singletons (services, repositories) and factories (cubits) |
| `navigation/` | `app_router.dart` — centralised GoRouter config with all 15+ routes, each wrapping its screen in a `BlocProvider` |
| `providers/` | Provider-based state management bridges (used alongside Bloc for locale state) |
| `services/` | `api_service.dart` — JWT-injecting HTTP client with auto-refresh; `websocket_service.dart` — WebSocket lifecycle manager; `notification_service.dart` — FCM + local notification channels; `location_service.dart` — GPS permission + coordinate fetching; `tts_service.dart` — text-to-speech via just_audio; `sanad_assistant_service.dart` — voice-guided assistant logic; `dialogue_controller.dart` — conversational flow state machine; `local_storage_service.dart` — Hive initialization; `request_service.dart` — help request API client; `map_command_listener.dart` — voice commands for map navigation |
| `theme/` | `app_theme.dart` — light and dark `ThemeData` definitions with Cairo font family |
| `utils/` | `voice_flow_mixin.dart` — reusable mixin for voice-interactive screens; `accessibility_mixin.dart` — semantics helpers; `image_utils.dart` — image compression; `file_utils.dart` / `temp_dir.dart` — platform-conditional file I/O (native vs. web stubs) |

#### 3.2.4 `lib/features/` — Feature Modules

Each feature follows a consistent three-layer structure:

```
feature_name/
├── data/
│   └── repositories/      # API communication, data mapping
├── logic/
│   └── cubit/             # State management (Cubit + States)
└── ui/
    ├── screens/           # Full-page screen widgets
    └── widgets/           # Feature-specific reusable widgets
```

| Feature | Screens | Purpose |
|---------|---------|---------|
| **auth** | `login_screen`, `register_screen`, `home_screen`, `forgot_password_phone_screen`, `forgot_password_otp_screen`, `forgot_password_reset_screen` | User authentication: login, multi-step registration (with ID card + selfie upload), 3-step forgot password flow (phone → OTP → reset) |
| **individual** | `individual_dashboard` | Dashboard for individuals with disabilities: create help requests, view active/pending requests, receive volunteer offers, confirm volunteers, track request lifecycle |
| **volunteer** | `volunteer_dashboard`, `volunteer_map_screen` | Dashboard for volunteers: view available help requests, accept requests, see requester location on Google Maps, navigate to the individual, manage active assignments |
| **chat** | `chat_screen` | Real-time messaging between an individual and their assigned volunteer for a specific help request. Supports text + audio messages |
| **profile** | `profile_settings_screen`, `public_profile_screen` | Edit own profile (name, avatar, phone) and view any user's public profile (rating, stats) |
| **admin** | `admin_dashboard_screen`, `admin_user_details_screen`, `admin_reports_screen` | Admin panel: user management, verification approval, ban/unban users, view/resolve abuse reports, system statistics |
| **accessibility** | `visually_impaired_screen` | Full voice-guided, accessibility-first screen for visually impaired users. Uses TTS, voice commands, and haptic feedback for entirely hands-free operation |
| **common** | `banned_screen` | Shared screen displayed when a banned user attempts to access the app |

#### 3.2.5 `lib/shared/`

| Subfolder | Contents |
|-----------|----------|
| `models/` | `user_model.dart` — cross-feature user data class; `help_request_model.dart` — request data class with status enum |
| `widgets/` | `accessible_button.dart`, `accessible_text_field.dart` — accessibility-enhanced form widgets; `user_avatar.dart` — circular avatar with network image fallback; `voice_toggle_button.dart` — floating voice mode toggle; `volunteer_stats_card.dart` — statistics display card; `wave_loader.dart` — animated loading indicator |
| `dialogs/` | Reusable dialog components shared across features |

#### 3.2.6 `lib/l10n/`
Contains `app_ar.arb` (Arabic — primary) and `app_en.arb` (English) localization files with 100+ translated string entries. The `generated/` subfolder holds auto-generated `AppLocalizations` Dart classes produced by Flutter's `gen-l10n` tool.

### 3.3 Backend — `backend/`

| Path | Purpose |
|------|---------|
| `main.py` | FastAPI application factory: lifespan events (DB init, uploads dir, auto-expiry job), CORS, middleware, static file mounting, WebSocket endpoint |
| `app/database.py` | SQLModel engine creation with connection pooling; session generator; `init_db()` for table creation |
| `app/security.py` | Password hashing (SHA-256 + bcrypt), JWT creation/verification, OAuth2 scheme, refresh token generation |
| `app/middleware.py` | Ban-check HTTP middleware — intercepts all authenticated requests and returns 403 for banned users |
| `app/limiter.py` | SlowAPI rate limiter singleton (keyed by client IP) |
| `app/validators.py` | Egyptian phone number validation; password complexity enforcement |
| `app/models/` | SQLModel table definitions: `User`, `HelpRequest`, `ChatMessage`, `Rating`, `Report`, `PasswordReset`, `RefreshToken` |
| `app/routes/` | FastAPI router modules: `auth`, `users`, `help_requests`, `chat`, `volunteer`, `ratings`, `reports`, `admin` |
| `app/services/` | Business logic services: `notification.py` (WebSocket `ConnectionManager` + notification dispatchers), `fcm_service.py` (Firebase push), `sms_service.py` (Twilio OTP), `scheduler.py` (auto-cancel expired requests) |
| `app/utils/` | Backend utility functions |
| `alembic/` | Database migration scripts and configuration |
| `tests/` | Pytest test suite with `httpx` for API integration testing |
| `Dockerfile` | Python 3.11-slim container image definition |
| `uploads/` | Runtime directory for user-uploaded files (ID cards, selfies, audio messages) |

---

## 4. Technology Stack

### 4.1 Frontend (Mobile App)

| Technology | Version | Justification |
|------------|---------|---------------|
| **Flutter** | SDK ^3.11.0 | Cross-platform framework that compiles to native ARM code. Single codebase for Android + iOS + Web. Hot reload accelerates development. Rich widget library for custom accessibility interfaces. |
| **Dart 3** | ^3.11.0 | Sound null safety prevents null-reference crashes. Pattern matching and sealed classes enable exhaustive state handling. Records reduce boilerplate data classes. |
| **flutter_bloc** | ^9.1.0 | Predictable state management via Cubit pattern. Enforces unidirectional data flow. Excellent testability — each Cubit is a plain Dart class with no framework coupling. |
| **go_router** | ^15.1.2 | Declarative routing with URL-based navigation. Deep linking support. Type-safe route parameters. Replaces imperative `Navigator.push` calls. |
| **get_it** | ^8.0.3 | Lightweight service locator for dependency injection. Registers singletons (services, repositories) and factories (cubits). No code generation required. |
| **Provider** | ^6.1.2 | Used alongside Bloc specifically for locale state propagation through the widget tree. |
| **firebase_core + firebase_messaging** | ^3.6.0 / ^15.1.3 | Firebase Core initializes the Firebase SDK. Firebase Messaging handles FCM token registration and background push notification delivery. |
| **google_maps_flutter** | ^2.9.0 | Embeds native Google Maps in the volunteer map screen for displaying help request locations and volunteer navigation. |
| **geolocator** | ^14.0.2 | Cross-platform GPS coordinate retrieval. Used to attach latitude/longitude to help requests and calculate volunteer proximity. |
| **web_socket_channel** | ^3.0.1 | Dart WebSocket abstraction for real-time bidirectional communication with the backend notification system. |
| **flutter_secure_storage** | ^9.2.2 | Stores JWT access and refresh tokens in platform-native secure enclaves (Android Keystore, iOS Keychain). |
| **hive + hive_flutter** | ^2.2.3 / ^1.1.0 | Ultra-fast local key-value database for caching volunteer dashboard data and offline persistence. No native dependencies. |
| **shared_preferences** | ^2.5.2 | Simple key-value persistence for user preferences (selected locale, theme mode). |
| **just_audio** | ^0.9.40 | Audio playback engine for TTS (text-to-speech) in the accessibility features. |
| **record** | ^6.2.0 | Microphone audio recording for voice messages in the chat system. |
| **lottie** | ^3.3.2 | Renders After Effects animations (JSON-based) for the animated hands illustration on the home screen. |
| **google_fonts** | ^8.0.2 | Runtime Google Fonts loading with fallback to bundled Cairo font for Arabic typography. |
| **image_picker** | ^1.2.1 | Camera and gallery access for ID card photos and selfie capture during registration. |
| **flutter_image_compress** | ^2.4.0 | Client-side image compression before upload to reduce bandwidth and storage costs. |
| **intl** | ^0.20.2 | Internationalization utilities — date formatting, number formatting, plural rules for Arabic/English. |
| **equatable** | ^2.0.7 | Value equality for Cubit state classes. Ensures `BlocBuilder` only rebuilds when state values actually change, not on every new object instance. |
| **url_launcher** | ^6.2.5 | Opens phone dialer for emergency calls from within the app. |
| **permission_handler** | ^11.3.1 | Runtime permission requests for camera, microphone, location, and notifications — with denial/permanent-denial handling. |
| **flutter_local_notifications** | ^18.0.1 | Displays local notification banners when the app is in the foreground and an FCM message arrives. |
| **http** | ^1.6.0 | The Dart HTTP client library. `ApiClient` extends `BaseClient` to inject JWT tokens automatically. |
| **path_provider** | ^2.1.4 | Access to platform-specific temporary and documents directories for audio recording file storage. |
| **flutter_dotenv** | ^5.1.0 | Loads environment variables from `assets/app_config.env` at runtime (API base URL, feature flags). |

### 4.2 Backend

| Technology | Version | Justification |
|------------|---------|---------------|
| **FastAPI** | 0.109.0 | High-performance async Python web framework. Automatic OpenAPI documentation. Pydantic-based request validation. Native WebSocket support. |
| **Uvicorn** | 0.27.0 | ASGI server for FastAPI. Supports `--reload` for development hot-reloading. Production-grade with `[standard]` extras (HTTP/2, WebSocket). |
| **SQLModel** | 0.0.14 | Combines SQLAlchemy ORM and Pydantic models in one class. Reduces duplication between API schemas and database models. |
| **SQLAlchemy** | 2.0.25 | Mature ORM with connection pooling, relationship mapping, and migration support. SQLModel builds on top of it. |
| **Alembic** | latest | Database migration tool for SQLAlchemy. Generates and applies incremental schema changes without data loss. |
| **psycopg2-binary** | latest | PostgreSQL database adapter for Python. Binary variant avoids compiling C extensions. |
| **PostgreSQL** | 15-alpine | Production-grade relational database. ACID-compliant, supports JSON columns, full-text search, and robust indexing. Alpine variant minimizes container size. |
| **bcrypt** | 4.0.1 | Industry-standard password hashing algorithm with configurable work factor. Used directly (not via passlib) to avoid the 72-byte limit bug. |
| **python-jose** | 3.3.0 | JWT encoding/decoding with HS256 algorithm. Used for access tokens and WebSocket authentication. |
| **SlowAPI** | 0.1.9 | Rate limiting middleware based on client IP. Protects authentication endpoints against brute-force attacks. |
| **Twilio** | 8.13.0 | SMS delivery for OTP codes during password reset. Console fallback when `SMS_ENABLED=false`. |
| **firebase-admin** | 6.4.0 | Server-side Firebase SDK for sending FCM push notifications. Initializes with a service account credential file. |
| **python-multipart** | 0.0.6 | Handles `multipart/form-data` file uploads (ID cards, selfies, audio files). |
| **websockets** | 12.0 | WebSocket protocol implementation used by Uvicorn for the real-time notification system. |
| **python-dotenv** | 1.0.0 | Loads `.env` files into `os.environ` for configuration management. |
| **pytest + httpx** | latest / 0.27.2 | Testing framework with async HTTP test client for API integration tests. |

---

## 5. Application Flow — User Journeys

### 5.1 Individual (Person with Disability) Journey

```
1. LAUNCH APP
   └── Home screen with language selection (Arabic/English) + Lottie animation

2. REGISTER
   ├── Enter: name, email, phone (Egyptian format), age, gender, disability type
   ├── Upload: ID card photo + selfie (for identity verification)
   ├── Set password (8+ chars, upper+lower+digit+special)
   └── Account created with role="needy", is_verified=false

3. LOGIN
   ├── Enter phone/email + password
   ├── Backend returns JWT access token (15 min) + refresh token
   ├── Tokens stored in flutter_secure_storage
   └── WebSocket connection established for real-time notifications

4. INDIVIDUAL DASHBOARD
   ├── View active help requests
   ├── Create new request:
   │   ├── Select request type (e.g., navigation, reading, errands)
   │   ├── Enter description
   │   ├── GPS location auto-attached (via geolocator)
   │   └── Request saved as status="pending"
   ├── Backend broadcasts "new_help_request" to all connected volunteers via WebSocket
   └── FCM push also sent to all registered volunteer devices

5. RECEIVE VOLUNTEER OFFER
   ├── Real-time WebSocket notification: "volunteer_offered"
   ├── FCM push if app is backgrounded
   ├── View volunteer's public profile (name, rating)
   └── Accept or decline the volunteer

6. CONFIRMED STATE
   ├── Request status changes to "confirmed"
   ├── Chat screen unlocked — can message the volunteer (text + audio)
   └── Typing indicators + read receipts via WebSocket events

7. COMPLETION
   ├── Mark request as "completed"
   ├── Rate volunteer (1–5 stars + optional comment)
   └── Return to dashboard
```

### 5.2 Volunteer Journey

```
1. REGISTER (same flow but role="volunteer")
   └── Must wait for admin verification (is_verified=true) before accepting requests

2. LOGIN → VOLUNTEER DASHBOARD
   ├── WebSocket connection established
   ├── View list of pending help requests in real time
   ├── See request type, description, distance, and timestamp
   └── Dashboard cached locally via Hive for offline access

3. ACCEPT A REQUEST
   ├── Tap "Accept" on a pending request
   ├── Backend sends "volunteer_offered" notification to the individual
   ├── Request status → "accepted"
   └── Wait for individual to confirm

4. VOLUNTEER MAP SCREEN
   ├── Google Maps embedded with individual's GPS coordinates
   ├── Real-time location tracking
   ├── Voice commands for map navigation (via MapCommandListener)
   └── Navigate to the individual

5. CHAT WITH INDIVIDUAL
   ├── Text messages sent via REST API, delivered in real-time via WebSocket
   ├── Audio messages: recorded locally, uploaded as multipart files, URL stored in DB
   └── Read receipts and typing indicators

6. COMPLETE REQUEST
   └── Individual marks as completed → volunteer receives rating
```

### 5.3 Admin Journey

```
1. LOGIN (role="admin")
   └── Admin accounts created via backend CLI script (create_admin.py)

2. ADMIN DASHBOARD
   ├── System statistics: total users, active requests, completed requests
   ├── User list: all registered users with role, verification status, active status
   ├── Search and filter users
   └── Pending verification queue

3. USER DETAILS
   ├── View user's complete profile (ID card, selfie, personal info)
   ├── View user's request history and chat logs
   ├── Actions:
   │   ├── VERIFY — sets is_verified=true, allowing volunteer to accept requests
   │   ├── BAN — sets is_active=false, middleware blocks all future API calls, app shows banned_screen
   │   └── UNBAN — restores is_active=true
   └── View user's ratings and received reports

4. REPORTS SCREEN
   ├── View all abuse reports (reporter, reported user, reason, timestamp)
   ├── Actions:
   │   ├── RESOLVE — mark as handled, optionally ban the reported user
   │   └── DISMISS — mark as unfounded
   └── Add admin notes to each report
```

---

## 6. pubspec.yaml — Dependency Analysis

### 6.1 Core Flutter SDK Dependencies

| Package | Purpose |
|---------|---------|
| `flutter` (sdk) | The Flutter framework itself |
| `flutter_localizations` (sdk) | Material/Cupertino localization delegates for Arabic (RTL) and English support |
| `cupertino_icons` ^1.0.8 | iOS-style icon set for CupertinoWidget compatibility |

### 6.2 State Management & Architecture

| Package | Purpose |
|---------|---------|
| `flutter_bloc` ^9.1.0 | Cubit/Bloc pattern — provides `BlocProvider`, `BlocBuilder`, `BlocListener` widgets |
| `equatable` ^2.0.7 | Value-based equality for state classes — prevents unnecessary widget rebuilds |
| `provider` ^6.1.2 | Lightweight DI + state propagation; used specifically for locale state |
| `get_it` ^8.0.3 | Service locator — registers all services, repositories, and cubits as singletons or factories |
| `go_router` ^15.1.2 | Declarative URL-based routing with deep link support |

### 6.3 Networking & Real-Time

| Package | Purpose |
|---------|---------|
| `http` ^1.6.0 | HTTP client library — base for the JWT-injecting `ApiClient` |
| `http_parser` ^4.1.2 | Parses HTTP content-type headers for multipart file uploads |
| `web_socket_channel` ^3.0.1 | WebSocket abstraction for the real-time notification and chat system |

### 6.4 Firebase

| Package | Purpose |
|---------|---------|
| `firebase_core` ^3.6.0 | Initializes the Firebase SDK with platform-specific configuration |
| `firebase_messaging` ^15.1.3 | FCM token registration, foreground/background message handling |

### 6.5 Storage & Persistence

| Package | Purpose |
|---------|---------|
| `flutter_secure_storage` ^9.2.2 | Encrypted token storage (Android Keystore / iOS Keychain) |
| `shared_preferences` ^2.5.2 | Key-value store for locale and theme preferences |
| `hive` ^2.2.3 | High-performance NoSQL local database for dashboard caching |
| `hive_flutter` ^1.1.0 | Flutter adapters for Hive (initializes with app documents directory) |
| `path_provider` ^2.1.4 | Platform-aware directory access for temp files and recordings |
| `path` ^1.9.1 | Cross-platform file path manipulation utilities |

### 6.6 Maps & Location

| Package | Purpose |
|---------|---------|
| `google_maps_flutter` ^2.9.0 | Native Google Maps widget for the volunteer map screen |
| `geolocator` ^14.0.2 | GPS coordinate retrieval with permission handling |

### 6.7 Media & UI

| Package | Purpose |
|---------|---------|
| `image_picker` ^1.2.1 | Camera/gallery access for ID card and selfie capture |
| `flutter_image_compress` ^2.4.0 | Client-side JPEG/PNG compression before upload |
| `lottie` ^3.3.2 | Lottie animation rendering for the home screen illustration |
| `google_fonts` ^8.0.2 | Dynamic Google Fonts loading (with bundled Cairo fallback) |
| `record` ^6.2.0 | Microphone recording for audio chat messages |
| `just_audio` ^0.9.40 | Audio playback for TTS and received audio messages |

### 6.8 Platform Integration

| Package | Purpose |
|---------|---------|
| `url_launcher` ^6.2.5 | Opens phone dialer, browser, or email client from within the app |
| `permission_handler` ^11.3.1 | Runtime permission requests (camera, mic, location, notifications) |
| `flutter_local_notifications` ^18.0.1 | Foreground notification display when FCM messages arrive while app is open |
| `flutter_dotenv` ^5.1.0 | Loads runtime configuration from `assets/app_config.env` |
| `intl` ^0.20.2 | Number/date/plural formatting for Arabic and English locales |

### 6.9 Dev Dependencies

| Package | Purpose |
|---------|---------|
| `flutter_test` (sdk) | Widget and unit testing framework |
| `integration_test` (sdk) | On-device integration testing framework |
| `flutter_lints` ^6.0.0 | Recommended Dart lint rules for code quality |
| `mocktail` ^1.0.4 | Mocking library for unit/widget tests — used to stub `WebSocketService` |

### 6.10 Assets

| Asset | Purpose |
|-------|---------|
| `assets/app_config.env` | Runtime environment variables (API base URL, feature flags) |
| `assets/animations/hands_animation.json` | Lottie JSON animation for the landing/home screen |
| `assets/fonts/Cairo-Regular.ttf` / `Cairo-Bold.ttf` | Bundled Arabic-optimized font family (fallback when Google Fonts CDN is unavailable) |

---

## 7. docker-compose.yml — Deployment Setup

### 7.1 Services

The `docker-compose.yml` defines a **two-service stack**:

#### 7.1.1 `db` — PostgreSQL Database

```yaml
services:
  db:
    image: postgres:15-alpine
    restart: unless-stopped
    env_file: .env
    ports: "5433:5432"
    volumes: postgres_data:/var/lib/postgresql/data
    healthcheck:
      test: pg_isready -U ${POSTGRES_USER} -d ${POSTGRES_DB}
      interval: 10s / timeout: 5s / retries: 5 / start_period: 30s
    networks: sanad_network
```

- **Image**: `postgres:15-alpine` — PostgreSQL 15 on Alpine Linux for minimal image size (~80MB vs ~350MB for full Debian).
- **Port mapping**: `5433:5432` — maps container port 5432 to host port 5433 to avoid conflicts with any locally-installed PostgreSQL.
- **Persistent volume**: `postgres_data` — named Docker volume ensures database data survives container restarts and recreations.
- **Health check**: Uses `pg_isready` to verify the database is accepting connections. The backend service depends on this check passing before starting.
- **Environment**: `POSTGRES_USER`, `POSTGRES_DB`, and `POSTGRES_PASSWORD` are loaded from the root `.env` file.

#### 7.1.2 `backend` — FastAPI Application

```yaml
  backend:
    build: ./backend
    restart: unless-stopped
    env_file: [.env, ./backend/.env]
    ports: "8000:8000"
    volumes:
      - ./backend:/app        # Source code mount for hot-reload
      - uploads_data:/app/uploads  # Persistent file uploads
    depends_on:
      db: { condition: service_healthy }
    networks: sanad_network
```

- **Build context**: `./backend` — uses the `Dockerfile` in the backend directory (Python 3.11-slim, installs `requirements.txt`, runs Uvicorn with `--reload`).
- **Dual env files**: Loads both the root `.env` (shared database credentials) and `./backend/.env` (backend-specific secrets: `SECRET_KEY`, `SMS_ENABLED`, `FCM_ENABLED`, Twilio credentials).
- **Source code volume mount**: `./backend:/app` — maps the host source code into the container so Uvicorn's `--reload` flag detects file changes without rebuilding the image.
- **Uploads volume**: `uploads_data` — a separate named volume persists user-uploaded files (ID cards, selfies, audio messages) independently of the source code mount.
- **Dependency ordering**: `depends_on` with `condition: service_healthy` ensures the backend only starts after PostgreSQL passes its health check, preventing connection errors on startup.

### 7.2 Networking

```yaml
networks:
  sanad_network:
    driver: bridge
```

Both services share a private `bridge` network called `sanad_network`. Within this network, the backend references the database as `db:5432` (Docker's built-in DNS resolution), while the host accesses the backend via `localhost:8000` and the database via `localhost:5433`.

### 7.3 Volumes

```yaml
volumes:
  postgres_data:    # Database files
  uploads_data:     # User-uploaded media
```

Two named volumes provide data persistence across `docker-compose down` / `up` cycles. Data is only lost if volumes are explicitly removed with `docker-compose down -v`.

---

## 8. firebase_options.dart — Firebase Services

### 8.1 File Purpose

[firebase_options.dart](file:///c:/Projects/Sanad_Project/mobile_app/lib/firebase_options.dart) is the auto-generated (via `flutterfire configure`) platform-aware Firebase configuration file. It provides a static `currentPlatform` getter that returns the correct `FirebaseOptions` for the running platform (Android, iOS, or Web).

### 8.2 Firebase Project

- **Project ID**: `sanad-app-427a0`
- **Storage Bucket**: `sanad-app-427a0.firebasestorage.app`
- **Messaging Sender ID**: `461726410014`

### 8.3 Platform Configurations

| Platform | Status | Details |
|----------|--------|---------|
| **Android** | ✅ Fully configured | Real API key, app ID, messaging sender ID, project ID, and storage bucket |
| **iOS** | 🔲 Placeholder | Contains placeholder values — iOS configuration pending `flutterfire configure` execution on a macOS machine |
| **Web** | 🔲 Placeholder | Contains placeholder values — Web configuration pending setup |

### 8.4 Firebase Services Used

Based on the `pubspec.yaml` dependencies and backend code, the project uses **two Firebase services**:

#### 8.4.1 Firebase Cloud Messaging (FCM)
- **Client side** (`firebase_messaging` ^15.1.3): Requests notification permission from the user, registers the device's FCM token, handles incoming push notifications in foreground/background/terminated states.
- **Server side** (`firebase-admin` 6.4.0 in Python): The backend sends targeted push notifications to specific user devices using their stored FCM token when events occur (e.g., a volunteer offers help).
- **Token lifecycle**: The Flutter app retrieves the FCM token on initialization and sends it to the backend via `PUT /users/{id}` to associate it with the user record. The backend stores it in the `User.fcm_token` column.

#### 8.4.2 Firebase Core
- **Purpose**: Required initialization layer for any Firebase service. `Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)` is called in `main()` before any other Firebase API is used.

### 8.5 Services NOT Used

The project does **not** use Firebase Authentication (custom JWT system via the FastAPI backend), Firebase Firestore (PostgreSQL is the primary database), Firebase Storage (file uploads go to the backend's `/uploads` directory), or Firebase Analytics.

---

> **Document generated**: June 2026  
> **Project**: Sanad (سند) — Assistive Volunteer Platform  
> **Architecture**: Flutter 3.11 + FastAPI 0.109 + PostgreSQL 15 + Firebase Cloud Messaging  
> **Total Lines of Code**: ~600+ Dart files, ~400+ Python lines in the backend core
