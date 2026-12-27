# ECMS Frontend (Flutter)

Cross-platform Flutter frontend for Android, iOS, Web, Windows, macOS, and Linux.

## Directory Guide
- `lib/`: Shared Flutter application code (models, services, state, theme, screens, widgets).
- `web/`: Web bootstrap configuration (`index.html`, `manifest.json`).
- `mobile/`: Android and iOS platform notes and native calling configuration guidance.
- `desktop/`: Windows, macOS, and Linux calling/VoIP configuration guidance.
- `assets/`: Static application assets.

## Prerequisites
- Flutter 3.22+ (tested with Flutter 3.50.3 / Dart 3.14.3)

## Setup & Run
First time on a machine where native platform runners aren't yet generated:
```bash
flutter create --platforms=android,ios,web,windows,macos,linux .
```
(This keeps `lib/` and `pubspec.yaml` intact.)

Install dependencies:
```bash
flutter pub get
```

Run Web on localhost port 3000:
```bash
flutter run -d chrome --web-port=3000 --dart-define=API_BASE_URL=http://localhost:8080/api/v1
```

Run Desktop (Windows example):
```bash
flutter run -d windows --dart-define=API_BASE_URL=http://localhost:8080/api/v1
```

Run on Mobile against a LAN-hosted backend:
```bash
flutter run --dart-define=API_BASE_URL=http://<YOUR_COMPUTER_LAN_IP>:8080/api/v1
```

> **Note:** On mobile devices, `localhost` refers to the phone itself. Always use your development computer's reachable LAN IP address (e.g., `192.168.1.42`).
