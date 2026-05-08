from fastapi import Request
from fastapi.responses import JSONResponse
from sqlmodel import Session
from app.database import engine
from app.models.user import User

_BAN_MESSAGE = "لقد تم حظر حسابك لسوء سلوكك"

async def ban_check_middleware(request: Request, call_next):
    """
    Intercepts every request. If the caller supplies a user_id (query param or
    path param on /users/me/{id}) and that user is banned, returns 403 immediately
    with the required Arabic message so the Flutter app can display it.
    """
    # Extract user_id from query params (most endpoints use ?user_id= or form body)
    user_id_str = request.query_params.get("user_id")

    # Also catch path-param pattern /users/me/{user_id}
    if not user_id_str:
        path_parts = request.url.path.split("/")
        if "me" in path_parts:
            idx = path_parts.index("me")
            if idx + 1 < len(path_parts) and path_parts[idx + 1].isdigit():
                user_id_str = path_parts[idx + 1]

    if user_id_str and user_id_str.isdigit():
        user_id = int(user_id_str)
        with Session(engine) as session:
            user = session.get(User, user_id)
            if user and not user.is_active:
                return JSONResponse(
                    status_code=403,
                    content={"detail": _BAN_MESSAGE},
                )

    return await call_next(request)
