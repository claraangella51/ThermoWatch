import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_database/firebase_database.dart' as rtdb;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/services/background_service.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../data/repositories/ble_repository_impl.dart';
import '../../data/repositories/notification_repository_impl.dart';
import '../../data/repositories/temperature_repository_impl.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/repositories/ble_repository.dart';
import '../../domain/repositories/notification_repository.dart';
import '../../domain/repositories/temperature_repository.dart';
import '../../presentation/blocs/auth/auth_cubit.dart';
import '../../presentation/blocs/ble/ble_cubit.dart';
import '../../presentation/blocs/history/history_cubit.dart';
import '../../presentation/blocs/home/home_cubit.dart';
import '../../presentation/blocs/notifications/notifications_cubit.dart';
import '../../presentation/blocs/settings/settings_cubit.dart';
import '../../presentation/blocs/theme/theme_cubit.dart';

// ============================================================
// ThermoWatch - Dependency Container
// ============================================================

class InjectionContainer {
  InjectionContainer._();

  static late SharedPreferences _prefs;

  // Repositories
  static late AuthRepository authRepository;
  static late TemperatureRepository temperatureRepository;
  static late BleRepository bleRepository;
  static late NotificationRepository notificationRepository;

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();

    // Repositories
    authRepository = AuthRepositoryImpl(
      auth: FirebaseAuth.instance,
      firestore: FirebaseFirestore.instance,
    );

    temperatureRepository = TemperatureRepositoryImpl(
      firestore: FirebaseFirestore.instance,
      database: rtdb.FirebaseDatabase.instance,
    );

    bleRepository = BleRepositoryImpl(prefs: _prefs);

    notificationRepository = NotificationRepositoryImpl(
      firestore: FirebaseFirestore.instance,
    );
  }

  static ThemeCubit createThemeCubit() => ThemeCubit(_prefs);

  static SettingsCubit createSettingsCubit() => SettingsCubit(
        _prefs,
        backgroundService: BackgroundService(),
      );

  static AuthCubit createAuthCubit() => AuthCubit(
        authRepository: authRepository,
      );

  static HomeCubit createHomeCubit() => HomeCubit(
        temperatureRepository: temperatureRepository,
      );

  static HistoryCubit createHistoryCubit() => HistoryCubit(
        temperatureRepository: temperatureRepository,
      );

  static NotificationsCubit createNotificationsCubit() => NotificationsCubit(
        notificationRepository: notificationRepository,
      );

  static BleCubit createBleCubit(String userId) => BleCubit(
        bleRepository: bleRepository,
        temperatureRepository: temperatureRepository,
        userId: userId,
      );
}
