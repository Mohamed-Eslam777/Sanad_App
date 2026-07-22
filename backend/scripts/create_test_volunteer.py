from app.security import hash_password
from app.models.user import User
from app.models.admin_role import UserRole
from sqlmodel import Session, create_engine
import os

DATABASE_URL = os.getenv("DATABASE_URL")
engine = create_engine(DATABASE_URL)

with Session(engine) as session:
    new_user = User(
        name="Test Volunteer",
        email="volunteer1@test.com",
        password=hash_password("Volunteer123!"),
        role=UserRole.volunteer,
        phone="01000000000",
        age="25",
        gender="male",
        disability_type=None,
        id_card_path="uploads/test_id.jpg",
        selfie_path="uploads/test_selfie.jpg",
        is_active=True,
        is_verified=True,
    )
    session.add(new_user)
    session.commit()
    session.refresh(new_user)
    print(f"Created volunteer user id={new_user.id} email={new_user.email}")
