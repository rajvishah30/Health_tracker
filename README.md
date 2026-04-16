# Flutter Health Tracker App (Firebase Firestore)

This project contains a beginner-friendly Flutter Health Tracker app with:
- Dashboard with calendar
- Water tracker
- Steps tracker
- Meals tracker
- Firestore backend using date-based documents

## 1) Create a Firebase project

1. Open Firebase Console: https://console.firebase.google.com
2. Click **Create a project**.
3. Enter a project name, for example: `health-tracker-app`.
4. Continue and complete project creation.

## 2) Add your Flutter Android app to Firebase

1. In Firebase project, click **Add app** and choose **Android**.
2. For Android package name, use your Flutter app package (example: `com.example.health_tracker_app`).
3. App nickname is optional.
4. Click **Register app**.

## 3) Download and place google-services.json

1. Download the `google-services.json` file from Firebase.
2. Place it inside your Flutter Android app module folder:

`android/app/google-services.json`

## 4) Enable Firestore Database

1. In Firebase Console, open **Build > Firestore Database**.
2. Click **Create database**.
3. Choose **Start in test mode** (beginner friendly for now).
4. Select a Firestore location and create.

## 5) Install required Flutter packages

Dependencies are already in [pubspec.yaml](pubspec.yaml):
- firebase_core
- cloud_firestore
- table_calendar

Run:

```bash
flutter pub get
```

## 6) Initialize Firebase in main.dart

Initialization is done in [lib/main.dart](lib/main.dart) before `runApp`:

- `WidgetsFlutterBinding.ensureInitialized();`
- `await Firebase.initializeApp();`

## 7) Run project after setup

If this folder does not have platform files yet, generate them first:

```bash
flutter create .
```

Then run:

```bash
flutter pub get
flutter run
```

## Android Gradle configuration for Firebase (Kotlin DSL)

This project uses Gradle Kotlin DSL (`.kts`), so plugin setup is done in these files.

### android/settings.gradle.kts

Inside `plugins {}`:

```kotlin
id("com.google.gms.google-services") version "4.4.2" apply false
```

### android/app/build.gradle.kts

Inside `plugins {}`:

```kotlin
id("com.google.gms.google-services")
```

## Firestore structure used by this app

Collection: `health_data`

Document ID: `YYYY-MM-DD` (example: `2026-04-15`)

Fields:
- `water` (number)
- `steps` (number)
- `breakfast` (boolean)
- `lunch` (boolean)
- `dinner` (boolean)

Example document:

```json
{
  "water": 5,
  "steps": 6400,
  "breakfast": true,
  "lunch": false,
  "dinner": true
}
```

## Project structure

- [pubspec.yaml](pubspec.yaml)
- [lib/main.dart](lib/main.dart)
- [lib/models/health_data.dart](lib/models/health_data.dart)
- [lib/services/firestore_service.dart](lib/services/firestore_service.dart)
- [lib/widgets/summary_card.dart](lib/widgets/summary_card.dart)
- [lib/pages/dashboard_page.dart](lib/pages/dashboard_page.dart)
- [lib/pages/water_tracker_page.dart](lib/pages/water_tracker_page.dart)
- [lib/pages/steps_tracker_page.dart](lib/pages/steps_tracker_page.dart)
- [lib/pages/meals_tracker_page.dart](lib/pages/meals_tracker_page.dart)

## Notes for beginners

- The selected date on Dashboard controls which Firestore document is read and updated.
- Water, steps, and meals pages save directly to the same document for the selected date.
- Dashboard cards auto-update because they listen to Firestore in real time.
- On startup, [lib/main.dart](lib/main.dart) writes/updates `health_data/connect_test` to quickly verify Firestore connectivity.
