# Flutter Task Manager

An offline Flutter task manager built with Material 3.

## Features

- Create, edit, complete, delete, and undo deletion of tasks
- Filter by all, active, and completed
- Completion progress indicator
- Optional task notes
- Dark and light theme toggle
- Locally saved tasks using `shared_preferences`
- No backend, sign-in, or cloud service required

## First-time local setup

This repository intentionally contains Dart application source only. Platform scaffolding (such as `android/`, `ios/`, `web/`) is not checked in. After cloning on a machine with Flutter installed, generate those standard files once:

```bash
git clone https://github.com/ankitmobiosolutions-create/demoapp.git
cd demoapp
flutter create --project-name demoapp .
flutter pub get
flutter run
```

For future changes after merging a pull request:

```bash
git pull origin main
flutter pub get
flutter run
```

Run tests locally if desired:

```bash
flutter test
```

## Important

No GitHub Actions workflows have been added. Code has not been built, run, or tested by the AI agent. The first local Flutter run requires the platform scaffolding generation step above.

## Main files

- `lib/main.dart` – UI, task management, and persistence
- `test/widget_test.dart` – optional local widget test
- `pubspec.yaml` – Flutter dependencies
- `AGENTS.md` – AI coding rules
