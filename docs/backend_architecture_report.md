# Chapter: Backend Architecture — Sanad (سند)

---

## Table of Contents
1. [FastAPI Application Factory (`main.py`)](#1-fastapi-application-factory-mainpy)
2. [Database Layer (`database.py`)](#2-database-layer-databasepy)
3. [SQLModel / SQLAlchemy Models](#3-sqlmodel--sqlalchemy-models)
4. [Security Module (`security.py`)](#4-security-module-securitypy)
5. [Middleware Stack](#5-middleware-stack)
6. [Services Architecture](#6-services-architecture)
7. [WebSocket ConnectionManager (`notification.py`)](#7-websocket-connectionmanager-notificationpy)
8. [FCM Service (`fcm_service.py`)](#8-fcm-service-fcm_servicepy)
9. [SMS Service (`sms_service.py`)](#9-sms-service-sms_servicepy)
10. [Background Scheduler (`scheduler.py`)](#10-background-scheduler-schedulerpy)
11. [Alembic Migrations](#11-alembic-migrations)
12. [Containerization (`Dockerfile`)](#12-containerization-dockerfile)
13. [File Upload System (`file_validation.py`)](#13-file-upload-system-file_validationpy)
14. [API Versioning & Router Structure](#14-api-versioning--router-structure)
15. [Error Handling Patterns](#15-error-handling-patterns)

---

## 1. FastAPI Application Factory (`main.py`)

The `main.py` file serves as the singular entry point and composition root for the Sanad backend. It wires together the ASGI server (Uvicorn), the application routers, middleware, static files, and background lifecycle events.

### The Lifespan Context Manager
Sanad uses the modern FastAPI `lifespan` context manager instead of deprecated startup/shutdown events. The `lifespan` function executes before the server begins accepting requests:
1. **Directory Generation**: It enforces `os.makedirs("uploads/audio", exist_ok=True)`, ensuring the file upload module does not crash on a pristine deployment.
2. **Database Initialization**: It invokes `init_db()` to construct the database schema if it doesn't already exist.
3. **Background Tasks**: It spins up an independent event loop via `asyncio.create_task(cancel_expired_requests_job())`. This detaches the scheduler logic from the main request threads.

### Static File Mounting
The app mounts a static directory using `app.mount("/uploads", StaticFiles(directory="uploads"), name="uploads")`. This serves uploaded avatars, ID cards, and audio messages directly via HTTP GET requests without needing dedicated route handlers.

---

## 2. Database Layer (`database.py`)

Sanad relies on `SQLModel`, a library that beautifully unifies SQLAlchemy ORM and Pydantic data validation.

### Engine Configuration
The engine is created via `create_engine(DATABASE_URL)` with a robust set of PostgreSQL-optimized arguments fetched from the environment:
- `pool_size=10`: The baseline number of persistent connections held open.
- `max_overflow=20`: Allows up to 20 additional concurrent connections under heavy load.
- `pool_timeout=30`: Wait time before throwing an exception if no connection is available.
- `pool_recycle=1800`: Preemptively recycles connections older than 30 minutes to prevent unexpected database disconnects (crucial for PostgreSQL configurations that terminate idle sessions).
- `pool_pre_ping=True`: A "pessimistic" disconnect handling strategy that executes `SELECT 1` before checking out a connection from the pool, eliminating "MySQL server has gone away" style errors.

### Session Management
The database interface follows the dependency injection pattern via a generator:
```python
def get_session():
    with Session(engine) as session:
        yield session
```
This ensures that the session is properly closed (and returned to the connection pool) regardless of whether an HTTP request succeeds or fails.

---

## 3. SQLModel / SQLAlchemy Models

The backend utilizes seven distinct SQLModel tables, heavily featuring SQLAlchemy constraints, foreign keys, and indexes.

- **User**: The central identity model. Employs `Field(index=True, unique=True)` on the email. It handles role-based authorization (`admin`, `volunteer`, `needy`). It introduces a `UserPublic` shadow class representing the schema safely returned to clients (intentionally excluding `password_hash`).
- **HelpRequest**: Defines geospatial coordinates (`latitude`, `longitude`). Features multiple foreign keys mapping to `User` (`individual_id` and `volunteer_id`). Crucially, the status field maps to a string `Enum` (`HelpRequestStatus`).
- **ChatMessage**: Enables the real-time chat infrastructure. Distinguishes text messages from audio messages (`audio_url`). It implements a critical SQLAlchemy `__table_args__` composite index: `Index("ix_chat_message_request_id_timestamp", "request_id", "timestamp")`. This composite index drastically accelerates the retrieval of ordered chat histories per request.
- **Rating**: Governed by a hard database-level constraint `CheckConstraint("rating >= 1 AND rating <= 5", name="ck_rating_value_range")` to ensure data integrity independent of application logic. The `request_id` is marked `unique=True`, enforcing the rule that a help request can only be rated once.
- **Report**: Tracks abuse reports. Links `reporter_id` and `reported_user_id` to the User table. Tracks status transitions (pending, resolved, dismissed) and captures `admin_notes`.
- **RefreshToken**: Stores secure token hashes (`token_hash`) for the JWT rotation pipeline, including a revocation flag (`is_revoked`) and a strict expiry `DateTime`.
- **PasswordReset**: Maps `phone_number` (indexed) to a short-lived `otp_code`.

---

## 4. Security Module (`security.py`)

The security architecture of Sanad makes several specific and advanced design decisions to handle real-world deployment challenges.

### Password Hashing Pipeline
A known vulnerability/limitation in the standard `passlib`/`bcrypt` implementation is that `bcrypt` silently truncates passwords longer than 72 bytes. To allow arbitrarily long passwords while maintaining cryptographic security, Sanad implements a two-stage hashing pipeline:
1. `_prepare(password)`: Hashes the raw UTF-8 password string using `hashlib.sha256().hexdigest()`. This normalizes *any* input string down to a safe, uniform 64-character hexadecimal representation.
2. `hash_password(password)`: Passes the SHA-256 string into `bcrypt.hashpw()` to apply slow, computationally expensive salting and stretching.

### JWT Infrastructure
Functions like `create_access_token` and `get_current_user` handle the generation and verification of standard JSON Web Tokens. The JWT contains the user ID as the subject (`sub`) and embedding the user `role`.
An additional function, `verify_admin_jwt`, specifically intercepts tokens and raises a `403 Forbidden` if the `role` is not explicitly `"admin"`, functioning as a hard barrier for administrative routes.

---

## 5. Middleware Stack

Middleware functions execute on every single incoming HTTP request, before they hit the routers.

### 1. `SlowAPIMiddleware`
Sanad uses `slowapi` for endpoint rate-limiting. The middleware evaluates the IP address (`get_remote_address`) and throttles anomalous request volumes, throwing a custom exception handled by `_rate_limit_exceeded_handler`.

### 2. `CORSMiddleware`
Cross-Origin Resource Sharing is configured to parse the `ALLOWED_ORIGINS` environment variable, enabling strict domain restriction for web clients while allowing `allow_credentials=True`.

### 3. `ban_check_middleware`
A custom `BaseHTTPMiddleware` implementation designed for immediate access revocation.
- It parses the incoming `request.url.path`. If the path exists in the `SAFE_PATHS` tuple (e.g., `/auth`, `/login`, `/docs`), the middleware skips processing.
- For protected paths, it extracts the `Authorization: Bearer` token and decodes the JWT to isolate the `user_id`.
- It executes a synchronous SQLAlchemy session query against the `User` table to check the `is_active` flag.
- If `is_active` is False, the middleware intercepts the request entirely, instantly returning a `403 JSONResponse` containing the hardcoded string `_BAN_MESSAGE = "لقد تم حظر حسابك لسوء سلوكك"`. 

---

## 6. Services Architecture

Sanad isolates complex, third-party integrations into a dedicated `/services` layer. This decoupling prevents route handlers in `routes/*.py` from bloating with hardware constraints or API wrappers. The primary services include Notification (WebSockets), FCM (Push), SMS (Twilio), and the async Background Scheduler.

---

## 7. WebSocket ConnectionManager (`notification.py`)

The `ConnectionManager` is the backbone of the real-time chat and alert infrastructure. It exists as a global singleton `manager`.

### Memory Guardrails
Unbounded WebSocket connections are a massive memory leak vector. The manager enforces two strict limits:
- `MAX_TOTAL_CONNECTIONS = 1000`: If the server exceeds this, new connections are immediately rejected with `code=1013` (Try Again Later).
- `MAX_CONNECTIONS_PER_USER = 3`: If a user connects a 4th device, the manager identifies the oldest connection (`min(existing, key=id)`) and terminates it with `code=1008` (Policy Violation), effectively functioning as a FIFO queue.

### Authentication Handshake
Crucially, JWT tokens are *not* passed as query parameters (which would expose them in reverse proxy access logs like Nginx). Instead:
1. The WebSocket connection is accepted without data.
2. The server blocks using `asyncio.wait_for(websocket.receive_text(), timeout=10.0)`.
3. The client has 10 seconds to transmit a raw text frame containing the JWT.
4. If validation fails or times out, the socket drops.

### Broadcasting Capabilities
The manager supports targeted delivery (`send_personal_message`) iterating over all active sockets for a specific user ID, as well as global fan-out (`broadcast_to_all_volunteers`) for new help requests.

---

## 8. FCM Service (`fcm_service.py`)

The Firebase Cloud Messaging service operates asynchronously to push background notifications to devices that are locked or where the app is fully terminated.

### Configuration & Fallback
The module reads the `FCM_ENABLED` environment variable and `FIREBASE_CREDENTIALS_PATH`. 
If disabled (e.g., in a local development environment), the `send_push_notification` function elegantly bypasses the Firebase SDK and falls back to standard Python `logger.warning()`, printing the notification payload to the terminal without throwing errors.

If enabled, it constructs a `firebase_admin.messaging.Message` comprising both visual UI elements (`Notification(title, body)`) and invisible routing metadata (`data`).

---

## 9. SMS Service (`sms_service.py`)

The SMS module encapsulates integration with the Twilio REST API for secure OTP (One-Time Password) delivery during the Forgot Password flow.

Similar to the FCM service, it implements an `SMS_ENABLED` toggle. During local development, developers do not incur Twilio charges; the OTP code is simply dumped to the console log. When activated, it instantiates a `Client(TWILIO_ACCOUNT_SID, TWILIO_AUTH_TOKEN)` and dispatches the localized Arabic payload via `client.messages.create()`.

---

## 10. Background Scheduler (`scheduler.py`)

Sanad requires background cron-like functionality to clean up stale database entries, specifically handling "abandoned" help requests.

### `cancel_expired_requests_job()`
Because FastAPI is fundamentally asynchronous, this function runs perpetually within a `while True:` loop, utilizing `await asyncio.sleep(3600)` to execute precisely once per hour without blocking the Uvicorn workers.

### Type-Safe SQL Casting
The database stores ISO string timestamps in the `created_at` field (a `VARCHAR` equivalent under the hood). To perform accurate time comparisons against `datetime.utcnow() - timedelta(hours=24)`, the scheduler utilizes SQLAlchemy's type casting:
`sa.cast(HelpRequest.created_at, sa.DateTime) <= cutoff_time`.
This leverages the native PostgreSQL date parsing engine, ensuring mathematically correct boundaries rather than relying on brittle lexicographical string sorting. Identified records are transitioned to `HelpRequestStatus.CANCELLED`.

---

## 11. Alembic Migrations

To manage evolving database schemas gracefully, Sanad utilizes `alembic`. The core of the configuration lies in `alembic/env.py`.

The environment script programmatically imports `os` and `dotenv`, loading the `.env` file explicitly. It injects the `DATABASE_URL` string directly into the Alembic Config object `config.set_main_option("sqlalchemy.url", database_url)`.
By importing the central `target_metadata = SQLModel.metadata`, Alembic automatically introspects all Python model definitions and diffs them against the active PostgreSQL schema, generating precise `ALTER TABLE` scripts automatically.

---

## 12. Containerization (`Dockerfile`)

The deployment architecture relies on Docker. The `Dockerfile` is optimized for production execution:
- **Base Image**: Uses `python:3.11-slim`, stripping out heavy build tools to minimize image size and attack surface.
- **Dependency Layering**: Copies `requirements.txt` and executes `pip install --no-cache-dir` first. This leverages Docker's layer caching mechanism, preventing full library reinstalls unless the requirements file itself changes.
- **Entrypoint**: `CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000", "--reload"]`. Exposes the application to the container's internal network on port 8000.

---

## 13. File Upload System (`file_validation.py`)

To defend against malicious file injections or massive payload denial-of-service (DoS) attacks, Sanad intercepts multipart form data with `file_validation.py`.

### Multi-Stage Validation
1. **Extension Checking**: Parses the file extension (e.g., `.jpg`, `.mp3`) against a strict `_ALLOWED_EXTENSIONS` dictionary mapped to MIME types.
2. **Payload Size Checking**: Limits images to `MAX_IMAGE_SIZE` (5 MB) and audio to `MAX_AUDIO_SIZE` (10 MB).
3. **Magic Byte Verification**: A sophisticated security layer. An attacker can rename an `.exe` to `.jpg` to bypass extension checks. This function inspects the raw binary header bytes (e.g., `\xff\xd8\xff` for JPEG, `ID3` for MP3) verifying that the binary content genuinely matches the declared MIME format.

---

## 14. API Versioning & Router Structure

Sanad avoids building a monolithic application file. Instead, the `app/routes/` directory houses specialized sub-routers (`admin.py`, `auth.py`, `chat.py`, `help_requests.py`, etc.).

The `__init__.py` file inside the `routes` package acts as the router registry. It creates a master `api_router = APIRouter()` and sequentially includes the sub-routers, appending specific OpenAPI swagger documentation `tags` to each (e.g., `tags=["auth"]`).
`main.py` simply imports this single `api_router` and mounts it, keeping the root application incredibly clean and logically segregated.

---

## 15. Error Handling Patterns

Instead of silently failing or returning untyped dictionaries, the architecture standardizes error propagation using FastAPI's native `HTTPException`.

Across models, routers, and services, exceptions explicitly define both the `status_code` and the `detail` parameter. For instance, in the `validators.py` file, if password complexity checks fail, it raises `HTTPException(status_code=400, detail="كلمة المرور يجب أن تحتوي على حرف كبير واحد على الأقل")`. 
This guarantees that clients receive predictable JSON responses `{"detail": "Error Message"}` and correct HTTP protocol semantics for every edge case.

---
**End of Chapter**
