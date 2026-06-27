# backend/app/middleware/__init__.py
# Re-export for backward-compatible import: `from app.middleware import ban_check_middleware`
from .ban_check import ban_check_middleware, _BAN_MESSAGE

__all__ = ["ban_check_middleware", "_BAN_MESSAGE"]

