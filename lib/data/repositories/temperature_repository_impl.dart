import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_database/firebase_database.dart' as rtdb;
import '../../core/constants/app_constants.dart';
import '../../core/errors/failures.dart';
import '../../domain/entities/temperature_record_entity.dart';
import '../../domain/repositories/temperature_repository.dart';
import '../models/temperature_record_model.dart';

class TemperatureRepositoryImpl implements TemperatureRepository {
  final FirebaseFirestore _firestore;
  final rtdb.FirebaseDatabase _database;

  TemperatureRepositoryImpl(
      {required FirebaseFirestore firestore,
      required rtdb.FirebaseDatabase database})
      : _firestore = firestore,
        _database = database;

  @override
  Future<void> uploadTemperature({
    required String userId,
    required double temperature,
    required DateTime timestamp,
    String? deviceId,
  }) async {
    try {
      // Validate locally before sending to Firebase
      if (temperature < AppConstants.minValidTemperature ||
          temperature > AppConstants.maxValidTemperature) {
        throw const ValidationFailure('Temperature out of valid range');
      }

      // Allocate a shared record ID so RTDB and Firestore point to the same history entry.
      final ref = _database.ref('users/$userId/temperature').push();
      final recordId = ref.key;
      if (recordId == null || recordId.isEmpty) {
        throw const FirestoreFailure(
            'Failed to allocate a temperature record ID.');
      }

      final epochSeconds = timestamp.millisecondsSinceEpoch ~/ 1000;
      await ref.set({
        'temperature': temperature,
        'timestamp': epochSeconds,
        if (deviceId != null) 'deviceId': deviceId,
      });

      // Keep history available even if the RTDB trigger is delayed.
      // A transaction prevents us from overwriting a document that was already
      // created and classified by Cloud Functions.
      try {
        await _syncPendingHistoryRecord(
          recordId: recordId,
          userId: userId,
          temperature: temperature,
          timestamp: timestamp,
          deviceId: deviceId,
        );
      } on FirebaseException {
        // Best effort only. RTDB write already succeeded, so Cloud Functions can
        // still create the canonical Firestore document shortly after.
      }
    } on ValidationFailure {
      rethrow;
    } on FirebaseException catch (e) {
      throw FirestoreFailure(_mapRealtimeDatabaseError(e));
    } catch (e) {
      throw FirestoreFailure('Failed to upload temperature: $e');
    }
  }

  @override
  Future<List<TemperatureRecordEntity>> getTemperatureHistory({
    required String userId,
    DateTime? startDate,
    DateTime? endDate,
    int limit = 20,
    String? lastDocId,
  }) async {
    try {
      Query query = _firestore
          .collection(AppConstants.temperatureRecordsCollection)
          .where('userId', isEqualTo: userId)
          .orderBy('timestamp', descending: true)
          .limit(limit);

      if (startDate != null) {
        query = query.where('timestamp',
            isGreaterThanOrEqualTo: Timestamp.fromDate(startDate));
      }
      if (endDate != null) {
        query = query.where('timestamp',
            isLessThanOrEqualTo: Timestamp.fromDate(endDate));
      }

      if (lastDocId != null) {
        final lastDoc = await _firestore
            .collection(AppConstants.temperatureRecordsCollection)
            .doc(lastDocId)
            .get();
        if (lastDoc.exists) {
          query = query.startAfterDocument(lastDoc);
        }
      }

      final snapshot = await query.get();
      return snapshot.docs
          .map((doc) => TemperatureRecordModel.fromFirestore(doc))
          .toList();
    } on FirebaseException catch (e) {
      throw FirestoreFailure(_mapFirestoreQueryError(e));
    } catch (e) {
      throw FirestoreFailure('Failed to load temperature history: $e');
    }
  }

  @override
  Stream<TemperatureRecordEntity?> watchLatestTemperature(String userId) {
    return _firestore
        .collection(AppConstants.temperatureRecordsCollection)
        .where('userId', isEqualTo: userId)
        .orderBy('timestamp', descending: true)
        .limit(1)
        .snapshots()
        .map((snapshot) {
      if (snapshot.docs.isEmpty) return null;
      return TemperatureRecordModel.fromFirestore(snapshot.docs.first);
    }).asBroadcastStream();
  }

  @override
  Future<void> deleteRecord(String userId, String recordId) async {
    try {
      final doc = await _firestore
          .collection(AppConstants.temperatureRecordsCollection)
          .doc(recordId)
          .get();

      if (!doc.exists) return;
      final data = doc.data() as Map<String, dynamic>;
      // Security: only delete if belongs to user
      if (data['userId'] != userId) {
        throw const FirestoreFailure('Unauthorized');
      }
      await doc.reference.delete();
    } on FirebaseException catch (e) {
      throw FirestoreFailure(_mapFirestoreQueryError(e));
    } catch (e) {
      throw FirestoreFailure('Failed to delete temperature record: $e');
    }
  }

  @override
  Future<Map<String, dynamic>> getTemperatureStats({
    required String userId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      final snapshot = await _firestore
          .collection(AppConstants.temperatureRecordsCollection)
          .where('userId', isEqualTo: userId)
          .where('timestamp',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
          .where('timestamp', isLessThanOrEqualTo: Timestamp.fromDate(endDate))
          .orderBy('timestamp', descending: true)
          .get();

      if (snapshot.docs.isEmpty) {
        return {'count': 0, 'avg': 0.0, 'min': 0.0, 'max': 0.0};
      }

      final temps = snapshot.docs
          .map((d) => (d.data()['temperature'] as num).toDouble())
          .toList();

      final avg = temps.reduce((a, b) => a + b) / temps.length;
      final min = temps.reduce((a, b) => a < b ? a : b);
      final max = temps.reduce((a, b) => a > b ? a : b);

      int fever = 0, normal = 0, hypothermia = 0;
      for (final d in snapshot.docs) {
        final status = d.data()['status'] as String? ?? '';
        if (status == 'fever') {
          fever++;
        } else if (status == 'hypothermia') {
          hypothermia++;
        } else {
          normal++;
        }
      }

      return {
        'count': temps.length,
        'avg': avg,
        'min': min,
        'max': max,
        'feverCount': fever,
        'normalCount': normal,
        'hypothermiaCount': hypothermia,
        'records': snapshot.docs
            .map((d) => TemperatureRecordModel.fromFirestore(d))
            .toList(),
      };
    } on FirebaseException catch (e) {
      throw FirestoreFailure(_mapFirestoreQueryError(e));
    } catch (e) {
      throw FirestoreFailure('Failed to load temperature statistics: $e');
    }
  }

  Future<void> _syncPendingHistoryRecord({
    required String recordId,
    required String userId,
    required double temperature,
    required DateTime timestamp,
    String? deviceId,
  }) async {
    final docRef = _firestore
        .collection(AppConstants.temperatureRecordsCollection)
        .doc(recordId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(docRef);
      if (snapshot.exists) return;

      transaction.set(docRef, {
        'userId': userId,
        'temperature': temperature,
        'status': 'pending',
        'timestamp': Timestamp.fromDate(timestamp),
        if (deviceId != null) 'deviceId': deviceId,
        'source': 'client_pending',
      });
    });
  }

  String _mapFirestoreQueryError(FirebaseException error) {
    switch (error.code) {
      case 'failed-precondition':
        return 'Firestore query requires a composite index or the index is still building.';
      case 'permission-denied':
        return 'Akses Firestore ditolak. Silakan login ulang atau periksa Firestore rules.';
      case 'unavailable':
        return 'Firestore sedang tidak tersedia. Periksa koneksi internet lalu coba lagi.';
      default:
        return error.message?.trim().isNotEmpty == true
            ? error.message!
            : error.toString();
    }
  }

  String _mapRealtimeDatabaseError(FirebaseException error) {
    switch (error.code) {
      case 'permission-denied':
        return 'Akses Realtime Database ditolak. Pastikan RTDB rules untuk users/{uid}/temperature sudah ter-deploy.';
      case 'unavailable':
        return 'Realtime Database sedang tidak tersedia. Periksa koneksi internet lalu coba lagi.';
      default:
        return error.message?.trim().isNotEmpty == true
            ? error.message!
            : error.toString();
    }
  }
}
