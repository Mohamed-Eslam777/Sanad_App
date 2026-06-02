from fastapi import FastAPI, WebSocket, WebSocketDisconnect, status, Request
from fastapi.responses import JSONResponse
from fastapi.staticfiles import StaticFiles
from fastapi.middleware.cors import CORSMiddleware
from jose import jwt, JWTError
from app.security import SECRET_KEY, ALGORITHM
from starlette.middleware.base import BaseHTTPMiddleware
from slowapi import _rate_limit_exceeded_handler
from slowapi.errors import RateLimitExceeded
from slowapi.middleware import SlowAPIMiddleware
from app.limiter import limiter

from contextlib import asynccontextmanager
import asyncio
import json
import os
import time
from collections import defaultdict
from dotenv import load_dotenv

# Import our new modules
from app.database import init_db
from app.routes import api_router
from app.middleware import ban_check_middleware
from app.services.notification import manager
from app.services.scheduler import cancel_expired_requests_job

load_dotenv()

@asynccontextmanager
async def lifespan(app: FastAPI):
    os.makedirs("uploads/audio", exist_ok=True)
    init_db()
    # Start the request auto-expiry background job (Feature #123)
    asyncio.create_task(cancel_expired_requests_job())
    yield



# --- Rate Limiting ---
_request_counts: dict = defaultdict(list)
RATE_LIMIT = int(os.getenv("RATE_LIMIT_PER_MINUTE", "60"))

class RateLimitMiddleware(BaseHTTPMiddleware):
    async def dispatch(self, request: Request, call_next):
        # Skip rate limiting for static files
        if request.url.path.startswith("/uploads"):
            return await call_next(request)

        ip = request.client.host if request.client else "unknown"
        now = time.time()
        window = 60  # 1-minute sliding window

        # Evict timestamps outside the window
        _request_counts[ip] = [
            t for t in _request_counts[ip]
            if now - t < window
        ]

        if len(_request_counts[ip]) >= RATE_LIMIT:
            return JSONResponse(
                status_code=429,
                content={"detail": "Too many requests. Limit: 60/minute."},
                headers={"Retry-After": "60"},
            )

        _request_counts[ip].append(now)
        return await call_next(request)


app = FastAPI(title="Sanad API", lifespan=lifespan)

app.state.limiter = limiter
app.add_exception_handler(RateLimitExceeded, _rate_limit_exceeded_handler)
app.add_middleware(SlowAPIMiddleware)

app.add_middleware(RateLimitMiddleware)

origins = os.getenv("ALLOWED_ORIGINS", "http://localhost:3000,http://127.0.0.1:8000").split(",")
app.add_middleware(
    CORSMiddleware,
    allow_origins=origins,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.middleware("http")(ban_check_middleware)



app.mount("/uploads", StaticFiles(directory="uploads"), name="uploads")

app.include_router(api_router)



@app.websocket("/ws/notifications/{user_id}")
async def websocket_notifications(websocket: WebSocket, user_id: int):
    await websocket.accept()

    # ── Step 1: receive token as first message (never in URL / logs) ──────────
    try:
        auth_message = await asyncio.wait_for(
            websocket.receive_text(),
            timeout=10.0,
        )
        token = auth_message.strip()
        if not token:
            await websocket.close(code=4001, reason="Token required")
            return
    except asyncio.TimeoutError:
        await websocket.close(code=4001, reason="Auth timeout")
        return

    # ── Step 2: validate token (logic unchanged) ──────────────────────────────
    try:
        payload = jwt.decode(token, SECRET_KEY, algorithms=[ALGORITHM])
        token_user_id = payload.get("sub")
        role = payload.get("role")
        
        if token_user_id is None or int(token_user_id) != user_id:
            await websocket.close(code=status.WS_1008_POLICY_VIOLATION)
            return
            
        if role not in ["volunteer", "individual"]:
            await websocket.close(code=status.WS_1008_POLICY_VIOLATION)
            return
            
    except JWTError:
        await websocket.close(code=status.WS_1008_POLICY_VIOLATION)
        return

    await manager.connect(websocket, user_id, skip_accept=True)
    try:
        while True:
            # Keep connection alive and listen for incoming messages
            data_str = await websocket.receive_text()
            if data_str == "ping":
                await websocket.send_json({"type": "pong"})
            else:
                try:
                    data = json.loads(data_str)
                    event_type = data.get("type")
                    if event_type in ("typing", "message_read"):
                        receiver_id = data.get("receiver_id")
                        if receiver_id:
                            asyncio.create_task(manager.send_personal_message(data, receiver_id))
                except json.JSONDecodeError:
                    pass
    except WebSocketDisconnect:
        manager.disconnect(websocket, user_id)
