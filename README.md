# VisionAlign

At-home strabismus therapy is tedious to keep up with, and doctors usually have no way to tell whether a patient actually practiced between clinic visits—or how steady their gaze was.

**VisionAlign** is a two-part system built around phone-based eye tracking:

- **`appeye/`** — Flutter patient app with guided eye-tracking exercises, eye-controlled mini-games, offline logging, and doctor notes.
- **`doctor-portal/`** — React clinician web dashboard showing live adherence, accuracy trends, attempt logs, and a note box that pings the patient's phone.

---

## How It Fits Together

```text
  Patient Phone (appeye)                     Doctor Browser (doctor-portal)
  ──────────────────────                     ──────────────────────────────
  • Onboarding (eye side, type, PD)          • Patient roster + progression
  • 9-point EyeDID calibration               • Daily goal donut & KPIs
  • Gaze exercises & mini-games              • 7d / 30d / 90d accuracy chart
  • Offline Hive cache + cloud sync   ──▶    • Full attempt log (%, pts, time)
  • Doctor Notes inbox + haptics      ◀──    • Quick note sender + read status
```

All data flows through three Cloud Firestore paths:

- `patients/{uid}` — profile (`eyeSide`, `kind`, `severity`, `pd`, `axisCode`), `dailyGoal`, `progression`, `lastSessionAt`
- `patients/{uid}/sessions/{sessionId}` — `exercise`, `status`, `endedAt`, `device`, `metricType`, `accuracy`, `score`, `durationSec` / `durationMin`
- `patients/{uid}/notes/{noteId}` — `text`, `sentAt`, `status` (`complete` -> `read`)

---

## What It Uses

| Layer | Tools & Services | Used For |
| --- | --- | --- |
| **Mobile UI** | Flutter (Dart) | Patient app (`appeye/`) |
| **Gaze Tracking** | EyeDID SDK (`eyedid_flutter`) | 9-point affine calibration, real-time gaze tracking in exercises & games |
| **Camera Screening** | Google ML Kit (`google_mlkit_face_detection`), `camera`, `screen_brightness` | Early front-camera Hirschberg flash screening prototype (`hirsche.dart`) |
| **Local Storage & Charts** | Hive (`hive`, `hive_flutter`), `fl_chart`, `percent_indicator` | Offline attempt history (`pencil`, `saccadic`, `pursuit`, `look`) & mobile progress charts |
| **Web Dashboard** | React 19, Vite (`rolldown-vite`), React Router | Clinician portal (`doctor-portal/`) |
| **Auth & Database** | Firebase Authentication (Email/Password), Cloud Firestore | Patient/doctor sign-in and live `onSnapshot` sync across mobile and web |

---

## Features

### `appeye/` (Patient App)

- **Onboarding & Intake:** Email/password auth, affected eye (`Left` / `Right`), strabismus type (`Esotropia`, `Exotropia`, `Hypertropia`, `Hypotropia`), `0–30 PD` severity slider, and an early front-camera Hirschberg check.
- **9-Point Calibration:** Maps raw EyeDID gaze coordinates to screen coordinates via an affine matrix (`CalibrationData`).
- **Guided Exercises:** Pencil push-ups, Smooth Pursuit, Saccadic tracking, and Directional Look holds—scored by gaze accuracy (`%`).
- **Eye-Tracked Mini-Games:** *Catch Me if you can* (scored pursuit), *Eye ninja* (timed saccade game), and *Light out* (timed target game).
- **Daily Goal & Notes:** Tracks a 3-sessions/day goal synced with Firestore, displays per-exercise accuracy graphs, and buzzes when a doctor sends a new note (automatically marking it `read` when opened).

### `doctor-portal/` (Clinician Web App)

- **Doctor Login:** Email/password Firebase sign-in (`Login.jsx`).
- **Patient List:** Real-time roster with condition tags, severity pills, and overall therapy progression.
- **Live Patient Dashboard:** Updates automatically via Firestore `onSnapshot`—today's goal donut, peak/last/average accuracy, 7d/30d/90d SVG accuracy chart, full attempt history (handling accuracy `%`, game `pts`, and `mm:ss` durations), and a quick-note sender with delivery/`read` tracking.

---

## Where to Put Your Keys

You never need to edit source files to plug in keys—every secret/config goes into gitignored local files. Copy the committed templates and replace the placeholder values:

| What you need | Where to get it | Where to put it (replace placeholders) | Template to copy |
| --- | --- | --- | --- |
| **EyeDID License Key** | EyeDID Developer Console -> License Key | `appeye/.env.json` -> `EYEDID_LICENSE_KEY` | `appeye/.env.example.json` |
| **Firebase iOS Config (Dart)** | Firebase Console -> Project Settings -> iOS App | `appeye/.env.json` -> `FIREBASE_IOS_API_KEY`, `FIREBASE_IOS_APP_ID`, `FIREBASE_MESSAGING_SENDER_ID`, `FIREBASE_PROJECT_ID`, `FIREBASE_STORAGE_BUCKET`, `FIREBASE_IOS_BUNDLE_ID` | `appeye/.env.example.json` |
| **Firebase iOS Native Plist** | Firebase Console -> Project Settings -> Download `GoogleService-Info.plist` | Drop file directly at `appeye/ios/Runner/GoogleService-Info.plist` | `appeye/ios/Runner/GoogleService-Info.example.plist` |
| **Firebase Web Config** | Firebase Console -> Project Settings -> Web App | `doctor-portal/.env.local` -> `VITE_FB_API_KEY`, `VITE_FB_AUTH_DOMAIN`, `VITE_FB_PROJECT_ID`, `VITE_FB_BUCKET`, `VITE_FB_SENDER_ID`, `VITE_FB_APP_ID` (optional `VITE_FB_MEASUREMENT_ID`) | `doctor-portal/.env.example` |
| **Doctor Account** | Firebase Console -> Authentication -> Users -> Add user | Log in with that email/password in the browser (or optionally set `VITE_DOCTOR_EMAIL` & `VITE_DOCTOR_PASSWORD` in `doctor-portal/.env.local` for auto-login during `npm run dev` only) | `doctor-portal/.env.example` |

> **How they are loaded:** `appeye/lib/config/env.dart` reads `appeye/.env.json` via `--dart-define-from-file=.env.json`. `doctor-portal/src/firebase.js` reads `doctor-portal/.env.local` via `import.meta.env`.

---

## Getting Started

### Prerequisites

- **Firebase project** with **Authentication (Email/Password)** and **Cloud Firestore** enabled (plus one doctor user created in Authentication -> Users)
- **EyeDID license key** (for gaze tracking in `appeye`)
- **Flutter SDK** (`^3.6.1` Dart) + Xcode (for iOS builds)
- **Node.js 20+** and `npm`

### 1. Run the Doctor Portal

```bash
cd doctor-portal
cp .env.example .env.local
# Open .env.local and replace the VITE_FB_* placeholders with your Firebase Web config
npm install
npm run dev
```

Lint and build:

```bash
npm run lint
npm run build
```

### 2. Run the Patient App

```bash
cd appeye
cp .env.example.json .env.json
# Open .env.json and replace EYEDID_LICENSE_KEY and FIREBASE_IOS_* values
# Also place your downloaded GoogleService-Info.plist at appeye/ios/Runner/GoogleService-Info.plist
flutter pub get
flutter run --dart-define-from-file=.env.json
```

Analyzer and tests:

```bash
flutter analyze
flutter test --dart-define-from-file=.env.json
```

---

## Good to Know

- **iOS-first Firebase config:** `appeye/lib/firebase_options.dart` currently targets iOS (`TargetPlatform.iOS`). If you want Android builds too, run `flutterfire configure` and extend `AppEnv` / `DefaultFirebaseOptions`.
- **Running without an EyeDID key:** If `EYEDID_LICENSE_KEY` is omitted, `appeye` still boots cleanly instead of crashing, while gaze tracking calls remain no-ops.
- **Hirschberg screen (`hirsche.dart`):** Works as an experimental camera flash + ML Kit prototype, not a calibrated clinical measurement tool.
- **Firestore Security Rules:** Before using with real patients, restrict `patients/{uid}/**` so each patient can only read/write their own `uid` and only authenticated doctor accounts (e.g., via custom claims) can read all patients and write `notes`.

---

> **Medical Disclaimer:** VisionAlign is an engineering/research therapy aid and prototype. It is not a certified medical device and does not replace diagnosis or supervision by an ophthalmologist or optometrist.
