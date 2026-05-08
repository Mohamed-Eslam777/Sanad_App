# Sanad — AI-Powered Accessibility Platform

Sanad is an AI-powered platform designed to connect people with disabilities to volunteers. It includes a FastAPI backend (Python) and a Flutter mobile app (Dart).

---

## 🎯 Project Overview

**Sanad** (Arabic: سند - meaning "support") is an assistive technology platform that bridges the gap between:
- **People with disabilities** seeking assistance
- **Volunteers** willing to help

### Key Features:
- ✅ User registration with role selection (needy/volunteer)
- ✅ Secure authentication with password hashing
- ✅ Document upload (ID card, selfie)
- ✅ Admin panel for user management
- ✅ Beautiful Arabic UI with custom animations

---

## Tech Stack

### Backend:
- **FastAPI** - Modern Python web framework
- **SQLModel** - SQL database ORM
- **SQLite** - Lightweight database
- **Passlib** - Password hashing with bcrypt
- **Uvicorn** - ASGI server

### Mobile App:
- **Flutter** - Cross-platform mobile framework
- **Dart** - Programming language
- **Google Fonts** - Arabic typography
- **Lottie** - Animations
- **Image Picker** - Photo selection

---

## How to Run

### Prerequisites:
- Python 3.11+
- Flutter 3.11+
- Git

### Installation (Windows-friendly)

```powershell
# 1) Backend (FastAPI) — run in Terminal A
cd backend
python -m venv venv
.\venv\Scripts\Activate.ps1
pip install -r requirements.txt
Copy-Item .env.example .env
uvicorn main:app --host 127.0.0.1 --port 8000 --reload
# API docs: http://127.0.0.1:8000/docs

# 2) Mobile App (Flutter) — run in Terminal B
cd ..\mobile_app
flutter pub get
Copy-Item .env.example .\assets\app_config.env
flutter run
```

---

## 🔐 Security Features

### ✅ Implemented:
- **Password Hashing**: Bcrypt with salt (12 rounds)
- **Environment Variables**: Secrets not in source code
- **Email Uniqueness**: Prevents duplicate accounts
- **Unique File Names**: UUID-based file naming
- **Error Handling**: Graceful failure handling

### 🔄 Recommended (Next Steps):
- JWT authentication tokens
- HTTPS enforcement
- Rate limiting
- File type validation
- Request timeouts

**📖 Security Details**: See [docs/security_guide.md](docs/security_guide.md)

---

## Project Structure

```
Sanad_Project-main/
├── backend/
│   ├── main.py              # FastAPI application
│   ├── security.py          # Password hashing utilities
│   ├── requirements.txt     # Python dependencies
│   ├── .env.example         # Environment template
│   └── uploads/             # User uploaded files
│
├── mobile_app/
│   ├── lib/
│   │   ├── main.dart        # App entry point
│   │   ├── config/          # Configuration
│   │   │   ├── app_config.dart
│   │   │   └── api_constants.dart
│   │   ├── home_screen.dart
│   │   ├── login_screen.dart
│   │   ├── register_screen.dart
│   │   ├── admin_screen.dart
│   │   └── wave_loader.dart
│   ├── assets/
│   │   └── animations/
│   ├── .env                 # Environment variables (not in Git)
│   ├── .env.example         # Environment template
│   └── pubspec.yaml         # Flutter dependencies
│
└── docs/
    ├── setup_guide.md        # Setup & local run instructions
    ├── security_guide.md     # Security implementation notes
    ├── websockets_guide.md   # WebSocket notes
    └── changelog.md          # Notable changes
```

---

## 🎨 User Interface

### Home Screen:
- Animated logo (Lottie)
- Login button
- Register button
- Secret admin access (tap logo 5 times)

### Registration Flow:
- **Page 1**: Personal info (name, age, gender, phone)
- **Page 2**: Account credentials (email, password)
- **Page 3**: Role selection (needy/volunteer) + disability type
- **Page 4**: Document upload (ID card, selfie)

### Admin Panel:
- View all registered users
- Filter by role (needy/volunteer)
- View user details and documents
- Refresh user list

---

## 🔧 Configuration

### Backend (.env):
```env
DATABASE_URL=sqlite:///sanad.db
SECRET_KEY=your-secret-key
ALLOWED_ORIGINS=http://localhost:3000
HOST=0.0.0.0
PORT=8000
```

### Mobile App (.env):
```env
API_BASE_URL=http://127.0.0.1:8000
ADMIN_PASSWORD=Aa@dmin779017
APP_NAME=Sanad
APP_VERSION=1.0.0
```

**⚠️ Important**: Change default passwords before production!

---

## 🧪 Testing

### Test Password Hashing:
```bash
# Register a user, then check database
cd backend
sqlite3 sanad.db
SELECT email, password FROM user;
# Should see hashed password starting with $2b$
```

### Test Admin Access:
1. Open app
2. Tap logo 5 times
3. Enter password from `.env`
4. Should access admin panel

---

## 📊 API Endpoints

### Authentication:
- `POST /register/` - Register new user
- `POST /login/` - User login

### Admin:
- `GET /admin/users` - Get all users

### Static Files:
- `GET /uploads/{filename}` - Access uploaded files

**📖 API Documentation**: Run server and visit `http://localhost:8000/docs`

---

## 🐛 Troubleshooting

### Backend Issues:

**"No module named 'passlib'"**
```bash
pip install passlib[bcrypt]
```

**"UNIQUE constraint failed: user.email"**
- Email already registered (expected behavior)

### Mobile App Issues:

**"Unable to load asset: .env"**
```bash
flutter clean
flutter pub get
flutter run
```

**"Connection refused"**
- Ensure backend is running on port 8000
- Check `API_BASE_URL` in `.env`

**📖 More Solutions**: See [docs/setup_guide.md](docs/setup_guide.md)

---

## 📚 Documentation

| Document | Description |
|----------|-------------|
| [docs/setup_guide.md](docs/setup_guide.md) | Get started in 5 minutes |
| [docs/security_guide.md](docs/security_guide.md) | Detailed security implementation |
| [docs/websockets_guide.md](docs/websockets_guide.md) | WebSocket notes |
| [docs/changelog.md](docs/changelog.md) | Notable changes |

---

## 🎓 Learning Resources

### Concepts Covered:
- Full-stack development
- RESTful API design
- Password hashing (bcrypt)
- Environment variables
- Mobile app development
- Database design
- File uploads
- Form validation

### Technologies Used:
- Python/FastAPI
- Flutter/Dart
- SQLite
- HTTP/REST
- JSON
- Git

---

## 🔒 Security Best Practices

### ✅ Do:
- Use environment variables for secrets
- Hash passwords with bcrypt
- Validate all user inputs
- Use HTTPS in production
- Keep dependencies updated
- Regular security audits

### ❌ Don't:
- Store passwords in plain text
- Hardcode credentials
- Commit `.env` files
- Use HTTP in production
- Trust client-side validation only
- Ignore security warnings

---

## 🚀 Deployment

### Backend (Production):
1. Use PostgreSQL instead of SQLite
2. Enable HTTPS
3. Configure proper CORS
4. Set up environment variables
5. Use production ASGI server (Gunicorn + Uvicorn)
6. Implement rate limiting
7. Set up logging and monitoring

### Mobile App (Production):
1. Update `.env` with production API URL
2. Change admin password
3. Build release APK:
   ```bash
   flutter build apk --release
   ```
4. Test on real devices
5. Submit to app stores

---

## 🤝 Contributing

This is an educational project. Contributions are welcome!

### Areas for Improvement:
- JWT authentication
- Unit tests
- Integration tests
- API documentation
- UI/UX enhancements
- Accessibility features
- Internationalization

---

## 📝 License

This project is for educational purposes.

---

## 👥 Team

Developed as part of a university project at Delta University.

---

## 📞 Support

For issues or questions:
1. Check [docs/setup_guide.md](docs/setup_guide.md)
2. Review [docs/security_guide.md](docs/security_guide.md)
3. Check API documentation at `/docs`

---

## 🎉 Acknowledgments

- FastAPI for the excellent framework
- Flutter team for cross-platform development
- Passlib for password hashing
- All open-source contributors

---

## 📈 Project Status

✅ **Completed**:
- User registration and login
- Password hashing
- Admin panel
- Document upload
- Environment variables

🔄 **In Progress**:
- JWT authentication
- HTTPS support
- Rate limiting

📋 **Planned**:
- User profiles
- Messaging system
- Matching algorithm
- Push notifications

---

**Made with ❤️ for accessibility and inclusion**
