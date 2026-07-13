"""
backend/app/middleware/ban_check.py

Extracted from the original app/middleware.py to allow app/middleware/
to become a proper package (needed for audit_middleware.py).
Logic is unchanged.
"""

from fastapi import Request
from fastapi.responses import JSONResponse
from sqlmodel import Session
from jose import jwt, JWTError
from app.database import engine
from app.models.user import User
from app.security import SECRET_KEY, ALGORITHM

_BAN_MESSAGE = "لقد تم حظر حسابك لسوء سلوكك"

SAFE_PATHS = (
    "/uploads", "/docs", "/openapi",
    "/auth/login", "/auth/register",
    "/auth/forgot-password", "/auth/verify-otp", "/auth/reset-password",
)
# BUG-06 fix: "/auth" was previously listed as a bare prefix, allowing banned
# users to hit /auth/refresh and /auth/logout without a ban check.
# Only the five sub-paths above are reachable before a valid session exists.
# /auth/refresh and /auth/logout must go through the ban check so a banned
# user's refresh token is rejected.  /uploads is addressed separately (BUG-01).


async def ban_check_middleware(request: Request, call_next):
    """
    Intercepts requests. Skips safe paths.
    Extracts JWT to check if the user is banned. Returns 403 if banned.
    Allows unauthenticated requests to pass (to be caught by route dependencies).
    """
    if request.url.path.startswith(SAFE_PATHS):
        return await call_next(request)

    auth_header = request.headers.get("Authorization")
    if auth_header and auth_header.startswith("Bearer "):
        token = auth_header.split(" ")[1]
        try:
            payload = jwt.decode(token, SECRET_KEY, algorithms=[ALGORITHM])
            user_id_str = payload.get("sub")
            if user_id_str and user_id_str.isdigit():
                user_id = int(user_id_str)
                with Session(engine) as session:
                    user = session.get(User, user_id)
                    if user and not user.is_active:
                        return JSONResponse(
                            status_code=403,
                            content={"detail": _BAN_MESSAGE},
                        )
        except JWTError:
            pass  # Invalid token, let route dependencies handle authentication

    return await call_next(request)
