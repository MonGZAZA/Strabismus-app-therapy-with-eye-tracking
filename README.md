<div align="center">
  <img src="doctor-portal/public/logo.svg" alt="VisionAlign" width="88" />
  <h1>VisionAlign</h1>
  <p><strong>A Platform for Diagnosis and Therapy of Strabismus using Eye-Tracking and Remote Monitoring System for Patients and Doctors</strong></p>
</div>

---

Strabismus happens when the two eyes don't align on the same target—turning horizontally (**X-axis**: *Esotropia* / *Exotropia*) or vertically (**Y-axis**: *Hypertropia* / *Hypotropia*). Traditional vision therapy (pencil push-ups, smooth pursuit, and saccadic drills) works, but practicing alone at home gets repetitive quickly, and doctors rarely have any objective way to check adherence or gaze accuracy between hospital visits.

**VisionAlign** turns those clinical exercises into guided iPhone/iPad eye-tracking drills and short games for patients (**`appeye/`** — iOS / Xcode), paired with a live clinician web dashboard (**`doctor-portal/`**) for remote follow-up and messaging.

<table>
  <tr>
    <td align="center" width="33%">
      <img src="docs/screenshots/strabismus-esotropia.jpg" alt="Esotropia" width="240" />
      <br />
      <strong>Esotropia</strong>
      <br />
      <sub>Eye turns inward (X-axis)</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/screenshots/strabismus-exotropia.jpg" alt="Exotropia" width="240" />
      <br />
      <strong>Exotropia</strong>
      <br />
      <sub>Eye turns outward (X-axis)</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/screenshots/strabismus-hypertropia.jpg" alt="Hypertropia" width="240" />
      <br />
      <strong>Hypertropia</strong>
      <br />
      <sub>Eye turns upward (Y-axis)</sub>
    </td>
  </tr>
</table>

---

## Screenshots

### Patient iOS App (`appeye/`)

<table>
  <tr>
    <td align="center" width="33%">
      <img src="docs/screenshots/app-start.png" alt="VisionAlign Launch Screen" width="230" />
      <br />
      <sub><strong>Launch Screen</strong></sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/screenshots/app-onboarding.png" alt="Strabismus Intake and Severity Slider" width="230" />
      <br />
      <sub><strong>Intake &amp; PD Severity</strong></sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/screenshots/app-home.png" alt="Patient Home Hub" width="230" />
      <br />
      <sub><strong>Home Hub</strong></sub>
    </td>
  </tr>
</table>

### Doctor Portal (`doctor-portal/`)

<table>
  <tr>
    <td align="center" width="50%">
      <img src="docs/screenshots/web-patients.png" alt="Doctor Portal Patient Roster" />
      <br />
      <sub><strong>Patient Roster</strong> — condition tags, severity pills, and overall progression</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/screenshots/web-dashboard.png" alt="Doctor Portal Patient Dashboard" />
      <br />
      <sub><strong>Patient Dashboard</strong> — daily goal donut, accuracy trends, attempt log, and live notes</sub>
    </td>
  </tr>
</table>

---

## System Architecture

```text
  Patient's Mode (appeye/ · iOS)             Doctor's Mode (doctor-portal/ · Web)
  ──────────────────────────────             ────────────────────────────────────
  • Onboarding (eye side, type, PD)          • Live patient roster & progression
  • 9-point EyeDID calibration               • Daily goal donut & KPIs
  • Gaze exercises & mini-games              • 7d / 30d / 90d accuracy chart
  • Offline Hive cache + cloud sync   ──▶    • Full attempt log (%, pts, time)
  • Doctor Notes inbox + haptics      ◀──    • Quick note sender + read status
```

All sync runs through three Cloud Firestore paths:

- `patients/{uid}` — profile (`eyeSide`, `kind`, `severity`, `pd`, `axisCode`), `dailyGoal`, `progression`, `lastSessionAt`
- `patients/{uid}/sessions/{sessionId}` — `exercise`, `status`, `endedAt`, `device`, `metricType`, `accuracy`, `score`, `durationSec` / `durationMin`
- `patients/{uid}/notes/{noteId}` — `text`, `sentAt`, `status` (`complete` -> `read`)

---

## Tech Stack

| Layer | Tools & Services | Used For |
| --- | --- | --- |
| **Mobile UI (iOS)** | Flutter (Dart) + Xcode | Patient iOS app (`appeye/`) |
| **Gaze Tracking** | EyeDID SDK (`eyedid_flutter`) | 9-point affine calibration and real-time gaze tracking in exercises & games |
| **Camera Screening** | Google ML Kit (`google_mlkit_face_detection`), `camera`, `screen_brightness` | Early front-camera Hirschberg flash screening prototype (`hirsche.dart`) |
| **Local Storage & Charts** | Hive (`hive`, `hive_flutter`), `fl_chart`, `percent_indicator` | Offline attempt history (`pencil`, `saccadic`, `pursuit`, `look`) & mobile progress charts |
| **Web Dashboard** | React 19, Vite (`rolldown-vite`), React Router | Clinician portal (`doctor-portal/`) |
| **Auth & Database** | Firebase Authentication (Email/Password), Cloud Firestore | Patient/doctor sign-in and live `onSnapshot` sync across mobile and web |

---

## Features

### Patient's Mode (`appeye/`)

- **Onboarding & Strabismus Intake:** Email/password auth, affected eye selection (`Left` / `Right`), strabismus type (`Esotropia`, `Exotropia`, `Hypertropia`, `Hypotropia`), `0–30 PD` severity slider, and an early front-camera Hirschberg check.
- **9-Point Gaze Calibration:** Computes a 2D affine matrix (`CalibrationData`) mapping raw EyeDID coordinates to screen coordinates.
- **Guided Therapy Drills:** Pencil push-ups, Smooth Pursuit, Saccadic tracking, and Directional Look holds—scored by gaze accuracy (`%`), cached offline in Hive, and synced to Firestore.
- **Eye-Tracked Mini-Games:** *Catch Me if you can* (scored pursuit), *Eye ninja* (timed saccade game), and *Light out* (timed target game).
- **Daily Goal & Doctor Notes:** Tracks a 3-sessions/day target synced with Firestore, displays per-exercise accuracy charts, and buzzes when a doctor sends a note (automatically marking it `read` when opened).

### Doctor's Mode (`doctor-portal/`)

- **Clinician Authentication:** Email/password Firebase login (`Login.jsx`).
- **Live Patient Roster:** Streams patients with condition tags, severity pills, and progression bars.
- **Real-Time Patient Dashboard:** Updates via Firestore `onSnapshot`—today's goal donut, peak/latest/average accuracy, 7d/30d/90d SVG accuracy chart, attempt history (handling `%`, `pts`, and `mm:ss` metrics), and a quick-note sender with delivery/`read` tracking.

---

## Setup

### Prerequisites

- **For `appeye/` (iOS App):**
  - **macOS** with **Xcode** installed (open `appeye/ios/Runner.xcworkspace` to configure Signing & Capabilities / your Apple Developer team)
  - **CocoaPods** (`cd appeye/ios && pod install` if needed)
  - **Flutter SDK** (`^3.6.1` Dart)
  - **Physical iPhone or iPad** with a front camera (the iOS Simulator does not support live camera eye tracking with EyeDID or Hirschberg screening)
- **For `doctor-portal/` (Web Dashboard):**
  - **Node.js 20+** and `npm`
- **Backend & SDK Accounts:**
  - **Firebase project** with **Authentication (Email/Password)** and **Cloud Firestore** enabled (plus at least one doctor account in Authentication -> Users)
  - **EyeDID license key** (for gaze tracking in `appeye`)

> **Environment configuration:** All credentials live in two gitignored files—`appeye/.env.json` (plus `appeye/ios/Runner/GoogleService-Info.plist`) and `doctor-portal/.env.local`. No source code edits are required.

### 1. Doctor Portal (`doctor-portal/`)

Copy `.env.example` to `doctor-portal/.env.local` and paste your Firebase Web `VITE_FB_*` values and sign in on the portal login page:

```bash
cd doctor-portal
cp .env.example .env.local
npm install
npm run dev
```

Lint and build:

```bash
npm run lint
npm run build
```

### 2. Patient iOS App (`appeye/` · Xcode + Flutter)

Copy `.env.example.json` to `appeye/.env.json`, paste your `EYEDID_LICENSE_KEY` (from EyeDID Console) and `FIREBASE_IOS_*` values from Firebase Console, and drop your downloaded `GoogleService-Info.plist` into `appeye/ios/Runner/`:

```bash
cd appeye
cp .env.example.json .env.json
# Place GoogleService-Info.plist at appeye/ios/Runner/GoogleService-Info.plist

flutter pub get
cd ios && pod install && cd ..
# Open ios/Runner.xcworkspace in Xcode once to select your signing team if deploying to a device

flutter run --dart-define-from-file=.env.json
```

Build iOS release, run analyzer, and run tests:

```bash
flutter build ios --dart-define-from-file=.env.json
flutter analyze
flutter test --dart-define-from-file=.env.json
```

---

## Notes & Limitations

- **iOS-first Firebase setup:** `appeye/lib/firebase_options.dart` currently targets iOS (`TargetPlatform.iOS`). Run `flutterfire configure` and extend `AppEnv` / `DefaultFirebaseOptions` if you want Android builds too.
- **Running without an EyeDID key:** If `EYEDID_LICENSE_KEY` is omitted, `appeye` still boots cleanly instead of crashing, while gaze tracking calls remain no-ops.
- **Hirschberg screen (`hirsche.dart`):** Works as an early camera flash + ML Kit prototype, not a calibrated clinical measurement tool.
- **Firestore Security Rules:** Before deploying for real patients, lock down `patients/{uid}/**` so each patient can only read/write their own `uid` and only verified clinician accounts (e.g., via custom auth claims) can read all patients and write `notes`.

---

## Team & Credits

- **Presented by:** Kirati Pothidang, Mananchaya Saengtubtim, and Pavinee Janroum
- **Advisor:** Manas Sitthishoktram
- **Institution:** Princess Chulabhorn Science High School Phetchaburi

---

## References

### Clinical & Vision Therapy

- American Academy of Ophthalmology (AAO) — *What Is Strabismus?*: <https://www.aao.org/eye-health/diseases/what-is-strabismus>
- Convergence Insufficiency Treatment Trial (CITT) Study Group (2008) — *Randomized Clinical Trial of Treatments for Symptomatic Convergence Insufficiency in Children*, *Archives of Ophthalmology*: <https://pubmed.ncbi.nlm.nih.gov/18852411/>

### Technical & SDKs

- EyeDID SDK for Flutter (`eyedid_flutter`): <https://pub.dev/packages/eyedid_flutter> · Docs: <https://docs.eyedid.ai>
- Google ML Kit Face Detection: <https://developers.google.com/ml-kit/vision/face-detection>
- Firebase Documentation (Authentication & Cloud Firestore): <https://firebase.google.com/docs>
- Flutter (<https://docs.flutter.dev>), React (<https://react.dev>), Vite (<https://vite.dev>)

---

> **Medical Disclaimer:** VisionAlign is an engineering/research therapy aid and prototype. It is not a certified medical device and does not replace diagnosis or supervision by an ophthalmologist or optometrist.

Before enabling the clinician portal, a Firebase administrator must grant each clinician the boolean `doctor` custom claim and set `doctorUid` on each assigned patient document using trusted admin tooling. Existing patients need assignments too. Refresh the clinician login after changing claims. Review the target project's existing Firestore rules and indexes before deploying the files in `appeye/`.
