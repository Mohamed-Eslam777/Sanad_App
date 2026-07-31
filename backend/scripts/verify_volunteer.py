from app.security import hash_password
from sqlmodel import Session, create_engine, select
from app.models.user import User
import os

engine = create_engine(os.getenv("DATABASE_URL"))
with Session(engine) as s:
    u = s.exec(select(User).where(User.email == "volunteer1@test.com")).first()
    print(u.id, u.email, u.role, u.is_verified, u.is_active)
