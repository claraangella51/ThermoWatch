import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/date_utils.dart';
import '../../../domain/entities/temperature_record_entity.dart';
import '../../../core/errors/failures.dart';
import '../../../domain/repositories/temperature_repository.dart';

// ============================================================
// ThermoWatch - History Cubit
// ============================================================

abstract class HistoryState extends Equatable {
  const HistoryState();
  @override
  List<Object?> get props => [];
}

class HistoryInitial extends HistoryState {}

class HistoryLoading extends HistoryState {}

class HistoryLoaded extends HistoryState {
  final List<TemperatureRecordEntity> records;
  final Map<String, dynamic>? stats;
  final String chartPeriod;
  final String searchQuery;
  const HistoryLoaded({
    required this.records,
    this.stats,
    this.chartPeriod = AppConstants.chartDaily,
    this.searchQuery = '',
  });

  List<TemperatureRecordEntity> get filtered {
    if (searchQuery.isEmpty) return records;
    return records
        .where((r) =>
            r.status.toLowerCase().contains(searchQuery.toLowerCase()) ||
            r.temperature.toString().contains(searchQuery))
        .toList();
  }

  @override
  List<Object?> get props => [records, stats, chartPeriod, searchQuery];
}

class HistoryError extends HistoryState {
  final String message;
  const HistoryError(this.message);
  @override
  List<Object?> get props => [message];
}

class HistoryCubit extends Cubit<HistoryState> {
  final TemperatureRepository _repo;

  HistoryCubit({required TemperatureRepository temperatureRepository})
      : _repo = temperatureRepository,
        super(HistoryInitial());

  Future<void> loadHistory(String userId,
      {String period = AppConstants.chartDaily}) async {
    emit(HistoryLoading());
    try {
      final now = DateTime.now();
      DateTime startDate;
      switch (period) {
        case AppConstants.chartWeekly:
          startDate = AppDateUtils.daysAgo(7);
          break;
        case AppConstants.chartMonthly:
          startDate = AppDateUtils.daysAgo(30);
          break;
        default:
          startDate = AppDateUtils.startOfDay(now);
      }

      final records = await _repo.getTemperatureHistory(
        userId: userId,
        startDate: startDate,
        endDate: now,
        limit: 100,
      );

      Map<String, dynamic>? stats;
      try {
        stats = await _repo.getTemperatureStats(
          userId: userId,
          startDate: startDate,
          endDate: now,
        );
      } catch (_) {
        stats = _buildStatsFromRecords(records);
      }

      emit(HistoryLoaded(records: records, stats: stats, chartPeriod: period));
    } catch (e) {
      emit(HistoryError(_mapLoadError(e)));
    }
  }

  void search(String query) {
    if (state is HistoryLoaded) {
      final current = state as HistoryLoaded;
      emit(HistoryLoaded(
        records: current.records,
        stats: current.stats,
        chartPeriod: current.chartPeriod,
        searchQuery: query,
      ));
    }
  }

  Future<void> deleteRecord(String userId, String recordId) async {
    try {
      await _repo.deleteRecord(userId, recordId);
      if (state is HistoryLoaded) {
        final current = state as HistoryLoaded;
        final updated = current.records.where((r) => r.id != recordId).toList();
        emit(HistoryLoaded(
          records: updated,
          stats: current.stats,
          chartPeriod: current.chartPeriod,
          searchQuery: current.searchQuery,
        ));
      }
    } catch (e) {
      emit(HistoryError(_mapDeleteError(e)));
    }
  }

  Map<String, dynamic> _buildStatsFromRecords(
      List<TemperatureRecordEntity> records) {
    if (records.isEmpty) {
      return {
        'count': 0,
        'avg': 0.0,
        'min': 0.0,
        'max': 0.0,
        'feverCount': 0,
        'normalCount': 0,
        'hypothermiaCount': 0,
        'pendingCount': 0,
        'records': records,
      };
    }

    final temperatures = records.map((record) => record.temperature).toList();
    final avg = temperatures.reduce((a, b) => a + b) / temperatures.length;
    final min = temperatures.reduce((a, b) => a < b ? a : b);
    final max = temperatures.reduce((a, b) => a > b ? a : b);

    int fever = 0, normal = 0, hypothermia = 0, pending = 0;
    for (final record in records) {
      switch (record.status) {
        case 'fever':
          fever++;
          break;
        case 'hypothermia':
          hypothermia++;
          break;
        case 'pending':
          pending++;
          break;
        default:
          normal++;
      }
    }

    return {
      'count': temperatures.length,
      'avg': avg,
      'min': min,
      'max': max,
      'feverCount': fever,
      'normalCount': normal,
      'hypothermiaCount': hypothermia,
      'pendingCount': pending,
      'records': records,
    };
  }

  String _mapLoadError(Object error) {
    if (error is FirestoreFailure) {
      final message = error.message.toLowerCase();
      if (_isIndexError(message)) {
        return 'Riwayat membutuhkan index Firestore yang sesuai. Jika index baru dibuat, tunggu sampai statusnya aktif lalu coba lagi.';
      }
      if (_isPermissionError(message)) {
        return 'Riwayat tidak bisa dibuka karena akses Firebase ditolak. Periksa login, Firestore rules, dan RTDB rules.';
      }
      if (_isConnectivityError(message)) {
        return 'Riwayat tidak bisa dimuat karena koneksi ke Firebase sedang bermasalah.';
      }
      return error.message;
    }
    return error.toString();
  }

  String _mapDeleteError(Object error) {
    if (error is FirestoreFailure) {
      final message = error.message.toLowerCase();
      if (_isIndexError(message)) {
        return 'Tidak dapat menghapus data karena index Firestore yang dibutuhkan belum siap.';
      }
      if (_isPermissionError(message)) {
        return 'Tidak dapat menghapus data karena akses Firebase ditolak.';
      }
      return error.message;
    }
    return error.toString();
  }

  bool _isIndexError(String message) {
    return message.contains('requires a composite index') ||
        message.contains('requires an index') ||
        message.contains('failed-precondition');
  }

  bool _isPermissionError(String message) {
    return message.contains('permission-denied') ||
        message.contains('access') && message.contains('denied') ||
        message.contains('akses');
  }

  bool _isConnectivityError(String message) {
    return message.contains('unavailable') ||
        message.contains('network') ||
        message.contains('internet');
  }
}
