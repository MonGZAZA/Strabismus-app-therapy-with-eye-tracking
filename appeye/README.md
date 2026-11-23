# VisionAlign (`appeye`)

Flutter vision therapy mobile application for strabismus patients.

## Environment & Firebase Setup

All API keys and Dart Firebase options are centralized in `.env.json` (gitignored) and read via [lib/config/env.dart](lib/config/env.dart).

1. Create `.env.json` from the template:
   ```bash
   cp .env.example.json .env.json
   ```
2. Fill in your keys in `.env.json`:
   - `EYEDID_LICENSE_KEY`
   - `FIREBASE_IOS_API_KEY`
   - `FIREBASE_IOS_APP_ID`
   - `FIREBASE_MESSAGING_SENDER_ID`
   - `FIREBASE_PROJECT_ID`
   - `FIREBASE_STORAGE_BUCKET`
   - `FIREBASE_IOS_BUNDLE_ID`
3. For iOS native Firebase initialization, download your `GoogleService-Info.plist` from Firebase Console and place it at:
   ```text
   ios/Runner/GoogleService-Info.plist
   ```
   See [ios/Runner/GoogleService-Info.example.plist](ios/Runner/GoogleService-Info.example.plist) for the expected structure (real `.plist` files are gitignored).
4. Install dependencies and run/build with `--dart-define-from-file=.env.json`:
   ```bash
   flutter pub get
   flutter run --dart-define-from-file=.env.json
   flutter build ios --dart-define-from-file=.env.json
   ```
