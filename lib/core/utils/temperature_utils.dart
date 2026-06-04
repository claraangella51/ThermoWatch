import '../constants/app_constants.dart';
import '../constants/app_colors.dart';
import 'package:flutter/material.dart';

// ============================================================
// ThermoWatch - Temperature Utility Helpers
// ============================================================

enum TemperatureStatus { hypothermia, normal, fever, pending, unknown }

class TemperatureUtils {
  TemperatureUtils._();

  /// Parse status string from Firestore/Cloud Function
  static TemperatureStatus parseStatus(String status) {
    switch (status.toLowerCase()) {
      case 'hypothermia':
        return TemperatureStatus.hypothermia;
      case 'normal':
        return TemperatureStatus.normal;
      case 'fever':
        return TemperatureStatus.fever;
      case 'pending':
        return TemperatureStatus.pending;
      default:
        return TemperatureStatus.unknown;
    }
  }

  static String statusLabel(TemperatureStatus status) {
    switch (status) {
      case TemperatureStatus.hypothermia:
        return 'Hypothermia';
      case TemperatureStatus.normal:
        return 'Normal';
      case TemperatureStatus.fever:
        return 'Fever';
      case TemperatureStatus.pending:
        return 'Pending';
      case TemperatureStatus.unknown:
        return 'Unknown';
    }
  }

  static Color statusColor(TemperatureStatus status) {
    switch (status) {
      case TemperatureStatus.hypothermia:
        return AppColors.hypothermiaColor;
      case TemperatureStatus.normal:
        return AppColors.normalColor;
      case TemperatureStatus.fever:
        return AppColors.feverColor;
      case TemperatureStatus.pending:
        return AppColors.medicalBlue;
      case TemperatureStatus.unknown:
        return AppColors.textSecondaryDark;
    }
  }

  static IconData statusIcon(TemperatureStatus status) {
    switch (status) {
      case TemperatureStatus.hypothermia:
        return Icons.ac_unit;
      case TemperatureStatus.normal:
        return Icons.check_circle_outline;
      case TemperatureStatus.fever:
        return Icons.local_fire_department;
      case TemperatureStatus.pending:
        return Icons.hourglass_top_rounded;
      case TemperatureStatus.unknown:
        return Icons.help_outline;
    }
  }

  static bool isValidTemperature(double temp) {
    return temp >= AppConstants.minValidTemperature &&
        temp <= AppConstants.maxValidTemperature;
  }

  static String formatTemperature(double temp) {
    return '${temp.toStringAsFixed(1)}°C';
  }

  static String getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 18) return 'Good Afternoon';
    return 'Good Evening';
  }
}
