"""
FCM Service — Firebase Cloud Messaging for background push notifications.
Set FCM_ENABLED=true and provide FIREBASE_CREDENTIALS_PATH in .env
to activate real push notifications in production.
"""
import os
import logging

logger = logging.getLogger(__name__)

FCM_ENABLED = os.getenv("FCM_ENABLED", "false").lower() == "true"
FIREBASE_CREDENTIALS_PATH = os.getenv("FIREBASE_CREDENTIALS_PATH", "")

_firebase_initialized = False


def _init_firebase():
    global _firebase_initialized
    if _firebase_initialized:
        return True
    if not FCM_ENABLED:
        return False
    if not FIREBASE_CREDENTIALS_PATH:
        logger.error("FCM_ENABLED=true but FIREBASE_CREDENTIALS_PATH missing")
        return False
    try:
        import firebase_admin
        from firebase_admin import credentials
        cred = credentials.Certificate(FIREBASE_CREDENTIALS_PATH)
        firebase_admin.initialize_app(cred)
        _firebase_initialized = True
        return True
    except Exception as e:
        logger.error(f"Firebase init failed: {e}")
        return False


async def send_push_notification(
    fcm_token: str,
    title: str,
    body: str,
    data: dict = None
) -> bool:
    """
    Send FCM push notification. Returns True on success.
    Falls back to logging when FCM_ENABLED=false.
    """
    if not FCM_ENABLED:
        logger.warning(
            f"[FCM DISABLED] Push to {fcm_token[:20]}...: {title} — {body}"
        )
        return True

    if not _init_firebase():
        return False

    try:
        from firebase_admin import messaging
        message = messaging.Message(
            notification=messaging.Notification(title=title, body=body),
            data=data or {},
            token=fcm_token,
        )
        response = messaging.send(message)
        logger.info(f"FCM sent: {response}")
        return True
    except Exception as e:
        logger.error(f"FCM send failed: {e}")
        return False
