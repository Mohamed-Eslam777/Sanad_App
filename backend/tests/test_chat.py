import pytest
from fastapi.testclient import TestClient
from unittest.mock import MagicMock, patch
import io
import os

from main import app
from app.security import get_current_user
from app.models.user import User
from app.models.help_request import HelpRequest
from app.models.chat_message import ChatMessage

client = TestClient(app)

def mock_get_current_user_1():
    return {"sub": "1", "role": "needy"}

def mock_get_current_user_2():
    return {"sub": "2", "role": "volunteer"}

def mock_get_current_user_3():
    return {"sub": "3", "role": "volunteer"}

@pytest.fixture
def mock_session():
    with patch("app.routes.chat.Session") as MockSession:
        session_instance = MockSession.return_value.__enter__.return_value
        yield session_instance

def test_upload_audio_success(mock_session):
    app.dependency_overrides[get_current_user] = mock_get_current_user_1
    
    mock_user = User(id=1, is_active=True)
    mock_session.get.return_value = mock_user

    audio_file = io.BytesIO(b"fake audio content")
    audio_file.name = "test.m4a"

    with patch("app.routes.chat.os.makedirs"), patch("builtins.open", new_callable=MagicMock):
        response = client.post(
            "/chat/upload-audio",
            files={"file": ("test.m4a", audio_file, "audio/mp4")}
        )

    assert response.status_code == 200
    assert response.json()["status"] == "success"
    assert "audio_url" in response.json()
    
    app.dependency_overrides.clear()

def test_upload_audio_invalid_extension(mock_session):
    app.dependency_overrides[get_current_user] = mock_get_current_user_1
    
    mock_user = User(id=1, is_active=True)
    mock_session.get.return_value = mock_user

    audio_file = io.BytesIO(b"fake script content")
    audio_file.name = "test.sh"

    response = client.post(
        "/chat/upload-audio",
        files={"file": ("test.sh", audio_file, "application/x-sh")}
    )

    assert response.status_code == 400
    assert "نوع الملف غير مدعوم" in response.json()["detail"]
    
    app.dependency_overrides.clear()

def test_get_chat_history_authorized(mock_session):
    app.dependency_overrides[get_current_user] = mock_get_current_user_1
    
    mock_request = HelpRequest(id=1, individual_id=1, volunteer_id=2)
    # Side effect to handle multiple get calls (HelpRequest, then User for sender)
    def mock_get(model, id):
        if model == HelpRequest:
            return mock_request if id == 1 else None
        elif model == User:
            return User(id=id, name=f"User{id}")
        return None
        
    mock_session.get.side_effect = mock_get
    
    mock_msg = ChatMessage(id=10, request_id=1, sender_id=1, receiver_id=2, message="Hello", timestamp="2023-10-10T10:10:10", is_read=False)
    
    mock_exec = MagicMock()
    mock_exec.all.return_value = [mock_msg]
    mock_session.exec.return_value = mock_exec

    response = client.get("/chat/history/1")

    assert response.status_code == 200
    data = response.json()
    assert isinstance(data, list)
    assert len(data) == 1
    assert data[0]["message"] == "Hello"
    assert data[0]["sender_name"] == "User1"
    
    app.dependency_overrides.clear()

def test_get_chat_history_unauthorized(mock_session):
    app.dependency_overrides[get_current_user] = mock_get_current_user_3
    
    mock_request = HelpRequest(id=1, individual_id=1, volunteer_id=2)
    mock_session.get.return_value = mock_request
    
    response = client.get("/chat/history/1")

    assert response.status_code == 403
    assert "غير مصرح لك بعرض هذه المحادثة" in response.json()["detail"]
    
    app.dependency_overrides.clear()

@patch("app.services.notification.manager.send_personal_message")
def test_send_message_success(mock_send_message, mock_session):
    app.dependency_overrides[get_current_user] = mock_get_current_user_1
    
    mock_user = User(id=1, is_active=True)
    mock_request = HelpRequest(id=1, individual_id=1, volunteer_id=2)
    
    def mock_get(model, id):
        if model == User:
            return mock_user
        elif model == HelpRequest:
            return mock_request
        return None
        
    mock_session.get.side_effect = mock_get
    
    response = client.post(
        "/chat/send",
        data={
            "request_id": 1,
            "receiver_id": 2,
            "message": "Hello volunteer!"
        }
    )
    
    assert response.status_code == 200
    assert response.json()["status"] == "success"
    assert "message_id" in response.json()
    assert mock_send_message.called
    
    app.dependency_overrides.clear()
