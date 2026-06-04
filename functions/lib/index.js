"use strict";
// ============================================================
// ThermoWatch - Cloud Functions
//
// Temperature classification ONLY occurs here — never in Flutter.
// This ensures consistency, tamper-resistance, and centralized logic.
//
// Classification Rules:
//   < 35.0°C    → Hypothermia
//   35.0–37.5°C → Normal
//   > 37.5°C    → Fever
// ============================================================
Object.defineProperty(exports, "__esModule", { value: true });
exports.updateFcmToken = exports.getTemperatureStats = exports.onTemperatureRecordCreated = void 0;
const admin = require("firebase-admin");
const functions = require("firebase-functions");
admin.initializeApp();
const db = admin.firestore();
const rtdb = admin.database();
const messaging = admin.messaging();
// ============================================================
// Constants
// ============================================================
const HYPOTHERMIA_THRESHOLD = 35.0;
const NORMAL_MAX_THRESHOLD = 37.5;
const MIN_VALID_TEMPERATURE = 20.0;
const MAX_VALID_TEMPERATURE = 50.0;
// ============================================================
// Helper: Classify temperature
// ============================================================
function classifyTemperature(temp) {
    if (temp < HYPOTHERMIA_THRESHOLD)
        return "hypothermia";
    if (temp <= NORMAL_MAX_THRESHOLD)
        return "normal";
    return "fever";
}
function validateTemperature(temp) {
    return temp >= MIN_VALID_TEMPERATURE && temp <= MAX_VALID_TEMPERATURE;
}
// ============================================================
// Trigger: On new temperature record created
// Classifies temperature and sends notifications
// ============================================================
exports.onTemperatureRecordCreated = functions
    .region("us-central1")
    .database.ref('/users/{uid}/temperature/{recordId}')
    .onCreate(async (snap, context) => {
    const data = snap.val();
    const userId = context.params.uid;
    const recordId = context.params.recordId;
    if (!userId || data === null || data.temperature === undefined) {
        functions.logger.error('Invalid RTDB temperature record — missing fields', { userId, recordId });
        await snap.ref.child('status').set('invalid');
        return null;
    }
    const temperature = Number(data.temperature);
    if (!validateTemperature(temperature)) {
        functions.logger.warn('Temperature out of valid range — rejected', { temperature, userId, recordId });
        await snap.ref.child('status').set('invalid');
        return null;
    }
    const status = classifyTemperature(temperature);
    // Persist canonical history record in Firestore for app history queries.
    const rawTs = Number(data.timestamp);
    const tsMillis = Number.isFinite(rawTs)
        ? (rawTs < 1000000000000 ? rawTs * 1000 : rawTs)
        : Date.now();
    await db.collection("temperature_records").doc(recordId).set(Object.assign(Object.assign({ userId,
        temperature,
        status, timestamp: admin.firestore.Timestamp.fromMillis(tsMillis), source: "rtdb_trigger" }, (data.deviceId ? { deviceId: String(data.deviceId) } : {})), { createdAt: admin.firestore.FieldValue.serverTimestamp() }), { merge: true });
    // Mark the record with status and classifiedAt
    await snap.ref.child('status').set(status);
    await snap.ref.child('classifiedAt').set(admin.database.ServerValue.TIMESTAMP);
    functions.logger.info('Temperature classified', { temperature, status, userId, recordId });
    // Deduplicate alerts using per-user lastAlert with a short time window (5 minutes)
    const lastAlertRef = rtdb.ref(`/users/${userId}/lastAlert`);
    const windowMs = 5 * 60 * 1000;
    const txResult = await lastAlertRef.transaction((current) => {
        const now = Date.now();
        if (current && current.type === status && (now - (current.timestamp || 0)) < windowMs) {
            // Too soon and same status — do not create another alert
            return; // abort update
        }
        // Set/replace lastAlert
        return { type: status, timestamp: now };
    });
    const committed = txResult.committed;
    if (committed) {
        // Create alert record in RTDB
        const alertRef = rtdb.ref('alerts').push();
        const tsSeconds = Math.floor(Date.now() / 1000);
        await alertRef.set({
            userId,
            type: status,
            temperature,
            timestamp: tsSeconds,
        });
        // Also create a Firestore notification document for UI history
        await _createNotification(userId, temperature, status);
        // Send FCM push
        await _sendPushNotification(userId, temperature, status);
    }
    else {
        functions.logger.info('Skipped duplicate alert', { userId, status, recordId });
    }
    return null;
});
// ============================================================
// Helper: Create Firestore notification document
// ============================================================
async function _createNotification(userId, temperature, status) {
    const isFever = status === "fever";
    const title = isFever ? "🌡️ Fever Detected" : "❄️ Low Temperature Alert";
    const body = isFever
        ? `Your temperature is ${temperature.toFixed(1)}°C — above normal range (37.5°C)`
        : `Your temperature is ${temperature.toFixed(1)}°C — below normal range (35.0°C)`;
    await db.collection("notifications").add({
        userId,
        type: isFever ? "fever_alert" : "hypothermia_alert",
        title,
        body,
        temperature,
        timestamp: admin.firestore.FieldValue.serverTimestamp(),
        isRead: false,
        data: { status, temperature },
    });
}
// ============================================================
// Helper: Send FCM push notification
// ============================================================
async function _sendPushNotification(userId, temperature, status) {
    var _a;
    // Get user's FCM token from Firestore
    const userDoc = await db.collection("users").doc(userId).get();
    if (!userDoc.exists)
        return;
    const fcmToken = (_a = userDoc.data()) === null || _a === void 0 ? void 0 : _a.fcmToken;
    if (!fcmToken)
        return;
    const isFever = status === "fever";
    const title = isFever ? "Fever Alert" : "Low Temperature Alert";
    const body = isFever
        ? `Temperature: ${temperature.toFixed(1)}°C — Fever detected`
        : `Temperature: ${temperature.toFixed(1)}°C — Hypothermia warning`;
    const command = status === "normal" ? "BUZZER_OFF" : "BUZZER_ON";
    try {
        await messaging.send({
            token: fcmToken,
            notification: { title, body },
            data: {
                type: isFever ? "fever_alert" : "hypothermia_alert",
                temperature: temperature.toString(),
                status,
                command,
            },
            android: {
                priority: "high",
                notification: {
                    channelId: "thermowatch_alerts",
                    color: isFever ? "#FF4D4D" : "#0D99FF",
                    sound: "default",
                },
            },
            apns: {
                headers: {
                    "apns-priority": "10",
                },
                payload: {
                    aps: {
                        alert: { title, body },
                        sound: "default",
                        badge: 1,
                        contentAvailable: true,
                    },
                },
            },
        });
        functions.logger.info("Push notification sent", { userId, status });
    }
    catch (err) {
        functions.logger.error("Failed to send push notification", err);
    }
}
// ============================================================
// HTTP Function: Get temperature statistics (callable)
// ============================================================
exports.getTemperatureStats = functions
    .region("us-central1")
    .https.onCall(async (data, context) => {
    // Authentication check
    if (!context.auth) {
        throw new functions.https.HttpsError("unauthenticated", "Authentication required");
    }
    const { startDate, endDate } = data;
    const userId = context.auth.uid;
    const snapshot = await db
        .collection("temperature_records")
        .where("userId", "==", userId)
        .where("timestamp", ">=", new Date(startDate))
        .where("timestamp", "<=", new Date(endDate))
        .get();
    if (snapshot.empty) {
        return { count: 0, avg: 0, min: 0, max: 0, feverCount: 0, normalCount: 0, hypothermiaCount: 0 };
    }
    const temps = snapshot.docs.map((d) => d.data().temperature);
    const avg = temps.reduce((a, b) => a + b, 0) / temps.length;
    const min = Math.min(...temps);
    const max = Math.max(...temps);
    let feverCount = 0, normalCount = 0, hypothermiaCount = 0;
    snapshot.docs.forEach((d) => {
        const s = d.data().status;
        if (s === "fever")
            feverCount++;
        else if (s === "hypothermia")
            hypothermiaCount++;
        else
            normalCount++;
    });
    return {
        count: temps.length,
        avg: Math.round(avg * 10) / 10,
        min,
        max,
        feverCount,
        normalCount,
        hypothermiaCount,
    };
});
// ============================================================
// HTTP Function: Update FCM token
// ============================================================
exports.updateFcmToken = functions
    .region("us-central1")
    .https.onCall(async (data, context) => {
    if (!context.auth) {
        throw new functions.https.HttpsError("unauthenticated", "Authentication required");
    }
    const { fcmToken } = data;
    if (!fcmToken) {
        throw new functions.https.HttpsError("invalid-argument", "fcmToken required");
    }
    await db.collection("users").doc(context.auth.uid).update({ fcmToken });
    return { success: true };
});
//# sourceMappingURL=index.js.map