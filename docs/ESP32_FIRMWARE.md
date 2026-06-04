# ThermoWatch — ESP32 Firmware Guide

## Hardware Requirements

| Component | Specification |
|---|---|
| Microcontroller | ESP32 (any variant) |
| Temperature Sensor | DS18B20, DHT22, MLX90614, or analog NTC |
| Power | 3.7V LiPo battery + TP4056 charger |

---

## BLE Configuration

The Flutter app looks for these UUIDs by default:

```
Service UUID:        4fafc201-1fb5-459e-8fcc-c5c9c331914b
Characteristic UUID: beb5483e-36e1-4688-b7f5-ea07361b26a8
```

> **Note:** If your ESP32 uses different UUIDs, update `AppConstants.esp32ServiceUuid` and `AppConstants.temperatureCharUuid` in `lib/core/constants/app_constants.dart`. The app also has a **fallback mode** that subscribes to ANY notifiable characteristic if the configured UUIDs are not found.

---

## Data Format (pick one)

The app supports **5 formats** automatically. Use whichever matches your sensor library:

### Format 1 — JSON (recommended)
```json
{"temperature": 36.7}
```

### Format 2 — JSON with timestamp
```json
{"temperature": 36.7, "timestamp": 1710000000}
```

### Format 3 — Plain string
```
36.7
```

### Format 4 — Raw 4-byte IEEE 754 float (little-endian)
```c
float temp = 36.7;
pCharacteristic->setValue((uint8_t*)&temp, 4);
```

### Format 5 — 2-byte fixed point (value × 100)
```c
uint16_t raw = (uint16_t)(temperature * 100);  // 36.7 → 3670
pCharacteristic->setValue((uint8_t*)&raw, 2);
```

---

## Complete Arduino Sketch (JSON format + Buzzer)

```cpp
#include <BLEDevice.h>
#include <BLEServer.h>
#include <BLEUtils.h>
#include <BLE2902.h>
#include <OneWire.h>
#include <DallasTemperature.h>

// ── BLE UUIDs (must match AppConstants in Flutter) ────────────
#define SERVICE_UUID        "4fafc201-1fb5-459e-8fcc-c5c9c331914b"
#define CHARACTERISTIC_UUID "beb5483e-36e1-4688-b7f5-ea07361b26a8"
#define COMMAND_CHAR_UUID   "beb5483e-36e1-4688-b7f5-ea07361b26a9"

// ── Pins ──────────────────────────────────────────────────────
#define ONE_WIRE_BUS  4    // DS18B20 data pin
#define BUZZER_PIN    5    // Buzzer pin (active HIGH)

OneWire oneWire(ONE_WIRE_BUS);
DallasTemperature sensors(&oneWire);

BLEServer*         pServer          = nullptr;
BLECharacteristic* pTempChar        = nullptr;
BLECharacteristic* pCommandChar     = nullptr;
bool               deviceConnected  = false;
bool               oldConnected     = false;

// ── Command callback — called when Flutter writes a command ───
class CommandCallbacks : public BLECharacteristicCallbacks {
  void onWrite(BLECharacteristic* pChar) override {
    std::string cmd = pChar->getValue();
    Serial.printf("[CMD] Received: %s\n", cmd.c_str());

    if (cmd == "BUZZ_ON") {
      digitalWrite(BUZZER_PIN, HIGH);
      Serial.println("[BUZZER] ON");
    } else if (cmd == "BUZZ_OFF") {
      digitalWrite(BUZZER_PIN, LOW);
      Serial.println("[BUZZER] OFF");
    }
  }
};

// ── Connection callbacks ──────────────────────────────────────
class ServerCallbacks : public BLEServerCallbacks {
  void onConnect(BLEServer* pServer) override {
    deviceConnected = true;
    Serial.println("[BLE] Client connected");
  }
  void onDisconnect(BLEServer* pServer) override {
    deviceConnected = false;
    digitalWrite(BUZZER_PIN, LOW); // safety — silence on disconnect
    Serial.println("[BLE] Client disconnected");
  }
};

void setup() {
  Serial.begin(115200);
  pinMode(BUZZER_PIN, OUTPUT);
  digitalWrite(BUZZER_PIN, LOW);
  sensors.begin();

  // ── BLE Setup ─────────────────────────────────────────────
  BLEDevice::init("ThermoWatch");
  pServer = BLEDevice::createServer();
  pServer->setCallbacks(new ServerCallbacks());

  BLEService* pService = pServer->createService(SERVICE_UUID);

  // Temperature characteristic (notify + read)
  pTempChar = pService->createCharacteristic(
    CHARACTERISTIC_UUID,
    BLECharacteristic::PROPERTY_READ |
    BLECharacteristic::PROPERTY_NOTIFY
  );
  pTempChar->addDescriptor(new BLE2902());

  // Command characteristic (write — receives BUZZ_ON / BUZZ_OFF)
  pCommandChar = pService->createCharacteristic(
    COMMAND_CHAR_UUID,
    BLECharacteristic::PROPERTY_WRITE |
    BLECharacteristic::PROPERTY_WRITE_NR
  );
  pCommandChar->setCallbacks(new CommandCallbacks());

  pService->start();

  BLEAdvertising* pAdv = BLEDevice::getAdvertising();
  pAdv->addServiceUUID(SERVICE_UUID);
  pAdv->setScanResponse(true);
  pAdv->setMinPreferred(0x06);
  BLEDevice::startAdvertising();

  Serial.println("[BLE] Advertising: ThermoWatch");
}

void loop() {
  if (deviceConnected) {
    sensors.requestTemperatures();
    float temperature = sensors.getTempCByIndex(0);

    if (temperature == DEVICE_DISCONNECTED_C) {
      delay(1000);
      return;
    }

    // Send temperature JSON
    char payload[64];
    snprintf(payload, sizeof(payload),
      "{\"temperature\":%.2f}",
      temperature
    );
    pTempChar->setValue(payload);
    pTempChar->notify();

    Serial.printf("[TEMP] Sent: %s\n", payload);
    delay(1000);
  }

  // Reconnect advertising
  if (!deviceConnected && oldConnected) {
    delay(500);
    pServer->startAdvertising();
    oldConnected = false;
  }
  if (deviceConnected && !oldConnected) {
    oldConnected = true;
  }
}
```

---

## Arduino Libraries Required

Install via Arduino Library Manager:
- **BLE** — built into ESP32 Arduino core
- **DallasTemperature** by Miles Burton
- **OneWire** by Paul Stoffregen

---

## Wiring (DS18B20)

```
DS18B20 VCC  → ESP32 3.3V
DS18B20 GND  → ESP32 GND
DS18B20 DATA → ESP32 GPIO4 (+ 4.7kΩ pull-up to 3.3V)
```

---

## Troubleshooting BLE Connection

| Symptom | Cause | Fix |
|---|---|---|
| Device found but data not received | Wrong UUID | Use fallback mode or update `AppConstants` |
| Data received but not parsed | Wrong format | Check logcat for `[BLE] Decoded string` |
| Connection drops immediately | MTU negotiation fail | Add `pServer->setMTU(517)` in setup() |
| Temperature shows 85°C | DS18B20 not connected | Check wiring, add pull-up resistor |
| No device found in scan | Not advertising | Check ESP32 serial monitor |

---

## Debug Logs

Enable logcat filtering in Android Studio or use:
```bash
adb logcat | grep -E "\[BLE\]|\[BLE Cubit\]"
```

You will see:
```
[BLE] Found 3 services:
[BLE]   Service: 4fafc201-1fb5-459e-8fcc-c5c9c331914b
[BLE]     Char: beb5483e-36e1-4688-b7f5-ea07361b26a8 | notify=true | read=true
[BLE] Subscribed to: beb5483e-36e1-4688-b7f5-ea07361b26a8
[BLE] Raw data received: [123, 34, 116, ...]
[BLE] Decoded string: "{"temperature":36.70,"timestamp":1234}"
[BLE] Parsed temperature: 36.7°C
[BLE Cubit] Temperature received: 36.7°C, userId: abc123
[BLE Cubit] Uploaded to Firestore ✓
```
