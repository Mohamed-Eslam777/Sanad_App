# --- Content from QUICK_START.md ---

# Quick Start Guide - Project Sanad

## 🚀 Get Started in 5 Minutes

### Backend (Terminal 1)

```bash
# 1. Navigate to backend
cd Sanad_Project-main/backend

# 2. Create virtual environment
python -m venv venv

# 3. Activate virtual environment
# Windows:
venv\Scripts\activate
# Mac/Linux:
source venv/bin/activate

# 4. Install dependencies
pip install -r requirements.txt

# 5. Delete old database (IMPORTANT!)
# Windows:
del sanad.db
# Mac/Linux:
rm sanad.db

# 6. Run server
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

**✅ Backend is ready when you see**: `Uvicorn running on http://0.0.0.0:8000`

---

### Mobile App (Terminal 2)

```bash
# 1. Navigate to mobile app
cd Sanad_Project-main/mobile_app

# 2. Install dependencies
flutter pub get

# 3. Run app
flutter run
```

**✅ App is ready when you see**: The Sanad home screen

---

## 🔐 Default Credentials

**Admin Panel Access**:
- Tap the logo 5 times on home screen
- Password: `Aa@dmin779017`

**Change it**: Edit `mobile_app/.env` file

---

## 🧪 Test the Security Features

### Test Password Hashing:

1. Register a new user in the app
2. Check the database:
   ```bash
   cd backend
   sqlite3 sanad.db
   SELECT email, password FROM user;
   .quit
   ```
3. Password should be hashed (starts with `$2b$`)

### Test Login:

1. Login with the user you created
2. Should work correctly
3. Try wrong password - should fail

---

## 📁 Project Structure

```
Sanad_Project-main/
├── backend/
│   ├── main.py              # Main API server
│   ├── security.py          # Password hashing (NEW)
│   ├── requirements.txt     # Python dependencies (NEW)
│   └── sanad.db            # SQLite database (auto-created)
│
└── mobile_app/
    ├── lib/
    │   ├── main.dart        # App entry point (UPDATED)
    │   ├── home_screen.dart # Home screen (UPDATED)
    │   ├── login_screen.dart
    │   ├── register_screen.dart
    │   ├── admin_screen.dart
    │   └── config/          # Configuration (NEW)
    │       ├── app_config.dart
    │       └── api_constants.dart
    ├── .env                 # Environment variables (NEW)
    ├── .env.example         # Template (NEW)
    └── pubspec.yaml         # Flutter dependencies (UPDATED)
```

---

## 🔧 Common Commands

### Backend:

```bash
# Start server
uvicorn main:app --reload

# View database
sqlite3 sanad.db
SELECT * FROM user;

# Install new package
pip install package_name
pip freeze > requirements.txt
```

### Mobile App:

```bash
# Run app
flutter run

# Clean build
flutter clean
flutter pub get

# Build APK
flutter build apk
```

---

## ⚠️ Important Notes

1. **Delete old database**: The old database has plain text passwords
2. **Change admin password**: Edit `.env` file before production
3. **Never commit `.env`**: Already in `.gitignore`
4. **Use HTTPS in production**: Current setup uses HTTP (dev only)

---

## 🆘 Quick Troubleshooting

| Problem | Solution |
|---------|----------|
| Backend won't start | Install dependencies: `pip install -r requirements.txt` |
| "No module named 'security'" | Make sure `security.py` exists in backend folder |
| App can't connect to backend | Check backend is running on port 8000 |
| Admin password not working | Check `.env` file, restart app |
| "Unable to load asset: .env" | Run `flutter clean && flutter pub get` |

---

## 📖 Full Documentation

- **Security Details**: See `SECURITY_SETUP_GUIDE.md`
- **Technical Audit**: See the audit report you received

---

## ✅ Success Checklist

- [ ] Backend running on port 8000
- [ ] Mobile app running on emulator/device
- [ ] Can register new user
- [ ] Can login with registered user
- [ ] Password is hashed in database
- [ ] Admin panel accessible with password from `.env`

---

**Need Help?** Check `SECURITY_SETUP_GUIDE.md` for detailed explanations.


# --- Content from SETUP_COMMANDS.md ---

# Setup & Testing Commands

## 🔧 Backend Setup

### 1. Delete Old Database (Required - Schema Validation Added)
```bash
cd Sanad_Project-main/backend
rm sanad.db
```

### 2. Start Backend Server
```bash
python main.py
```

The server will:
- Create new database with all tables
- Apply phone validation
- Start on http://127.0.0.1:8000

## 📱 Flutter Setup

### 1. Get Dependencies
```bash
cd Sanad_Project-main/mobile_app
flutter pub get
```

### 2. Clean Build (Recommended)
```bash
flutter clean
flutter pub get
```

### 3. Run App
```bash
# For Android
flutter run

# For iOS
flutter run -d ios

# For specific device
flutter devices  # List devices
flutter run -d <device-id>
```

## 🧪 Testing Checklist

### Test Phone Validation:
```bash
# Try these phone numbers in registration:
# ❌ Invalid: 123456789 (too short)
# ❌ Invalid: 0201234567890 (too long)
# ❌ Invalid: 03012345678 (doesn't start with 01)
# ✅ Valid: 01012345678
# ✅ Valid: 01112345678
# ✅ Valid: 01212345678
# ✅ Valid: 01512345678
```

### Test Rating System:
1. Register as Individual (needy)
2. Register as Volunteer
3. Individual: Create help request
4. Volunteer: Accept request
5. Individual: Confirm volunteer
6. Individual: Complete request
7. Rating dialog should appear
8. Submit rating with stars and comment
9. Check admin dashboard for rating

### Test Phone Call:
1. View request with volunteer/individual info
2. Tap "اتصال" button
3. Phone dialer should open with number

### Test Profile Update:
1. Login as any user
2. Open side drawer (hamburger menu)
3. Tap "الإعدادات والملف الشخصي"
4. Update phone, password, or picture
5. Tap "حفظ التغييرات"
6. Should show success message

### Test Admin Dashboard:
1. Login with admin credentials
2. View statistics dashboard
3. Switch between tabs:
   - المتطوعون (Volunteers)
   - المحتاجون (Individuals)
4. View user details
5. Ban a user
6. Logout and try to login as banned user
7. Should see ban screen

## 🐛 Troubleshooting

### Backend Issues:
```bash
# If port 8000 is busy
lsof -ti:8000 | xargs kill -9  # Mac/Linux
netstat -ano | findstr :8000   # Windows (find PID)
taskkill /PID <PID> /F         # Windows (kill process)

# If database is locked
rm sanad.db
python main.py
```

### Flutter Issues:
```bash
# If build fails
flutter clean
flutter pub get
flutter run

# If hot reload doesn't work
# Press 'R' in terminal for hot restart
# Or stop and run again

# Clear app data on device
# Settings > Apps > mobile_app > Clear Data
```

### Phone Call Not Working:
```bash
# Rebuild app after manifest changes
flutter clean
flutter run

# For Android: Check AndroidManifest.xml has phone intents
# For iOS: Check Info.plist has LSApplicationQueriesSchemes
```

## 📦 Dependencies Check

### Backend:
```bash
pip list | grep -E "fastapi|sqlmodel|bcrypt|python-multipart"
```

Should show:
- fastapi
- sqlmodel
- bcrypt
- python-multipart

### Flutter:
```bash
flutter pub deps | grep -E "http|google_fonts|url_launcher|image_picker"
```

Should show:
- http
- google_fonts
- url_launcher
- image_picker

## 🔄 Reset Everything

### Complete Reset:
```bash
# Backend
cd Sanad_Project-main/backend
rm sanad.db
rm -rf uploads/*
python main.py

# Flutter
cd Sanad_Project-main/mobile_app
flutter clean
flutter pub get
flutter run
```

## ✅ Success Indicators

### Backend Running:
```
INFO:     Uvicorn running on http://127.0.0.1:8000
INFO:     Application startup complete.
```

### Flutter Running:
```
✓ Built build/app/outputs/flutter-apk/app-debug.apk
Launching lib/main.dart on <device> in debug mode...
```

### Database Created:
```bash
ls backend/sanad.db  # Should exist
```

### Uploads Directory:
```bash
ls backend/uploads/  # Should exist
```

## 🎯 Quick Test Flow

```bash
# Terminal 1: Start Backend
cd Sanad_Project-main/backend
rm sanad.db
python main.py

# Terminal 2: Run Flutter
cd Sanad_Project-main/mobile_app
flutter run

# Then test in app:
# 1. Register with phone: 01012345678
# 2. Login
# 3. Open drawer > Profile Settings
# 4. Update phone to: 01112345678
# 5. Success!
```

## 📝 Notes

- Always delete `sanad.db` when schema changes
- Phone validation is strict: 11 digits, starts with 01
- Profile updates require re-navigation to see changes
- Admin can ban/unban any user type
- Banned users see ban screen immediately on login


