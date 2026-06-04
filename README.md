# ThermoWatch 🌡️

**Continuous Body Temperature Monitoring** — Flutter + ESP32 BLE + Firebase

[![Flutter](https://img.shields.io/badge/Flutter-3.x-blue)](https://flutter.dev)
[![Firebase](https://img.shields.io/badge/Firebase-Auth%20%7C%20Firestore%20%7C%20FCM-orange)](https://firebase.google.com)
[![BLE](https://img.shields.io/badge/BLE-ESP32-green)](https://www.espressif.com)

---

## Overview

ThermoWatch is a production-ready Flutter application for continuous body temperature monitoring using an ESP32 wearable device connected via Bluetooth Low Energy (BLE). Temperature data is synced to Firebase Firestore, classified by Cloud Functions, and surfaced through real-time health alerts.

## Features

| Feature | Status |
|---|---|
| BLE device scanning & connection | ✅ |
| Real-time temperature display | ✅ |
| Background monitoring (Foreground Service) | ✅ |
| Firebase Authentication (Email/Password) | ✅ |
| Firestore sync + offline cache | ✅ |
| Cloud Functions temperature classification | ✅ |
| FCM push notifications | ✅ |
| Temperature history with charts | ✅ |
| Analytics dashboard (pie + bar chart) | ✅ |
| Dark / Light / System theme | ✅ |
| Indonesian & English localization | ✅ |
| Auto-reconnect on disconnect | ✅ |

## Architecture

Clean Architecture with BLoC/Cubit state management.

```
Presentation → Domain → Data
     ↕              ↕
  BLoC/Cubit   Repository Interface
                     ↕
              Firebase / BLE
```

See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) for detailed design decisions.

## Project Structure

```
lib/
├── core/
│   ├── constants/      # AppColors, AppConstants
│   ├── di/             # InjectionContainer
│   ├── errors/         # Failure types
│   ├── l10n/           # Indonesian + English strings, AppLocalizations
│   ├── services/       # BackgroundService, NotificationService, PermissionService
│   ├── theme/          # AppTheme (light + dark)
│   └── utils/          # TemperatureUtils, DateUtils
├── data/
│   ├── models/         # Firestore model classes
│   └── repositories/   # Firebase + BLE implementations
├── domain/
│   ├── entities/       # Pure Dart entities
│   └── repositories/   # Abstract interfaces
└── presentation/
    ├── blocs/          # Cubits (auth, ble, home, history, notifications, theme, settings)
    ├── pages/          # Screens (splash, terms, auth, home, history, devices, notifications, profile)
    └── widgets/        # Reusable components (TwCard, TwButton, TwStatusBadge, etc.)

functions/
└── src/index.ts        # Cloud Functions (classify, notify, stats)
```

## Setup

### Prerequisites

- Flutter SDK ≥ 3.5.0
- Firebase CLI: `npm install -g firebase-tools`
- FlutterFire CLI: `dart pub global activate flutterfire_cli`

### 1. Firebase Project

```bash
firebase login
flutterfire configure --project=thermo-watch-70c37
```

### 2. Enable Firebase Services

In [Firebase Console](https://console.firebase.google.com/project/thermo-watch-70c37):
- Authentication → Sign-in method → Enable **Email/Password**
- Firestore → Create database (Production mode)
- Cloud Messaging → (already enabled)

### 3. Deploy Rules & Functions

```bash
firebase deploy --only firestore:rules,firestore:indexes
cd functions && npm install && cd ..
firebase deploy --only functions
```

### 4. Run the App

```bash
flutter pub get
flutter run
```

## ESP32 BLE Packet Format

The ESP32 device should advertise the following service and send JSON packets on the characteristic:

```
Service UUID:        4fafc201-1fb5-459e-8fcc-c5c9c331914b
Characteristic UUID: beb5483e-36e1-4688-b7f5-ea07361b26a8
```

Packet format (UTF-8 JSON):
```json
{ "temperature": 36.7, "timestamp": 1710000000 }
```

Valid range: **20.0°C – 50.0°C**. Out-of-range values are silently discarded.

## Temperature Classification

Classification is performed **only** in Cloud Functions:

| Range | Status |
|---|---|
| < 35.0°C | Hypothermia |
| 35.0 – 37.5°C | Normal |
| > 37.5°C | Fever |

## Android Permissions

| Permission | Reason |
|---|---|
| `BLUETOOTH_SCAN` | BLE device discovery |
| `BLUETOOTH_CONNECT` | BLE communication |
| `ACCESS_FINE_LOCATION` | Android BLE scanning requirement |
| `POST_NOTIFICATIONS` | Health alert notifications |
| `FOREGROUND_SERVICE` | Background temperature monitoring |
| `WAKE_LOCK` | Continuous monitoring |
| `INTERNET` | Firebase synchronization |

## Localization

| Language | Code | File |
|---|---|---|
| Indonesian | `id` | `lib/core/l10n/app_id.dart` |
| English | `en` | `lib/core/l10n/app_en.dart` |

Change language at runtime from **Profile → Language**.

## License

Private — ThermoWatch Healthcare Application
