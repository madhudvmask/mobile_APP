# Arkavathi Connect

Civic & residents community platform for **Arkavathi Layout (BDA, North Bengaluru)** — Flutter app, Node.js + SQLite API, and Committee Admin dashboard.

## Project layout

```
mobile_APP/
├── arkavathi-block7-app/       # Flutter mobile / web app
└── arkavathi-block7-backend/   # Express API + Admin portal + built web PWA
```

| Piece | URL (local) |
| --- | --- |
| Admin dashboard | http://localhost:4100/admin |
| Resident web app (PWA) | http://localhost:4100/app/ |
| API health | http://localhost:4100/api/health |
| Flutter debug (Chrome) | `flutter run -d chrome` (e.g. http://localhost:5173) |

Default API port: **4100** (app and backend already match).

## Prerequisites

- **Node.js** 20+ (tested with 24)
- **Flutter** 3.50+ / Dart 3.14+
- Chrome, Edge, or Windows desktop for Flutter targets

## 1. Backend + Admin dashboard

```powershell
cd arkavathi-block7-backend
npm install
```

### Environment

Copy the example env file if you do not already have one:

```powershell
copy .env.example .env
```

Local `.env` (already gitignored) should look like:

```env
PORT=4100
NODE_ENV=development
JWT_SECRET=arkavathi-block7-local-dev-jwt-secret-change-me-before-prod
```

The server loads `.env` automatically via `src/loadEnv.js` (no `dotenv` package required).

Start the API:

```powershell
npm start
# or, with auto-reload:
npm run dev
```

Then open:

- **Dashboard:** http://localhost:4100/admin  
- **Web app:** http://localhost:4100/app/

### Local admin login (seed data)

- Username: `admin`
- Password: `admin123`

Rotate these before any production deploy.

## 2. Flutter app

```powershell
cd arkavathi-block7-app
flutter pub get
flutter run -d chrome
# or:
flutter run -d windows
# Android emulator uses 10.0.2.2:4100 automatically
```

Override the API base URL when needed:

```powershell
flutter run -d chrome --dart-define=API_URL=http://192.168.1.10:4100/api
```

## 3. Firebase / push notifications (optional)

In-app notifications work without Firebase. Lock-screen FCM push needs real project keys:

| File | Where to get it |
| --- | --- |
| `arkavathi-block7-backend/firebase-service-account.json` | Firebase Console → Project settings → Service accounts → Generate new private key |
| `arkavathi-block7-app/android/app/google-services.json` | Add Android app `com.arkavathiconnect.app` → download config |

Templates (do not use as real credentials):

- `arkavathi-block7-backend/firebase-service-account.example.json`
- `arkavathi-block7-app/android/app/google-services.example.json`

Both real secret files are gitignored. After dropping them in place, restart the backend; Android builds pick up `google-services.json` automatically when present.

You can also point the backend at a key file via `.env`:

```env
FIREBASE_SERVICE_ACCOUNT_PATH=./firebase-service-account.json
```

## Production notes

- Set `NODE_ENV=production`, a strong `JWT_SECRET` (32+ chars), and `ALLOWED_ORIGINS`.
- Do not ship seed passwords or demo data.
- Serve over HTTPS; point the app at your API with `--dart-define=API_URL=https://<domain>/api`.
- See `arkavathi-block7-app/docs/ARCHITECT-PROGRESS-REPORT.md` for full readiness checklist.

## Quick smoke check

1. `npm start` in `arkavathi-block7-backend` → http://localhost:4100/api/health returns `{"ok":true,...}`
2. Open http://localhost:4100/admin and sign in
3. `flutter run -d chrome` in `arkavathi-block7-app` and sign in as a resident
