# VisionAlign

Strabismus vision therapy platform consisting of a Flutter patient mobile app (`appeye`) and a React clinician web dashboard (`doctor-portal`) backed by Firebase Authentication and Cloud Firestore.

## Repository Structure

```text
visionalign/
├── appeye/          # Flutter patient app (eye-tracking exercises, calibration, local Hive cache, Firestore sync)
└── doctor-portal/   # React + Vite clinician web dashboard (real-time patient metrics, session history, doctor notes)
```

## Shared Firebase Firestore Data Model

- `patients/{uid}` — patient profile and aggregate status (`name`, `firstName`, `lastName`, `email`, `dob`, `eyeSide`, `kind`, `severity`, `pd`, `axisCode`, `dailyGoal`, `progression`, `lastSessionAt`, `createdAt`, `updatedAt`)
- `patients/{uid}/sessions/{sessionId}` — completed therapy or game attempts (`exercise`, `status`, `endedAt`, `device`, `metricType`, `accuracy`, `score`, `durationSec`, `durationMin`)
- `patients/{uid}/notes/{noteId}` — clinician-to-patient notes (`text`, `sentAt`, `status`: `"sent" | "complete" | "read" | "failure"`)

---

## Quick Start

### 1. Clinician Web Portal (`doctor-portal/`)

```bash
cd doctor-portal
cp .env.example .env.local
# Edit .env.local with your Firebase Web App keys (see doctor-portal/README.md)
npm install
npm run dev
```

Build and lint:

```bash
npm run lint
npm run build
```

### 2. Patient Mobile App (`appeye/`)

```bash
cd appeye
cp .env.example.json .env.json
# Edit .env.json with your EyeDID license key and Firebase iOS config
# Also place your downloaded GoogleService-Info.plist at appeye/ios/Runner/GoogleService-Info.plist
flutter pub get
flutter run --dart-define-from-file=.env.json
```

Run analyzer and tests:

```bash
flutter analyze
flutter test --dart-define-from-file=.env.json
```

---

## Security & Secret Management

- **No committed secrets:** `.env.local`, `.env.json`, `GoogleService-Info.plist`, `google-services.json`, keystores (`.jks`, `.keystore`), and private keys (`.p12`, `.pem`) are excluded via `.gitignore`. Only sanitized `.env.example`, `.env.example.json`, and `GoogleService-Info.example.plist` templates are committed.
- **Clinician authentication:** `doctor-portal` requires explicit Firebase email/password login via `Login.jsx` in production builds. Optional `VITE_DOCTOR_EMAIL` / `VITE_DOCTOR_PASSWORD` auto-login is strictly gated to `import.meta.env.DEV`.
- **Patient authentication:** `appeye` authenticates patients via Firebase Auth (`Selfinfo`) and does not auto-create anonymous accounts on startup.
- **Firestore Security Rules (recommended):** Restrict read/write access on `patients/{uid}/**` so patients can only read/write their own document tree (`request.auth.uid == uid`), while authenticated clinician accounts (identified via Firebase custom claims such as `request.auth.token.doctor == true`) can read patient dashboards/sessions and write `notes`.
