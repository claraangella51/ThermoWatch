import '../entities/temperature_record_entity.dart';

abstract class TemperatureRepository {
  /// Upload raw temperature to RTDB and mirror a pending history record
  /// in Firestore until Cloud Functions classifies it.
  Future<void> uploadTemperature({
    required String userId,
    required double temperature,
    required DateTime timestamp,
    String? deviceId,
  });

  /// Fetch paginated history
  Future<List<TemperatureRecordEntity>> getTemperatureHistory({
    required String userId,
    DateTime? startDate,
    DateTime? endDate,
    int limit = 20,
    String? lastDocId,
  });

  /// Stream real-time latest reading
  Stream<TemperatureRecordEntity?> watchLatestTemperature(String userId);

  Future<void> deleteRecord(String userId, String recordId);

  /// Analytics
  Future<Map<String, dynamic>> getTemperatureStats({
    required String userId,
    required DateTime startDate,
    required DateTime endDate,
  });
}
