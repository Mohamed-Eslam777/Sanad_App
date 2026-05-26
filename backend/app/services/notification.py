from fastapi import WebSocket
from typing import Dict, Set
from datetime import datetime

from app.services.fcm_service import send_push_notification

class ConnectionManager:
    """Manages WebSocket connections for real-time notifications"""

    MAX_CONNECTIONS_PER_USER = 3
    MAX_TOTAL_CONNECTIONS = 1000
    
    def __init__(self):
        self.active_connections: Dict[int, Set[WebSocket]] = {}
    
    async def connect(self, websocket: WebSocket, volunteer_id: int, skip_accept: bool = False):
        """Accept and store a new WebSocket connection"""

        # ── Total connection limit ────────────────────────────────────────────
        # Guard against server-wide memory exhaustion before doing anything else.
        total = sum(len(v) for v in self.active_connections.values())
        if total >= self.MAX_TOTAL_CONNECTIONS:
            await websocket.close(
                code=1013,
                reason="Server at capacity",
            )
            print(f"🚫 Connection refused — server at capacity ({total}/{self.MAX_TOTAL_CONNECTIONS})")
            return

        # ── Per-user connection limit ─────────────────────────────────────────
        # If the user already holds MAX_CONNECTIONS_PER_USER connections, close
        # the oldest one (lowest id() value acts as a stable insertion proxy)
        # before accepting the new one so the cap is always respected.
        existing: set = self.active_connections.get(volunteer_id, set())
        if len(existing) >= self.MAX_CONNECTIONS_PER_USER:
            oldest = min(existing, key=id)
            await oldest.close(code=1008, reason="Connection limit reached")
            existing.discard(oldest)
            print(
                f"⚠️  Volunteer {volunteer_id} hit the per-user connection limit "
                f"({self.MAX_CONNECTIONS_PER_USER}). Oldest connection closed."
            )

        if not skip_accept:
            await websocket.accept()
        if volunteer_id not in self.active_connections:
            self.active_connections[volunteer_id] = set()
        self.active_connections[volunteer_id].add(websocket)
        print(f"✅ Volunteer {volunteer_id} connected. Total connections: {len(self.active_connections[volunteer_id])}")
    
    def disconnect(self, websocket: WebSocket, volunteer_id: int):
        """Remove a WebSocket connection"""
        if volunteer_id in self.active_connections:
            self.active_connections[volunteer_id].discard(websocket)
            if not self.active_connections[volunteer_id]:
                del self.active_connections[volunteer_id]
        print(f"❌ Volunteer {volunteer_id} disconnected")
    
    async def send_personal_message(self, message: dict, volunteer_id: int):
        """Send a message to a specific volunteer (all their connections)"""
        if volunteer_id in self.active_connections:
            disconnected = set()
            for connection in self.active_connections[volunteer_id]:
                try:
                    await connection.send_json(message)
                    print(f"📤 Sent notification to volunteer {volunteer_id}")
                except Exception as e:
                    print(f"❌ Failed to send to volunteer {volunteer_id}: {e}")
                    disconnected.add(connection)
            
            # Clean up disconnected connections
            for conn in disconnected:
                self.active_connections[volunteer_id].discard(conn)
    
    async def broadcast_to_all_volunteers(self, message: dict):
        """Broadcast a message to all connected volunteers"""
        for volunteer_id in list(self.active_connections.keys()):
            await self.send_personal_message(message, volunteer_id)
    
    def get_active_volunteers(self) -> list:
        """Get list of currently connected volunteer IDs"""
        return list(self.active_connections.keys())

# Global connection manager instance
manager = ConnectionManager()

async def notify_volunteers_new_request(request_id: int, request_data: dict):
    """
    Send notification to all active volunteers about a new help request
    Call this function when a new help request is created
    """
    notification = {
        "type": "new_help_request",
        "request_id": request_id,
        "title": "طلب مساعدة جديد",
        "body": f"طلب جديد: {request_data.get('request_type', 'مساعدة')}",
        "data": request_data,
        "timestamp": datetime.now().isoformat()
    }
    
    await manager.broadcast_to_all_volunteers(notification)

async def notify_volunteer_request_accepted(volunteer_id: int, request_data: dict):
    """
    Notify a specific volunteer that their offer was accepted by the individual
    """
    notification = {
        "type": "request_accepted",
        "request_id": request_data.get('id'),
        "title": "تم قبول عرضك",
        "body": f"قبل الشخص المحتاج عرضك للمساعدة",
        "data": request_data,
        "timestamp": datetime.now().isoformat()
    }
    
    await manager.send_personal_message(notification, volunteer_id)

async def notify_individual_volunteer_offered(individual_id: int, request_data: dict, volunteer_data: dict):
    """
    Notify an individual that a volunteer offered to help.
    Sends via WebSocket (real-time) AND FCM (background push).
    """
    notification = {
        "type": "volunteer_offered",
        "request_id": request_data.get('id'),
        "volunteer_id": volunteer_data.get('id'),
        "volunteer_name": volunteer_data.get('name'),
        "message": "تطوع شخص للمساعدة في طلبك",
        "timestamp": datetime.now().isoformat()
    }
    # Deliver the notification to the individual if they have an active WebSocket
    # connection. send_personal_message is a no-op when the user is offline
    # (active_connections[individual_id] simply won't exist), so no explicit
    # KeyError handling is required — the manager already guards against it.
    await manager.send_personal_message(notification, individual_id)

    # ── FCM push fallback — reaches the user even when the app is backgrounded ──
    try:
        from sqlmodel import Session
        from app.database import engine
        from app.models.user import User

        with Session(engine) as session:
            user = session.get(User, individual_id)
            if user and user.fcm_token:
                volunteer_name = volunteer_data.get('name', 'شخص')
                await send_push_notification(
                    fcm_token=user.fcm_token,
                    title="متطوع جديد",
                    body=f"{volunteer_name} عرض مساعدتك",
                    data={
                        "type": "volunteer_offered",
                        "request_id": str(request_data.get('id', '')),
                    },
                )
    except Exception as e:
        # FCM is best-effort — never break the WebSocket notification path
        import logging
        logging.getLogger(__name__).error(f"FCM fallback failed: {e}")
