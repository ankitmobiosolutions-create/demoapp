# Flutter Task Manager

A fully structured Flutter application for Android, iOS and Web using Material 3.

## Features

- Add, edit and delete tasks
- Toggle completion and undo task deletion
- Filter tasks (all / active / completed)
- Completion progress dashboard
- Dark and light themes
- Offline on-device persistence via shared_preferences

## Requirements

- Flutter SDK with Dart 3.3 or later
- Android Studio + Android SDK for Android, or
- Xcode + CocoaPods on macOS for iOS, or
- Chrome for Flutter Web

## First-time local run (after merging the PR)

```bash
git clone https://github.com/ankitmobiosolutions-create/demoapp.git
cd demoapp
flutter pub get
flutter run
```

Select your preferred device when prompted. For web use `flutter run -d chrome`.

## After future changes

```bash
git pull origin main
flutter pub get
flutter run
```

The Android/iOS/Web platform projects are already included: **do not run `flutter create`**.

If Android has not been set up on your machine, complete `flutter doctor` recommendations and accept Android licenses if needed. For iOS, use Xcode and CocoaPods and configure signing when running on a physical iPhone.

## Optional local checks

```bash
flutter analyze
flutter test
```

## Project structure

- `lib/main.dart` — app UI, task logic and local persistence
- `android/` — Android Gradle project and wrapper
- `ios/` — iOS Xcode runner and CocoaPods configuration
- `web/` — Flutter Web entrypoint
- `test/widget_test.dart` — widget test source
- `AGENTS.md` — instructions for future coding agents

## Important

The source and platform files were committed directly to GitHub. No GitHub Actions workflow, Flutter execution, build or automated test has been performed; compilation and runtime success are **not verified**. All platforms may need SDK-specific adjustments on the first local run.
