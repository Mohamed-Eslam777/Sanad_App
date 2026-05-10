from fastapi import FastAPI, WebSocket, WebSocketDisconnect, status
from fastapi.middleware.cors import CORSMiddleware
from jose import jwt, JWTError
from app.security import SECRET_KEY, ALGORITHM

from contextlib import asynccontextmanager
import os
from dotenv import load_dotenv

# Import our new modules
from app.database import init_db
from app.routes import api_router
from app.middleware import ban_check_middleware
from app.services.notification import manager

load_dotenv()

@asynccontextmanager
async def lifespan(app: FastAPI):
    os.makedirs("uploads/audio", exist_ok=True)
    init_db()
    yield

app = FastAPI(title="Sanad API", lifespan=lifespan)

origins = os.getenv("ALLOWED_ORIGINS", "http://localhost:3000,http://127.0.0.1:8000").split(",")
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.middleware("http")(ban_check_middleware)



app.include_router(api_router)

@app.websocket("/ws/notifications/{volunteer_id}")
async def websocket_notifications(websocket: WebSocket, volunteer_id: int, token: str):
    await websocket.accept()
    try:
        payload = jwt.decode(token, SECRET_KEY, algorithms=[ALGORITHM])
        user_id = payload.get("sub")
        if user_id is None or int(user_id) != volunteer_id:
            await websocket.close(code=status.WS_1008_POLICY_VIOLATION)
            return
    except JWTError:
        await websocket.close(code=status.WS_1008_POLICY_VIOLATION)
        return

    await manager.connect(websocket, volunteer_id, skip_accept=True)
    try:
        while True:
            # Keep connection alive and listen for incoming messages (ping/pong)
            data = await websocket.receive_text()
            if data == "ping":
                await websocket.send_text("pong")
    except WebSocketDisconnect:
        manager.disconnect(websocket, volunteer_id)
