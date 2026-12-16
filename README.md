# Sanad

Sanad (Arabic for "support") connects people with disabilities to volunteers. This repository has a mobile app, an API and a web dashboard for admins.

## Features
- Help requests that volunteers can accept and complete
- Chat with text and voice messages
- Screen for visually impaired users with spoken prompts and voice navigation
- Ratings, reports and push notifications
- Arabic and English
- Admin dashboard for users, verifications, reports and audit logs

## Tech stack
- Mobile: Flutter, Dart, Firebase Cloud Messaging, Google Maps
- API: FastAPI, SQLModel, PostgreSQL
- Admin dashboard: Next.js, TypeScript, Tailwind CSS
- Voice features use Google Cloud speech services

## How to run

### API (Docker)
1. Create `.env` in the root folder with `POSTGRES_USER`, `POSTGRES_PASSWORD` and `POSTGRES_DB`.
2. Copy `backend/.env.example` to `backend/.env`. Use the same database values in `DATABASE_URL`, and set `SECRET_KEY`, `SUPER_ADMIN_EMAIL` and `SUPER_ADMIN_PASSWORD`.
3. Start it:
```bash
docker compose up -d --build
```
API docs: http://localhost:8000/docs

### First admin account
1. Change the password in `backend/create_admin.py`.
2. Set `SUPER_ADMIN_EMAIL=admin@sanad.com` in `backend/.env`. Without this the account cannot open most admin pages.
3. Start the API, then run once:
```bash
docker compose exec backend python create_admin.py
```

### Mobile app
You need the Flutter SDK (Dart 3.11 or newer).
1. Copy `mobile_app/.env.example` to `mobile_app/assets/app_config.env` and fill in the values.
2. For maps on Android, add `MAPS_API_KEY=your_key` to `mobile_app/android/local.properties`.
3. Run:
```bash
cd mobile_app
flutter pub get
flutter run
```

### Admin dashboard
Create `admin_web_app/.env.local` with `BACKEND_API_URL=http://127.0.0.1:8000`, then:
```bash
cd admin_web_app
npm install
npm run dev
```
Open http://localhost:3000 and sign in with the admin account.

## Credits
Developed as part of a university project at Delta University. This project is for educational purposes.
