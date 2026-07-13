from fastapi import APIRouter
from .auth import router as auth_router
from .help_requests import router as help_requests_router
from .chat import router as chat_router
from .ratings import router as ratings_router
from .users import router as users_router
from .admin import router as admin_router
from .admin_roles import router as admin_roles_router
from .volunteer import router as volunteer_router
from .reports import router as reports_router

api_router = APIRouter()

api_router.include_router(auth_router, tags=["auth"])
api_router.include_router(help_requests_router, tags=["help requests"])
api_router.include_router(chat_router, tags=["chat"])
api_router.include_router(ratings_router, tags=["ratings"])
api_router.include_router(users_router, tags=["users"])
api_router.include_router(admin_router)
api_router.include_router(admin_roles_router)
api_router.include_router(volunteer_router, tags=["volunteer"])
api_router.include_router(reports_router)
