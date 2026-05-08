from sqlmodel import SQLModel, create_engine, Session
from sqlalchemy import text
import os

sqlite_url = "sqlite:///sanad.db"
engine = create_engine(sqlite_url)

def get_session():
    with Session(engine) as session:
        yield session

def init_db():
    SQLModel.metadata.create_all(engine)
    with engine.connect() as conn:
        try:
            conn.execute(text("ALTER TABLE chatmessage ADD COLUMN audio_url VARCHAR"))
            conn.execute(text("ALTER TABLE rating ADD COLUMN comment VARCHAR"))
            conn.execute(text("ALTER TABLE helprequest ADD COLUMN latitude FLOAT"))
            conn.execute(text("ALTER TABLE helprequest ADD COLUMN longitude FLOAT"))
            conn.commit()
        except Exception:
            pass  # columns already exist — nothing to do
