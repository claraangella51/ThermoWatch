/*
  ThermoWatch ESP32-C3 Firmware
  - ESP32-C3 Super Mini
  - MLX90614 (I2C) object temperature sensor
  - SSD1306 128x64 OLED (I2C)
  - Active buzzer on GPIO4
  - BLE service and characteristics

  BLE Service UUID: 12345678-1234-1234-1234-123456789abc
  Temperature Characteristic UUID (READ | NOTIFY): abcdefab-1234-5678-1234-abcdefabcdef
  Command Characteristic UUID (WRITE): fedcba98-7654-3210-fedc-ba9876543210

  JSON payload sent via NOTIFY every second:
    {"temperature": 36.7}

  Notes:
  - ESP32 must NOT classify the temperature (no fever logic onboard).
  - Flutter / Cloud Functions perform classification and alerts.

  Libraries required:
  - NimBLE-Arduino
  - Adafruit GFX
  - Adafruit SSD1306
  - Adafruit MLX90614

  I2C pins (as requested): SDA = GPIO 8, SCL = GPIO 9
  OLED address: 0x3C
  MLX90614 address: 0x5A
  Buzzer pin: GPIO 4
*/

#include <Arduino.h>
#include <Wire.h>
#include <Adafruit_MLX90614.h>
#include <Adafruit_GFX.h>
#include <Adafruit_SSD1306.h>
#include <NimBLEDevice.h>

// Hardware configuration
#define I2C_SDA 8
#define I2C_SCL 9
#define OLED_ADDR 0x3C
#define MLX90614_ADDR 0x5A
#define BUZZER_PIN 4

// Display configuration
#define SCREEN_WIDTH 128
#define SCREEN_HEIGHT 64

// BLE UUIDs
static const char* SERVICE_UUID        = "12345678-1234-1234-1234-123456789abc";
static const char* TEMP_CHAR_UUID      = "abcdefab-1234-5678-1234-abcdefabcdef";
static const char* COMMAND_CHAR_UUID   = "fedcba98-7654-3210-fedc-ba9876543210";

// Globals
Adafruit_SSD1306 display(SCREEN_WIDTH, SCREEN_HEIGHT, &Wire, -1);
Adafruit_MLX90614 mlx = Adafruit_MLX90614();

NimBLEServer* pServer = nullptr;
NimBLECharacteristic* pTempCharacteristic = nullptr;
NimBLECharacteristic* pCmdCharacteristic = nullptr;

volatile bool deviceConnected = false;
String latestJson = "{}";
float latestTemp = NAN;
unsigned long lastReadMs = 0;

bool displayOk = false;
bool sensorOk = false;

// Forward declarations
void updateDisplay();
void readSensorAndNotify();
void handleCommand(const std::string &cmd);

// ========================
// Buzzer controller class
// ========================
class BuzzerController {
public:
  BuzzerController(uint8_t pin) : _pin(pin) {
    pinMode(_pin, OUTPUT);
    digitalWrite(_pin, LOW);
  }
  void on() {
    digitalWrite(_pin, HIGH);
    Serial.println("Buzzer: ON");
  }
  void off() {
    digitalWrite(_pin, LOW);
    Serial.println("Buzzer: OFF");
  }
private:
  uint8_t _pin;
};

BuzzerController buzzer(BUZZER_PIN);

// ========================
// BLE callbacks
// ========================
class ServerCallbacks : public NimBLEServerCallbacks {
  void onConnect(NimBLEServer* pServer) {
    (void)pServer;
    deviceConnected = true;
    Serial.println("BLE: Central connected");
    updateDisplay();
  }
  void onDisconnect(NimBLEServer* pServer) {
    (void)pServer;
    deviceConnected = false;
    Serial.println("BLE: Central disconnected - restarting advertising");
    // Restart advertising so centrals can reconnect
    NimBLEDevice::startAdvertising();
    updateDisplay();
  }
};

class CommandCallbacks : public NimBLECharacteristicCallbacks {
  void onWrite(NimBLECharacteristic* pCharacteristic) {
    std::string rx = pCharacteristic->getValue();
    if(rx.size() == 0) return;
    Serial.print("BLE WRITE received: ");
    Serial.println(rx.c_str());
    handleCommand(rx);
  }
};

// ========================
// Setup BLE server and service
// ========================
void setupBLE() {
  NimBLEDevice::init("ThermoWatch");
  NimBLEDevice::setPower(ESP_PWR_LVL_P9); // max power for better range (tweak as needed)

  pServer = NimBLEDevice::createServer();
  pServer->setCallbacks(new ServerCallbacks());

  NimBLEService* pService = pServer->createService(SERVICE_UUID);

  // Temperature char (READ | NOTIFY)
  pTempCharacteristic = pService->createCharacteristic(
    TEMP_CHAR_UUID,
    NIMBLE_PROPERTY::READ | NIMBLE_PROPERTY::NOTIFY
  );
  // Start with empty value
  pTempCharacteristic->setValue(latestJson.c_str());

  // Command char (WRITE)
  pCmdCharacteristic = pService->createCharacteristic(
    COMMAND_CHAR_UUID,
    NIMBLE_PROPERTY::WRITE
  );
  pCmdCharacteristic->setCallbacks(new CommandCallbacks());

  pService->start();

  NimBLEAdvertising* pAdvertising = NimBLEDevice::getAdvertising();
  pAdvertising->addServiceUUID(SERVICE_UUID);
  // Newer NimBLE versions use setScanResponseData; omit explicit scan response
  // to keep compatibility across library versions.
  pAdvertising->start();

  Serial.println("BLE: Advertising started");
}

// ========================
// Sensor + display + notify loop
// ========================
void readSensorAndNotify() {
  float temp = NAN;
  // try reading sensor; Adafruit library provides readObjectTempC()
  temp = mlx.readObjectTempC();

  if(!isnan(temp)) {
    // Keep sensor validation aligned with the app and Cloud Functions.
    if(temp < 20.0 || temp > 50.0) {
      Serial.print("Sensor reading out of validation range: ");
      Serial.println(temp);
      return; // skip sending invalid readings
    }

    latestTemp = temp;
    char buf[64];
    // Format JSON with one decimal place
    snprintf(buf, sizeof(buf), "{\"temperature\": %.1f}", latestTemp);
    latestJson = String(buf);

    Serial.print("Sensor valid: ");
    Serial.println(latestJson);

    // Update BLE characteristic value for read requests
    if(pTempCharacteristic) {
      pTempCharacteristic->setValue(latestJson.c_str());
      // Notify if central connected
      if(deviceConnected) {
        pTempCharacteristic->notify(true);
      }
    }

    // Update the display
    updateDisplay();
  } else {
    Serial.println("Sensor read failed (NaN)");
  }
}

// ========================
// Display drawing
// ========================
void updateDisplay() {
  if(!displayOk) return;

  display.clearDisplay();

  // Rounded border
  display.drawRoundRect(0, 0, SCREEN_WIDTH, SCREEN_HEIGHT, 8, SSD1306_WHITE);

  // Title
  display.setTextColor(SSD1306_WHITE);
  display.setTextSize(1);
  display.setCursor(8, 6);
  display.print("ThermoWatch");

  // BLE status right side
  display.setTextSize(1);
  display.setCursor(SCREEN_WIDTH - 70, 6);
  if(deviceConnected) display.print("BLE");
  else display.print("---");

  // Large temperature in center
  display.setTextSize(3);
  int16_t tx = 8;
  int16_t ty = 18;
  display.setCursor(tx, ty);
  if(!isnan(latestTemp)) {
    // Print with one decimal and a degree symbol (approx)
    char tbuf[16];
    snprintf(tbuf, sizeof(tbuf), "%.1f", latestTemp);
    display.print(tbuf);
    display.print("\"C"); // using "C as degrees and C; adjust if you want a proper degree symbol
  } else {
    display.print("--.-C");
  }

  // Body Temperature label
  display.setTextSize(1);
  display.setCursor(8, SCREEN_HEIGHT - 12);
  display.print("Body Temperature");

  display.display();
}

// ========================
// Command handling
// ========================
void handleCommand(const std::string &cmdRaw) {
  // Trim whitespace and convert to uppercase for robustness
  std::string cmd = cmdRaw;
  // trim
  auto l = cmd.find_first_not_of(" \t\n\r");
  if(l != std::string::npos) cmd = cmd.substr(l);
  auto r = cmd.find_last_not_of(" \t\n\r");
  if(r != std::string::npos) cmd = cmd.substr(0, r+1);

  // Convert to uppercase
  for(auto &c : cmd) c = toupper(c);

  Serial.print("Parsed command: ");
  Serial.println(cmd.c_str());

  if(cmd == "BUZZER_ON") {
    buzzer.on();
  } else if(cmd == "BUZZER_OFF") {
    buzzer.off();
  } else {
    Serial.println("Unknown command received");
  }
}

// ========================
// Setup and main loop
// ========================
void setup() {
  Serial.begin(115200);
  delay(100);
  Serial.println("ThermoWatch starting...");

  // Initialize I2C with explicit pins
  Wire.begin(I2C_SDA, I2C_SCL);
  Serial.printf("I2C initialized on SDA=%d SCL=%d\n", I2C_SDA, I2C_SCL);

  // Initialize display
  if(!display.begin(SSD1306_SWITCHCAPVCC, OLED_ADDR)) {
    Serial.println("SSD1306 allocation failed");
    displayOk = false;
  } else {
    displayOk = true;
    display.clearDisplay();
    display.setTextColor(SSD1306_WHITE);
    display.setTextSize(1);
    display.setCursor(0, 0);
    display.print("ThermoWatch init...");
    display.display();
  }

  // Initialize sensor
  if(!mlx.begin(MLX90614_ADDR)) {
    // Some MLX libraries don't return bool; try a read and check
    Serial.println("Warning: mlx.begin() reported failure or is unavailable (continuing but validating reads)");
    sensorOk = true; // we will validate via reads
  } else {
    sensorOk = true;
    Serial.println("MLX90614 initialized");
  }

  // Buzzer initial state
  buzzer.off();

  // Setup BLE
  setupBLE();

  // Initial display update
  updateDisplay();

  lastReadMs = millis();
}

void loop() {
  unsigned long now = millis();
  if(now - lastReadMs >= 1000) {
    lastReadMs = now;
    // Read sensor and send via BLE if valid
    readSensorAndNotify();
  }

  // NimBLE has its own task to handle BLE events, but call idle to allow wifi/other tasks
  delay(10);
}

/*
  Flashing & Testing Notes:
  - Install libraries: NimBLE-Arduino, Adafruit SSD1306, Adafruit GFX, Adafruit MLX90614.
  - In Arduino IDE: select board "ESP32C3 Dev Module" (or appropriate ESP32-C3 board), set flash frequency and upload speed according to board.
  - Ensure I2C wiring: SDA -> GPIO8, SCL -> GPIO9, connect MLX90614 and SSD1306 to same I2C bus.
  - Open Serial Monitor at 115200 baud for debug logs.

  Integration with Flutter / Cloud Functions:
  - BLE Service and Characteristic UUIDs match the Flutter app and cloud flow.
  - BLE NOTIFY sends JSON with a single numeric field `temperature` matching the Flutter parser.
  - The device does not perform any local temperature classification — classification must happen on the server.
*/
