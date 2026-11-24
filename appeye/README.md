# appeye

Flutter **iOS** patient app for VisionAlign — runs 9-point EyeDID gaze calibration, strabismus exercises (pencil push-ups, smooth pursuit, saccades, directional look holds), eye-tracked mini-games, offline Hive logging, and real-time sync with Firestore.

## Requirements

- **macOS** with **Xcode** (open `ios/Runner.xcworkspace` to set your Signing & Capabilities / Apple Developer team)
- **CocoaPods** (`cd ios && pod install`)
- **Flutter SDK** (`^3.6.1` Dart)
- **Physical iPhone or iPad** with a front camera (the iOS Simulator cannot run live EyeDID gaze tracking or camera-based Hirschberg screening)

## Setup

All keys live in `.env.json` (gitignored) and are read through [lib/config/env.dart](lib/config/env.dart).

1. Copy the template and fill in your EyeDID license key and Firebase iOS config:
   ```bash
   cp .env.example.json .env.json
   ```
2. Download your `GoogleService-Info.plist` from Firebase Console and place it at:
   ```text
   ios/Runner/GoogleService-Info.plist
   ```
   (See [ios/Runner/GoogleService-Info.example.plist](ios/Runner/GoogleService-Info.example.plist) for the expected keys.)
3. Install Dart & CocoaPods dependencies, then run on a connected iOS device:
   ```bash
   flutter pub get
   cd ios && pod install && cd ..
   flutter run --dart-define-from-file=.env.json
   ```

## Useful Commands

```bash
flutter build ios --dart-define-from-file=.env.json
flutter analyze
flutter test --dart-define-from-file=.env.json
```

> Note: `firebase_options.dart` currently targets iOS only. If you want Android support, run `flutterfire configure` and extend `AppEnv` / `DefaultFirebaseOptions`.
