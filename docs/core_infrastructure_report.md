# Chapter: Core & Shared Infrastructure — Sanad (سند)

---

## Table of Contents
1. [Dependency Injection (`locator.dart`)](#1-dependency-injection-locatordart)
2. [Navigation System (`app_router.dart`)](#2-navigation-system-app_routerdart)
3. [Theme System](#3-theme-system)
4. [Localization System](#4-localization-system)
5. [API Service (`ApiClient`)](#5-api-service-apiclient)
6. [WebSocket Service](#6-websocket-service)
7. [Notification Service](#7-notification-service)
8. [Location Service](#8-location-service)
9. [Text-to-Speech (TTS) Service](#9-text-to-speech-tts-service)
10. [Accessibility Screen (`visually_impaired_screen.dart`)](#10-accessibility-screen-visually_impaired_screendart)
11. [Shared Widgets](#11-shared-widgets)
12. [Shared Models](#12-shared-models)
13. [Voice Flow Architecture (`VoiceFlowMixin`)](#13-voice-flow-architecture-voiceflowmixin)
14. [Security: `BannedScreen`](#14-security-bannedscreen)
15. [Local Storage Service (`Hive`)](#15-local-storage-service-hive)

---

## 1. Dependency Injection (`locator.dart`)

Sanad uses the `get_it` package for dependency injection, centralizing the creation and lifecycle management of core services, repositories, and ViewModels (Cubits) into `locator.dart`.

### Registration Order
The registration is strictly ordered to satisfy dependency trees:
1. **Core Network**: `ApiClient` is registered first as a `LazySingleton`, ensuring only one authenticated HTTP client exists.
2. **Services**: `LocationService`, `NotificationService`, `TtsService`, and `WebSocketService` are registered as `LazySingleton`.
3. **Repositories**: Feature repositories (`AuthRepository`, `ChatRepository`, etc.) are registered as `LazySingleton` and injected with the `locator<ApiClient>()`.
4. **Cubits**: 
   - **App-level State**: `LocaleCubit`, `ThemeCubit`, and `VoiceCubit` are registered as `LazySingleton` because their state dictates the global app shell.
   - **Feature-level State**: Screen-specific state managers like `LoginCubit`, `RegisterCubit`, and `ProfileSettingsCubit` are registered as `Factory`. This ensures a fresh state instance is generated every time a screen is built, preventing stale data leaks between sessions.

### The Refresh Callback Wire-up
A critical architectural decision in `locator.dart` avoids a circular dependency between `ApiClient` (which makes requests) and `AuthRepository` (which refreshes tokens using requests). 
Instead of passing `AuthRepository` into `ApiClient`'s constructor, `locator.dart` wires them together post-instantiation via:
`locator<ApiClient>().setRefreshCallback(() => locator<AuthRepository>().refreshAccessToken());`

---

## 2. Navigation System (`app_router.dart`)

The app leverages `go_router` for declarative routing. The `AppRouter` class defines static route strings and configures the `GoRouter` instance.

### Route Definitions and Parameter Passing
- Static Routes: `/` (Home), `/login`, `/register`, `/banned`.
- Dynamic Paths: `/volunteer/:userId`, `/chat/:requestId`. 
- State Extras: To pass complex objects (like `UserModel`), `app_router.dart` relies on `state.extra`. For example, the `volunteerDashboard` route extracts `state.extra as UserModel` to initialize the screen.

### Dependency Injection at the Route Level
`app_router.dart` serves as the composition root for Flutter widgets. It wraps screens in `BlocProvider`s:
- **Factory Creation**: For routes like `/login`, it uses `BlocProvider(create: (_) => locator<LoginCubit>())`.
- **Value Propagation**: For multi-screen flows like the Forgot Password pipeline (`/forgot-password/otp` and `/reset`), the router passes the existing Cubit instance via `state.extra` and mounts it using `BlocProvider.value(value: extra['cubit'])`. This preserves the verification state across screen transitions.

### Global Error Handling
The router defines an `errorBuilder` that catches unknown paths (e.g., corrupted deep links) and displays a fallback `Scaffold` containing "Page not found".

---

## 3. Theme System

Theming is globally managed by `ThemeCubit`, which operates strictly on the `ThemeMode` enum (`ThemeMode.light` or `ThemeMode.dark`).

### Persistence
`ThemeCubit` utilizes `shared_preferences`. Upon construction, it reads the `theme_mode` key. If the value is `'dark'`, it immediately emits `ThemeMode.dark`. 
The methods `toggleTheme()` and `setDark(bool value)` update the state and simultaneously overwrite the `SharedPreferences` cache.

### Typography
Throughout the project, raw `TextStyle` objects are eschewed in favor of the `GoogleFonts.cairo()` method. Cairo is an Arabic-first font that ensures typographic consistency and legibility for right-to-left UI layouts.

---

## 4. Localization System

Sanad relies on Flutter's official `flutter_localizations` package, driven by Application Resource Bundle (`.arb`) files located in `lib/l10n/`.

### Locale State Management
`LocaleCubit` manages the active language, wrapping the `Locale` inside a `LocaleState` object that exposes an `isArabic` getter. 
Like the Theme system, it reads the `language_code` from `shared_preferences` on startup (defaulting to `'en'`). The `setLocale` method strictly validates inputs against an allowed list `['en', 'ar']` to prevent unsupported locales from crashing the UI.

### ARB Structure
The `app_en.arb` (15 KB) and `app_ar.arb` (20 KB) files contain key-value pairs defining every string in the app, including complex interpolations for error messages. The Flutter toolchain generates `AppLocalizations` classes from these files at compile time.

---

## 5. API Service (`ApiClient`)

The `ApiClient` extends `http.BaseClient` to act as a centralized interceptor for all HTTP traffic.

### Token Injection
The overridden `send()` method checks `FlutterSecureStorage` for an `access_token`. If present, it forcefully injects an `Authorization: Bearer <token>` header into the `BaseRequest`.

### 401 Unauthorized Interceptor & Refresh Logic
If a request yields a 401 status:
1. **Public Guard**: It checks if the URL matches the `_publicEndpoints` list (e.g., `/login/`, `/register/`). If so, it returns the 401 unmolested.
2. **Refresh Attempt**: It attempts a token refresh using `_tryRefreshViaPlainHttp()`. Crucially, this method uses the raw `http.post()` rather than the internal `BaseClient.send()`. This architectural sandbox guarantees that a failed refresh request cannot recursively trigger *another* refresh attempt, preventing infinite network loops.
3. **Retry**: If the refresh succeeds, the original `BaseRequest` is cloned (since `BaseRequest` streams cannot be read twice), the new token is injected, and the request is retried exactly once.
4. **Eviction**: If the refresh fails, `clearTokens()` is called, and `go_router` forcefully redirects the user to `/login`.

### Global Ban Handling
The `ApiService` exposes a static `handleBanCheck` method. Feature repositories wrap API calls with this function. If the response is a `403 Forbidden` and the JSON payload contains "حظر" (Ban), it mounts a high-priority `AlertDialog` and kicks the user to the `BannedScreen`.

---

## 6. WebSocket Service

The `WebSocketService` is a robust, singleton state machine managing real-time data flow for chats and help requests.

### Connection Lifecycle & Handshake Fix
When `connect(volunteerId)` is called:
1. It builds the URL using `ApiConstants.getWebSocketUrl()`.
2. It initializes the `WebSocketChannel`.
3. **Critical Bug Fix**: It `await _channel!.ready;` to ensure the TCP/TLS handshake finishes. 
4. Immediately post-handshake, it writes the raw JWT access token as the very first text frame to the sink. The FastAPI backend expects this exact sequence for authentication.

### Reconnection Backoff Strategy
If the socket closes unexpectedly (e.g., `closeCode == 1011` Server Error), `_scheduleReconnect()` implements an exponential backoff algorithm: `math.pow(2, _reconnectAttempts - 1)`. 
If the backend explicitly rejects the JWT with a policy violation (`closeCode == 1008` or `4001`), the `_shouldReconnect` flag is forced to `false` to prevent hammering the server.

### Heartbeat
To prevent load balancers from killing idle TCP connections, a `Timer.periodic` sends a `"ping"` string every 15 seconds.

### Event Dispatching
The `_onMessage` parser extracts the `type` field and delegates to private handlers (e.g., `_handleNewHelpRequest`), which in turn trigger the `NotificationService` to push OS-level alerts. The raw JSON is also broadcast via a `StreamController` for UI consumption.

---

## 7. Notification Service

`NotificationService` integrates Firebase Cloud Messaging (FCM) and `flutter_local_notifications`.

### Initialisation
1. Initialises Firebase.
2. Registers a top-level `@pragma('vm:entry-point')` background handler, `_firebaseMessagingBackgroundHandler`, enabling the app to wake up and process messages when closed.
3. Retrieves the FCM token and sends it to the backend via `_saveFcmTokenToBackend`.

### Local Notifications
It configures `AndroidInitializationSettings` and `DarwinInitializationSettings` to request strict iOS permissions (Alert, Badge, Sound).
Methods like `showNewRequestNotification` abstract the raw ID management (using integer offsets like `requestId + 10000` to prevent collision between request IDs and chat IDs) and construct localized notification payloads.

### Payload Routing
The `_onNotificationTapped` callback parses prefix strings (e.g., `'new_request:123'`) to determine routing logic when the user taps a system notification tray item.

---

## 8. Location Service

The `LocationService` is a wrapper around `geolocator`, responsible for GPS fetching and mathematical spatial reasoning.

### Permission Flow
`getCurrentLocationWithDialog` handles the complex Android/iOS permission lifecycle:
1. Checks if hardware GPS is enabled.
2. Checks current permission state.
3. If denied, it mounts `_showPermissionExplanationDialog`, an RTL-enforced Arabic dialog explicitly detailing *why* the app needs location (finding volunteers, ETA) and privacy guarantees.
4. If permanently denied, it offers a deep link to OS Settings via `Geolocator.openAppSettings()`.

### Live Tracking
`startLiveTracking` returns a `Position` stream with a `distanceFilter: 10`, meaning the OS will only wake the Flutter isolate when the device moves 10 meters, drastically saving battery life.

### Spatial Mathematics
- `calculateDistance`: Uses the `Haversine formula` to compute the great-circle distance between two latitude/longitude coordinates in kilometers, factoring in the Earth's radius (`6371.0 km`).
- `estimateETA`: Assumes an average urban traversal speed of 30 km/h, returning localized Arabic strings (e.g., `أقل من دقيقة`, `$minutes دقيقة`).

---

## 9. Text-to-Speech (TTS) Service

`TtsService` bypasses local OS TTS engines in favor of the premium Google Cloud Text-to-Speech REST API, ensuring high-quality, uniform Arabic (`ar-XA`) synthesis across all devices.

### Architecture
1. **Network Synthesis**: It POSTs the string to `texttospeech.googleapis.com` requesting MP3 audio encoding.
2. **Audio Decoding**: The backend returns Base64. On Web, it plays via `data:audio/mp3;base64,`. On Native, it writes the decoded `Uint8List` to the device's temporary directory (`sanad_tts.mp3`).
3. **Playback**: Uses the `just_audio` package to play the file and awaits the `ProcessingState.completed` stream event.

### Safety Guards
- **Global Kill Switch**: It strictly respects `_globalEnabled`. If the user disables voice globally, `_player.stop()` is called instantly, and future synthesis is aborted.
- **API Key Guard**: If the `AppConfig.googleMapsApiKey` is unconfigured, it logs a warning and exits, preventing fatal HTTP 400 crashes.
- **Debouncing**: Enforces a 2-second debounce window (`_debounceDuration`) against identical strings to prevent the app from stuttering the same phrase multiple times if UI rebuilds trigger consecutive TTS calls.

---

## 10. Accessibility Screen (`visually_impaired_screen.dart`)

This screen represents Sanad's commitment to inclusive design.

### State Transitions
Unlike standard screens, this UI leverages hardware heavily (Mic + TTS). On `initState`, it forcefully updates `AccessibilityCubit` to mirror the global voice settings and initiates an introductory TTS sequence.

### Voice Navigation
The `_startVoiceNavigation` method:
1. Emits a listening state via the Cubit.
2. Invokes `SanadAssistantService.recordAndTranscribe` with a strict 6-second max duration and 2-second silence cutoff threshold (`-40.0 dB`).
3. Passes the transcribed text back to the Cubit.

### Command Routing
The `_handleNavigation` method acts as a fuzzy-logic router. It uses simple regex/substring matching on the transcription (e.g., `دخول`, `تسجيل`) to push the `LoginScreen` or `RegisterScreen`.

---

## 11. Shared Widgets

A suite of highly reusable, accessible components resides in `lib/shared/widgets/`.

- **`AccessibleButton`**: A drop-in replacement for `ElevatedButton`. It intercepts the `onPressed` callback to instantly trigger `TtsService().speak(label)`, ensuring visually impaired users receive immediate auditory feedback upon interaction.
- **`AccessibleTextField`**: Wraps a `TextFormField`. Features an inline `IconButton` that, when tapped, activates the `SanadAssistantService` to record speech, transcribe it, insert it into the `TextEditingController`, and read the final string aloud. It also leverages the `Focus` widget to read the field's label upon focus.
- **`UserAvatar`**: A robust wrapper around `Image.network`. It handles `loadingBuilder` states by injecting a `CircularProgressIndicator` matching byte progress, and gracefully falls back to an `Icons.person` `CircleAvatar` if the URL is null, malformed, or 404s.
- **`VoiceToggleButton` / `VoiceKillSwitchFAB`**: UI components bound directly to the `VoiceCubit`. They allow users to toggle the global `TtsService` mute state from any screen.
- **`VolunteerStatsCard`**: A complex, gradient-styled dashboard card. It queries the `ApiClient` independently for `/volunteer/stats/` and handles its own `isLoading` and `error` states, isolating complex UI rendering from parent screens.
- **`WaveLoader`**: A custom `AnimatedBuilder` that generates 10 bars. It mimics a CSS keyframe animation using standard mathematical wave functions (`math.sin(t - delay) * 1.32`) to scale the Y-axis of the bars in a sequential ripple effect.

---

## 12. Shared Models

Data structures are rigorously defined using Dart Data Classes.

- **`UserModel`**: Maps the FastAPI `User` schema. Handles `null` safely for optional paths (`idCardPath`, `selfiePath`) and aliases fields to adapt to varying JSON structures (`json['user_id'] ?? json['id']`).
- **`HelpRequestModel`**: A complex composition object mapping the `HelpRequest` schema. It contains nested `IndividualInfo` and `VolunteerInfo` sub-models. Both sub-models expose a `toUserModel()` factory method, allowing them to be seamlessly injected into the `ChatScreen` which expects full `UserModel` entities.

---

## 13. Voice Flow Architecture (`VoiceFlowMixin`)

`VoiceFlowMixin` transforms any `StatefulWidget` into an interactive, voice-driven state machine.

### State Machine Definition
It defines `VoiceState` enum: `idle`, `speakingQuestion`, `listening`, `confirming`, `done`.

### The Loop
The `runVoiceForm` method accepts a list of `VoiceQuestion` objects (containing the string question and the target `TextEditingController`).
It iterates through the questions sequentially:
1. `_tts.speak()` asks the question.
2. It delegates to `DialogueController.askAndConfirm()`, which opens the mic, awaits a response, and asks "Did you mean [X]?" to confirm.
3. A `while` loop aggressively polls the `DialoguePhase` every 200ms, syncing the backend dialogue phase to the UI `VoiceState` so that visual indicators (like the `WaveLoader`) activate perfectly in sync with the hardware microphone.
4. If confirmed, it writes the string to the `TextEditingController`. If the user says "skip" (تخطي), it gracefully proceeds to the next field.

---

## 14. Security: `BannedScreen`

The `BannedScreen` is a specialized routing dead-end designed for user containment.

When the `ApiService` global ban interceptor triggers, the router flushes the entire navigation stack (`pushAndRemoveUntil`) and mounts `BannedScreen`.
It features a red color palette (`Colors.red.withValues`), a prominent `Icons.block`, and explicit instructions indicating an administrative ban. The only available action is an `OutlinedButton` routing back to `/login`, forcing the user to authenticate as a different (unbanned) identity to use the app.

---

## 15. Local Storage Service (`Hive`)

`LocalStorageService` abstracts the initialization and box management for the `hive_flutter` NoSQL database.

- **Initialization**: `init()` fetches the secure path via `getApplicationDocumentsDirectory()` and initializes Hive.
- **Box Management**: `openBox<T>` checks `Hive.isBoxOpen` to prevent redundant disk I/O, returning the cached box instance if it exists, or asynchronously opening it if it does not.
- **Teardown**: `closeAllBoxes()` securely flushes and closes data streams.

---
**End of Chapter**
