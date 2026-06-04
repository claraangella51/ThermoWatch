import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/constants/app_constants.dart';
import 'core/di/injection_container.dart';
import 'core/l10n/app_localizations.dart';
import 'core/services/background_service.dart';
import 'core/services/notification_service.dart';
import 'core/theme/app_theme.dart';
import 'firebase_options.dart';
import 'presentation/blocs/auth/auth_cubit.dart';
import 'presentation/blocs/ble/ble_cubit.dart';
import 'presentation/blocs/history/history_cubit.dart';
import 'presentation/blocs/home/home_cubit.dart';
import 'presentation/blocs/notifications/notifications_cubit.dart';
import 'presentation/blocs/settings/settings_cubit.dart';
import 'presentation/blocs/theme/theme_cubit.dart';
import 'presentation/pages/splash/splash_page.dart';

// ============================================================
// ThermoWatch - Application Entry Point
// ============================================================

/// Firebase Messaging background handler — must be top-level.
@pragma('vm:entry-point')
Future<void> _onBackgroundMessage(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await _handleAlertMessage(message, fromBackground: true);
}

Future<void> _handleAlertMessage(RemoteMessage message,
    {required bool fromBackground}) async {
  final data = message.data;
  final status = data['status'] as String? ?? '';
  final tempStr = data['temperature'] as String? ?? '';
  final temp = double.tryParse(tempStr) ?? 0.0;
  final command = data['command'] as String? ??
      ((status == 'fever' || status == 'hypothermia')
          ? 'BUZZER_ON'
          : 'BUZZER_OFF');

  debugPrint(
      '[FCM] ${fromBackground ? 'Background' : 'Foreground'} message: status=$status temp=$temp cmd=$command');

  await NotificationService().initialize();
  if (status == 'fever') {
    await NotificationService().showFeverAlert(temp);
  } else if (status == 'hypothermia') {
    await NotificationService().showHypothermiaAlert(temp);
  }

  try {
    await InjectionContainer.init();
    final repo = InjectionContainer.bleRepository;
    final preferred = await repo.getPreferredDeviceId();
    if (preferred == null || preferred.isEmpty) {
      debugPrint('[FCM] No preferred BLE device saved; skipping command send');
      return;
    }

    final current = await repo.getConnectedDevice();
    if (current == null || current.id != preferred) {
      debugPrint('[FCM] Reconnecting preferred BLE device for alert command');
      await repo.connectToDevice(preferred);
    }

    await repo.sendCommand(preferred, command);
    debugPrint('[FCM] Sent BLE command to device: $command');
  } catch (e) {
    debugPrint('[FCM] Failed to send BLE command: $e');
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Portrait-only for consistent medical UI
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Initialize Firebase
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Crashlytics — catch all Flutter and Dart errors
  FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
  PlatformDispatcher.instance.onError = (error, stack) {
    FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
    return true;
  };

  // FCM background handler
  FirebaseMessaging.onBackgroundMessage(_onBackgroundMessage);

  // Request notification permission (Android 13+ / iOS)
  await FirebaseMessaging.instance.requestPermission(
    alert: true,
    badge: true,
    sound: true,
  );

  // Dependency injection
  await InjectionContainer.init();

  // Local notifications + foreground task init
  await NotificationService().initialize();
  await BackgroundService().initialize();

  // FCM foreground messages → show local notification via initialized service
  FirebaseMessaging.onMessage.listen((message) async {
    await _handleAlertMessage(message, fromBackground: false);
  });

  // Auto-resume background monitoring if it was previously enabled
  final prefs = await SharedPreferences.getInstance();
  final bgEnabled = prefs.getBool(AppConstants.keyBackgroundMonitoring) ?? true;
  final isRunning = await BackgroundService().isRunning;
  if (bgEnabled && !isRunning) {
    await BackgroundService().startForegroundMonitoring();
    debugPrint('[Main] Background monitoring auto-started');
  }

  runApp(const ThermoWatchApp());
}

// ============================================================
// Root Application Widget
// ============================================================
class ThermoWatchApp extends StatelessWidget {
  const ThermoWatchApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<ThemeCubit>(
          create: (_) => InjectionContainer.createThemeCubit(),
        ),
        BlocProvider<SettingsCubit>(
          create: (_) => InjectionContainer.createSettingsCubit(),
        ),
        BlocProvider<AuthCubit>(
          create: (_) => InjectionContainer.createAuthCubit(),
        ),
        BlocProvider<HomeCubit>(
          create: (_) => InjectionContainer.createHomeCubit(),
        ),
        BlocProvider<HistoryCubit>(
          create: (_) => InjectionContainer.createHistoryCubit(),
        ),
        BlocProvider<NotificationsCubit>(
          create: (_) => InjectionContainer.createNotificationsCubit(),
        ),
        BlocProvider<BleCubit>(
          // userId starts empty — updated after login via updateUserId()
          create: (_) => InjectionContainer.createBleCubit(''),
        ),
      ],
      child: BlocBuilder<ThemeCubit, ThemeMode>(
        builder: (context, themeMode) {
          return BlocBuilder<SettingsCubit, SettingsState>(
            buildWhen: (prev, curr) => prev.language != curr.language,
            builder: (context, settings) {
              return MaterialApp(
                title: 'ThermoWatch',
                debugShowCheckedModeBanner: false,
                theme: AppTheme.lightTheme,
                darkTheme: AppTheme.darkTheme,
                themeMode: themeMode,
                locale: Locale(settings.language),
                localizationsDelegates: const [
                  AppLocalizations.delegate,
                  GlobalMaterialLocalizations.delegate,
                  GlobalWidgetsLocalizations.delegate,
                  GlobalCupertinoLocalizations.delegate,
                ],
                supportedLocales: const [
                  Locale('en', 'US'),
                  Locale('id', 'ID'),
                ],
                home: const _AppNavigator(),
              );
            },
          );
        },
      ),
    );
  }
}

class _AppNavigator extends StatelessWidget {
  const _AppNavigator();

  @override
  Widget build(BuildContext context) => const SplashPage();
}
