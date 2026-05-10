from sqlmodel import SQLModel, create_engine, Session
from sqlalchemy import text
import os

sqlite_url = "sqlite:///sanad.db"
engine = create_engine(sqlite_url, connect_args={"check_same_thread": False})

def get_session():
    with Session(engine) as session:
        yield session

def init_db():
    SQLModel.metadata.create_all(engine)
