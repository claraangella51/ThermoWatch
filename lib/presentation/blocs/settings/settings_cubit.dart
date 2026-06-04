import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/background_service.dart';

// ============================================================
// ThermoWatch - Settings Cubit
// Persists user preferences and wires background monitoring.
// ============================================================

class SettingsState extends Equatable {
  final String language;
  final bool backgroundMonitoring;
  final bool notificationsEnabled;

  const SettingsState({
    this.language = 'id',
    this.backgroundMonitoring = true,
    this.notificationsEnabled = true,
  });

  SettingsState copyWith({
    String? language,
    bool? backgroundMonitoring,
    bool? notificationsEnabled,
  }) {
    return SettingsState(
      language: language ?? this.language,
      backgroundMonitoring: backgroundMonitoring ?? this.backgroundMonitoring,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
    );
  }

  @override
  List<Object?> get props =>
      [language, backgroundMonitoring, notificationsEnabled];
}

class SettingsCubit extends Cubit<SettingsState> {
  final SharedPreferences _prefs;
  final BackgroundService _bgService;

  SettingsCubit(this._prefs, {BackgroundService? backgroundService})
      : _bgService = backgroundService ?? BackgroundService(),
        super(_load(_prefs));

  static SettingsState _load(SharedPreferences prefs) {
    return SettingsState(
      language: prefs.getString(AppConstants.keyLanguage) ?? 'id',
      backgroundMonitoring:
          prefs.getBool(AppConstants.keyBackgroundMonitoring) ?? true,
      notificationsEnabled:
          prefs.getBool(AppConstants.keyNotificationsEnabled) ?? true,
    );
  }

  void setLanguage(String lang) {
    emit(state.copyWith(language: lang));
    _prefs.setString(AppConstants.keyLanguage, lang);
  }

  Future<void> setBackgroundMonitoring(bool enabled) async {
    emit(state.copyWith(backgroundMonitoring: enabled));
    _prefs.setBool(AppConstants.keyBackgroundMonitoring, enabled);

    if (enabled) {
      await _bgService.startForegroundMonitoring();
    } else {
      await _bgService.stopForegroundMonitoring();
    }
  }

  void setNotificationsEnabled(bool enabled) {
    emit(state.copyWith(notificationsEnabled: enabled));
    _prefs.setBool(AppConstants.keyNotificationsEnabled, enabled);
  }
}
