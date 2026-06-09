import bcrypt, hashlib
from sqlmodel import Session
from app.database import engine
from app.models.user import User

pwd = hashlib.sha256('Admin@1234'.encode()).hexdigest().encode()
hashed = bcrypt.hashpw(pwd, bcrypt.gensalt()).decode()

with Session(engine) as session:
    admin = User(name='Admin', email='admin@sanad.com', password=hashed, role='admin', phone='01000000000', age='25', gender='male', is_active=True, is_verified=True)
    session.add(admin)
    session.commit()
    print('Admin created successfully')
