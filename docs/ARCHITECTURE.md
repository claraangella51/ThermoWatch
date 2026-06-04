# ThermoWatch — Architecture & Design Decisions

## 1. Clean Architecture

```
lib/
├── core/           # Shared: constants, theme, l10n, DI, errors, services
├── domain/         # Pure Dart: entities, repository interfaces, use cases
├── data/           # Firebase/BLE implementations, models
└── presentation/   # Flutter: BLoC cubits, pages, widgets
```

**Data flow:**
```
UI (Widget) → BLoC/Cubit → Repository Interface → Repository Impl → Firebase/BLE
```

No BLoC directly touches Firebase. No Widget directly touches data. All dependencies point inward.

---

## 2. Why BLE Instead of Wi-Fi

| Factor | BLE | Wi-Fi |
|---|---|---|
| Power | ~0.01W (BLE 5.0) | ~1W active |
| Range | 10–100m | 50–100m |
| Pairing | Simple (no credentials) | Requires SSID/password |
| Latency | ~15ms | ~1ms |
| Wearable fit | ✅ Ideal | ❌ Too power-hungry |

**Verdict:** BLE is the correct choice for a body-worn sensor. Wi-Fi would drain a coin cell in hours; BLE can sustain weeks of monitoring.

**Trade-off:** BLE requires Location permission on Android (OS requirement for scanning), which may concern users. We mitigate this with a clear rationale dialog.

---

## 3. Why Firestore Instead of SQLite

| Factor | Firestore | SQLite |
|---|---|---|
| Offline support | ✅ Automatic cache | ✅ Always offline |
| Real-time sync | ✅ Streams | ❌ Manual polling |
| Multi-device | ✅ Built-in | ❌ No sync |
| Security rules | ✅ Server-enforced | ❌ Client-side only |
| Scalability | ✅ Auto-scales | ❌ Limited by device |
| Cost | Pay-per-use | Free |

**Verdict:** Firestore is correct for a healthcare app that needs:
- Real-time temperature stream visible on home screen
- Data accessible from multiple devices
- Server-enforced security rules
- Cloud backup of medical readings

**Trade-off:** Firestore requires internet for new writes. The app implements offline-first via Firestore's automatic local cache — reads and queued writes work offline and sync when connectivity returns.

---

## 4. Why Cloud Functions for Temperature Classification

Temperature thresholds (35°C / 37.5°C) are defined **only** in Cloud Functions, never in Flutter.

**Reasons:**
1. **Tamper-resistance:** A user cannot manipulate the Flutter app to change their fever classification.
2. **Consistency:** All clients (iOS, Android, web) use the same logic.
3. **Auditability:** Classification logic is versioned and deployable without an app update.
4. **Security:** Firebase rules enforce that `status` is write-only by the server (admin SDK bypasses rules).

**Trade-off:** Classification requires an internet round-trip (~200ms). The `status` field starts as `'pending'` and the UI gracefully handles this transient state.

---

## 5. Why Foreground Service for Background Monitoring

Android aggressively kills background processes to save battery. To maintain BLE connection and upload temperature data while the app is minimized:

- **Foreground Service** (`flutter_foreground_task`): Keeps the process alive with a persistent notification. Android allows this indefinitely but requires user-visible notification ("ThermoWatch is monitoring temperature").
- **WorkManager** (`workmanager`): Used for periodic Firestore sync (15-minute minimum interval). Battery-friendly but not real-time.

**Battery impact:**
- Foreground service + BLE: ~15–25 mA additional drain
- A 3000 mAh phone battery lasts ~48–80 hours under continuous monitoring
- Users can disable background monitoring in Settings to preserve battery

---

## 6. Why Firebase Authentication

| Factor | Firebase Auth | Custom JWT | Anonymous |
|---|---|---|---|
| Implementation effort | Low | High | None |
| Security | ✅ Google-managed | Varies | ❌ |
| Social login future | ✅ Easy to add | Complex | N/A |
| Firestore integration | ✅ Native UID | Manual | N/A |
| Medical data requirement | ✅ Identity required | ✅ | ❌ No anonymous medical data |

**No anonymous data allowed:** Medical readings must be linked to a verified identity. Firebase Auth Email/Password provides this with minimal friction and strong security.

---

## 7. State Management — BLoC/Cubit

Cubits (simplified BLoC) are used for all state management:

| Cubit | Responsibility |
|---|---|
| `AuthCubit` | Firebase auth stream, login, register, logout |
| `BleCubit` | BLE scan, connect, reconnect, temperature stream |
| `HomeCubit` | Real-time latest temperature from Firestore |
| `HistoryCubit` | History pagination, search, filter, analytics |
| `NotificationsCubit` | Firestore notification stream, read/delete |
| `ThemeCubit` | Light/Dark/System theme, persisted |
| `SettingsCubit` | Language, background monitoring, notifications |

---

## 8. Localization

Supports **Indonesian (id)** and **English (en)** via a custom `AppLocalizations` class.

Access pattern:
```dart
// In any widget with BuildContext:
context.tr('fever')  // → 'Demam' (id) or 'Fever' (en)
context.loc.t('temperature_history')  // → 'Riwayat Suhu' (id)
```

Language is persisted in `SharedPreferences` and changes the entire app locale reactively via `BlocBuilder<SettingsCubit>` wrapping `MaterialApp`.

---

## 9. Security

- All Firestore reads/writes require Firebase Authentication
- Users can only access their own `userId` documents (enforced server-side)
- Temperature classification only done in Cloud Functions (tamper-proof)
- BLE payload validated: temperature must be 20–50°C (client + Cloud Function)
- No anonymous medical data allowed
- Session tokens managed by Firebase SDK (secure storage)
