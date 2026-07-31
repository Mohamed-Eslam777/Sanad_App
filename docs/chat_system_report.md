# Chapter: Real-Time Chat System — Sanad (سند)

---

## Table of Contents

1. [System Overview & Architecture](#1-system-overview--architecture)
2. [Database Schema: ChatMessage Model](#2-database-schema-chatmessage-model)
3. [Chat Access Control & Security](#3-chat-access-control--security)
4. [Backend: ConnectionManager & WebSocket Layer](#4-backend-connectionmanager--websocket-layer)
5. [WebSocket Messaging Protocol](#5-websocket-messaging-protocol)
6. [Backend: Chat Endpoints Analysis (`chat.py`)](#6-backend-chat-endpoints-analysis-chatpy)
7. [Message History & Pagination](#7-message-history--pagination)
8. [ChatRepository: The Networking Interface](#8-chatrepository-the-networking-interface)
9. [State Management: ChatCubit Deep Dive](#9-state-management-chatcubit-deep-dive)
10. [ChatScreen UI: Layout & Scroll Behavior](#10-chatscreen-ui-layout--scroll-behavior)
11. [Message Types & ChatBubble Design](#11-message-types--chatbubble-design)
12. [Audio Messages Pipeline: Record, Upload, Play](#12-audio-messages-pipeline-record-upload-play)
13. [Typing Indicators Implementation](#13-typing-indicators-implementation)
14. [Read Receipts Architecture](#14-read-receipts-architecture)

---

## 1. System Overview & Architecture

The Sanad Chat System enables real-time communication between an individual (the requester) and a volunteer. Rather than relying entirely on a third-party service like Firebase Realtime Database for chat, the system utilizes a custom WebSocket implementation built on top of FastAPI, tightly coupled with a PostgreSQL database.

The architecture operates on a hybrid model:
- **HTTP REST APIs** are used for sending messages, uploading media, marking messages as read, and fetching history.
- **WebSockets** are used purely as a highly efficient *notification and signaling layer* (pushing payloads down to clients to trigger local HTTP refreshes or relaying transient state like typing indicators).

---

## 2. Database Schema: ChatMessage Model

The persistence layer is defined in `backend/app/models/chat_message.py` using `SQLModel`.

### Columns
- `id`: Primary key (Integer).
- `request_id`: Integer, Foreign Key to `helprequest.id` with `ondelete="CASCADE"`. This inextricably links a chat room to a specific help request.
- `sender_id` & `receiver_id`: Integer, Foreign Keys to `user.id` (`ondelete="CASCADE"`).
- `message`: String text payload. Defaults to an empty string if the message is audio-only.
- `audio_url`: String (nullable). Stores the fully qualified URL to the audio file.
- `timestamp`: Stored as an ISO-8601 formatted string (`datetime.now().isoformat()`).
- `is_read`: Boolean, defaults to `False`.

### Indexes & Optimization
To optimize the fetching of chat history (which requires sorting thousands of rows chronologically), a composite index is declared:
```python
__table_args__ = (
    Index("ix_chat_message_request_id_timestamp", "request_id", "timestamp"),
)
```
This guarantees `O(log N)` lookup times for the `ORDER BY timestamp` query on any given `request_id`.

---

## 3. Chat Access Control & Security

The system enforces strict multi-layered security to ensure that users cannot snoop on or interject into other conversations.

### Request Guarding
Every action—sending a message, fetching history, or deleting a message—requires a `request_id`. The backend executes an authorization check:
```python
if user_id not in [request.individual_id, request.volunteer_id]:
    raise HTTPException(status_code=403, detail="غير مصرح لك بالمشاركة في هذه المحادثة")
```
This ensures the sender is cryptographically verified (via their JWT `sub` claim matching `user_id`) as an active participant in the specific `HelpRequest`.

### Deletion Guarding
For `DELETE /chat/messages/{message_id}`, the system checks `if current_user["sub"] != message.sender_id`. Only the creator of the message can delete it.

---

## 4. Backend: ConnectionManager & WebSocket Layer

The real-time infrastructure relies on a globally instanced `ConnectionManager` residing in `backend/app/services/notification.py`.

### Resource Constraints & Protection
To prevent Denial of Service (DoS) attacks and Memory Exhaustion, the manager implements strict limits:
1. **Global Limit** (`MAX_TOTAL_CONNECTIONS = 1000`): If the server hits this cap, new incoming WebSockets are instantly closed with HTTP status `1013` (Server at capacity).
2. **Per-User Limit** (`MAX_CONNECTIONS_PER_USER = 3`): Prevents a single compromised user token from spinning up hundreds of sockets. If a 4th connection attempts to connect, the manager locates the *oldest* connection in the user's active set (via Python's `id()` function as a stable proxy for insertion age) and forcibly closes it with code `1008` (Policy Violation) before accepting the new connection.

### Broadcasting Capabilities
- `send_personal_message(message, user_id)`: Iterates through all active WebSocket connections mapped to `user_id` and fires `connection.send_json(message)`. Dead connections throwing `Exception` are caught, pooled in a `disconnected` set, and purged to maintain a clean connection registry.

---

## 5. WebSocket Messaging Protocol

The system utilizes a single unified WebSocket connection (`/ws/notifications/{user_id}`) for all real-time events, not just chat.

### Authentication Handshake
Connections are authenticated *after* upgrading to WebSocket. The client must transmit their JWT as the very first text frame within 10 seconds, circumventing the risk of exposing tokens in the connection URL.
If the token is missing, malformed, or invalid, the socket closes with code `4001` or `1008`.

### Event Types
Payloads are strictly JSON formatted with a mandatory `type` key:
- **Server to Client**:
  - `new_chat_message`: Dispatched when a new message row is committed. Contains the full message payload (`id`, `message`, `audio_url`, etc.).
  - `typing`: Relayed transient typing state.
  - `message_read`: Dispatched when the receiver calls `/chat/mark-read`.
- **Client to Server**:
  - `ping`: Keep-alive heartbeat (responds with `pong`).
  - Client-originated `typing` or `message_read` events are caught in the `while True` receive loop and immediately relayed to the target `receiver_id` via `asyncio.create_task(manager.send_personal_message(...))`.

---

## 6. Backend: Chat Endpoints Analysis (`chat.py`)

The `/chat/send` endpoint acts as the primary mutation vector.

### The Send Pipeline
1. **Validation**: Enforces that either `text` or `audio_url` is provided. Checks access control against the `HelpRequest`.
2. **Database Insertion**: A new `ChatMessage` is created, added to the `Session`, and `commit()`/`refresh()` is called to generate the sequence ID.
3. **Real-time Delivery**: An async task is spawned to hit the `ConnectionManager`:
   ```python
   asyncio.create_task(manager.send_personal_message({"type": "new_chat_message", "data": message_details}, receiver_id))
   ```
4. **FCM Fallback**: A secondary async task is spawned (`_send_chat_fcm()`). If the receiver has closed the app (meaning their WebSocket is disconnected), a Firebase Cloud Messaging push notification is transmitted directly to their device to alert them of the message.

### File Cleanup on Deletion
When a user deletes a message via `DELETE /chat/messages/{message_id}`, the backend extracts the filename from the `audio_url` and uses `asyncio.to_thread(os.remove, physical_path)` to wipe the orphaned `.m4a` file from the disk, preventing long-term storage bloat.

---

## 7. Message History & Pagination

The `GET /chat/history/{request_id}` endpoint handles historical retrieval.
- It uses standard SQL `OFFSET` and `LIMIT` parameters (`skip: int = 0`, `limit: int = 50`) mapped directly to the SQLAlchemy query builder (`.offset(skip).limit(limit)`).
- **Data Hydration**: The query utilizes `.join(SenderUser)` and `aliased(User)` to eagerly fetch the `sender.name` in a single SQL operation, returning a flattened, frontend-ready JSON object avoiding the N+1 query problem.

---

## 8. ChatRepository: The Networking Interface

On the Flutter client side, `ChatRepository` serves as the sole bridge to the REST API.
It utilizes a custom `ChatResult<T>` sealed-class wrapper to safely propagate HTTP successes or failures to the UI without throwing raw Exceptions.

### The `uploadAudio` Protocol
Audio uploads (`POST /chat/upload-audio`) employ `http.MultipartRequest`. 
Because Sanad supports Flutter Web, the repository uses conditional logic:
- **On Web**: Fetches the blob URL into `bodyBytes` and uploads a simulated `MultipartFile`.
- **On Native**: Uses `MultipartFile.fromPath`.
The endpoint processes the file, verifies it's under 5MB, saves it locally, and returns a fully resolved HTTP `audio_url`.

### The `sendMessage` Protocol
`sendMessage` acts as a macro. If an `audioFilePath` is provided, it *halts and awaits* the `uploadAudio` network call first. Once the upload yields a URL, it constructs a new `MultipartRequest` appending both the `text` and the `audio_url`, executing the final send command. Upon completion, native mobile temp files are aggressively deleted via `FileUtils.deleteFile(path)` to prevent local storage leaks.

---

## 9. State Management: ChatCubit Deep Dive

`ChatCubit` bridges the user interface with `ChatRepository` and the global `WebSocketService`.

### Connection Bootstrapping
Because the `WebSocketService` is a global singleton, `ChatCubit` seeds its initial `wsStatus` state by reading `WebSocketService().status` synchronously, preventing race conditions where the Cubit spins up *after* the socket connects and misses the initial stream emission.

### Offline Queueing (The Pending System)
Sanad guarantees no lost messages. If the volunteer goes into an offline tunnel, `sendTextMessage` checks `_webSocketService.isConnected`.
If `false`, the message text is appended to an in-memory `_pendingTextMessages` queue, and the UI immediately renders a mock `ChatMessage` with `isPending: true`.

When the WebSocket reconnects, the `_wsStatusSubscription` detects the `connected` state and triggers `_flushPendingQueue()`, automatically firing off the queued network requests sequentially.

### The Polling Engine
When the WebSocket listener detects a `new_chat_message` or `message_read` event targeting the current `requestId`, the Cubit invokes `fetchMessages(silent: true)`. The `silent` flag forces the network call to happen in the background without triggering `ChatStatus.loading` — yielding a smooth, flicker-free UI update as new messages drop into place.

---

## 10. ChatScreen UI: Layout & Scroll Behavior

`ChatScreen` serves as the primary visual coordinator.

### Dynamic App Bar
The app bar dynamically loads the `otherUser.selfiePath` into a `CircleAvatar`, and subtitles the header with either "Volunteer" or "Needy" based on the `otherUser.role` fetched from the localized `AppLocalizations`.

### Offline Indicator
A prominent amber banner (`غير متصل. ستتم مزامنة الرسائل عند عودة الاتصال.`) conditionally drops down from the top of the screen if the `ChatCubit` state detects a disconnected WebSocket, alerting the user to potential communication latency.

### The Auto-Scroll Algorithm
When a new message arrives, the `BlocConsumer` listener evaluates if the message list is populated. If true, it fires `_scrollToBottom()`.
This method uses `WidgetsBinding.instance.addPostFrameCallback` to wait exactly 1 frame until Flutter calculates the new render heights, then triggers `_scrollController.animateTo(maxScrollExtent)`.

---

## 11. Message Types & ChatBubble Design

Messages are rendered through a `ChatBubble` widget, differentiating dynamically between the current user (`isMe = true`) and the partner.

### Alignment & Aesthetics
- `isMe`: Floats right (`MainAxisAlignment.end`), styled with the primary brand color, with rounded corners on all sides *except* the bottom-right point to create a speech tail.
- `not isMe`: Floats left, includes the partner's miniature `CircleAvatar`, and uses a neutral surface color.

### Composition
`ChatBubble` delegates the interior rendering based on the payload:
- If `message.audioUrl != null`, it renders a `ChatAudioBubble`.
- Otherwise, it renders a `ChatTextBubble`.

---

## 12. Audio Messages Pipeline: Record, Upload, Play

Audio messaging is one of the most mechanically complex systems in Sanad.

### The Recording UI (`ChatInputField.dart`)
Instead of a simple text field, the input bar features a dynamic right-side button.
- If the text field is empty, the button is a Microphone icon.
- Tapping it (`onTapDown`) triggers the `record` package. It verifies microphone permissions, calculates a temporary cache path, and initializes the encoder (AAC for native, Opus for Web to maintain compatibility).
- A timer initiates, swapping the input bar out for a `PulsingDot` (a custom animated `FadeTransition` widget) and a live `_recordSeconds` counter.
- Releasing the button (`onTapUp`) calls `stopAndSend`, filtering out accidental taps (files under 1KB), and pipes the file path directly to the Cubit for upload.

### Playback (`ChatAudioBubble.dart`)
Audio playback is powered by the `just_audio` package.
- The bubble renders a Play/Pause button, a `Slider` tracking milliseconds, and total duration readouts.
- When `_togglePlay()` is hit, it passes the remote `audio_url` into `_player.setUrl()`.
- State streams (`playerStateStream`, `positionStream`) are listened to, causing `setState` redraws to animate the slider. Upon `ProcessingState.completed`, the slider gracefully resets to zero.

---

## 13. Typing Indicators Implementation

Typing indicators create the illusion of synchronous presence.

1. **Client Emission**: Not explicitly wired in the codebase shown to trigger *from* the UI (typically tied to `TextEditingController.onChanged`), but the WebSocket protocol fully supports the pipeline.
2. **Server Relay**: The FastAPI WebSocket loop catches the `{"type": "typing", "receiver_id": ...}` packet and immediately relays it to the partner's active connection.
3. **Client Reception**: The `ChatCubit` parses the `typing` event. It emits a new state with `isOtherUserTyping = true`.
4. **The Cleanup Timer**: To prevent the indicator from freezing on screen if the user suddenly drops connection, the Cubit initiates a `Timer(const Duration(seconds: 3))`. If no new typing events are received within 3 seconds, the timer fires, mutating the state back to `false` and hiding the UI label: `"${otherUser.name} يكتب..."`.

---

## 14. Read Receipts Architecture

Sanad supports a granular, message-level "Read Receipt" system similar to WhatsApp (one check vs two blue checks).

### The Lifecycle
1. **Send**: A new text is sent. The UI renders a single white checkmark (`Icons.check`).
2. **Reception**: The partner opens the chat. The UI (typically via an intersection observer or direct screen load) hits the `POST /chat/mark-read/{message_id}` endpoint.
3. **Database Mutation**: The backend verifies receiver ownership, sets `is_read = True`, and commits.
4. **The Pingback**: The backend instantly routes a WebSocket payload: `{"type": "message_read", "message_id": 123}` targeting the original sender.
5. **UI Update**: The sender's `ChatCubit` intercepts the pingback, triggers a silent background fetch to grab the updated `is_read` booleans from the database, and the UI dynamically swaps the icon to a blue double-check (`Icons.done_all`).

---
**End of Chapter**
