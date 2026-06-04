// ThermoWatch - Widget Tests
// Run with: flutter test

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:thermowatch/core/l10n/app_localizations.dart';
import 'package:thermowatch/core/theme/app_theme.dart';
import 'package:thermowatch/core/utils/temperature_utils.dart';
import 'package:thermowatch/core/constants/app_colors.dart';

// ──────────────────────────────────────────────────────────────
// Helper: wrap a widget with MaterialApp + localization
// ──────────────────────────────────────────────────────────────
Widget testApp(Widget child, {String locale = 'id'}) {
  return MaterialApp(
    locale: Locale(locale),
    theme: AppTheme.lightTheme,
    darkTheme: AppTheme.darkTheme,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: const [Locale('en'), Locale('id')],
    home: Scaffold(body: child),
  );
}

// ──────────────────────────────────────────────────────────────
// Temperature Utils Tests
// ──────────────────────────────────────────────────────────────
void main() {
  group('TemperatureUtils', () {
    test('classifies hypothermia correctly', () {
      expect(
        TemperatureUtils.parseStatus('hypothermia'),
        TemperatureStatus.hypothermia,
      );
    });

    test('classifies normal correctly', () {
      expect(
        TemperatureUtils.parseStatus('normal'),
        TemperatureStatus.normal,
      );
    });

    test('classifies fever correctly', () {
      expect(
        TemperatureUtils.parseStatus('fever'),
        TemperatureStatus.fever,
      );
    });

    test('unknown status falls back to unknown', () {
      expect(
        TemperatureUtils.parseStatus(''),
        TemperatureStatus.unknown,
      );
    });

    test('isValidTemperature rejects below 20°C', () {
      expect(TemperatureUtils.isValidTemperature(19.9), false);
    });

    test('isValidTemperature rejects above 50°C', () {
      expect(TemperatureUtils.isValidTemperature(50.1), false);
    });

    test('isValidTemperature accepts 36.7°C', () {
      expect(TemperatureUtils.isValidTemperature(36.7), true);
    });

    test('formatTemperature formats correctly', () {
      expect(TemperatureUtils.formatTemperature(36.7), '36.7°C');
    });

    test('statusColor returns red for fever', () {
      expect(
        TemperatureUtils.statusColor(TemperatureStatus.fever),
        AppColors.feverColor,
      );
    });

    test('statusColor returns blue for hypothermia', () {
      expect(
        TemperatureUtils.statusColor(TemperatureStatus.hypothermia),
        AppColors.hypothermiaColor,
      );
    });

    test('statusColor returns green for normal', () {
      expect(
        TemperatureUtils.statusColor(TemperatureStatus.normal),
        AppColors.normalColor,
      );
    });
  });

  // ──────────────────────────────────────────────────────────────
  // Localization Tests
  // ──────────────────────────────────────────────────────────────
  group('AppLocalizations - Indonesian', () {
    testWidgets('renders Indonesian greeting', (tester) async {
      await tester.pumpWidget(testApp(
        Builder(builder: (ctx) => Text(ctx.tr('good_morning'))),
        locale: 'id',
      ));
      await tester.pump();
      expect(find.text('Selamat Pagi'), findsOneWidget);
    });

    testWidgets('renders Indonesian temperature history title', (tester) async {
      await tester.pumpWidget(testApp(
        Builder(builder: (ctx) => Text(ctx.tr('temperature_history'))),
        locale: 'id',
      ));
      await tester.pump();
      expect(find.text('Riwayat Suhu'), findsOneWidget);
    });

    testWidgets('renders Indonesian fever label', (tester) async {
      await tester.pumpWidget(testApp(
        Builder(builder: (ctx) => Text(ctx.tr('fever'))),
        locale: 'id',
      ));
      await tester.pump();
      expect(find.text('Demam'), findsOneWidget);
    });

    testWidgets('renders Indonesian hypothermia label', (tester) async {
      await tester.pumpWidget(testApp(
        Builder(builder: (ctx) => Text(ctx.tr('hypothermia'))),
        locale: 'id',
      ));
      await tester.pump();
      expect(find.text('Hipotermia'), findsOneWidget);
    });

    testWidgets('tCount formats count correctly', (tester) async {
      await tester.pumpWidget(testApp(
        Builder(builder: (ctx) => Text(ctx.trCount('records_count_plural', 5))),
        locale: 'id',
      ));
      await tester.pump();
      expect(find.text('5 catatan'), findsOneWidget);
    });
  });

  group('AppLocalizations - English', () {
    testWidgets('renders English greeting', (tester) async {
      await tester.pumpWidget(testApp(
        Builder(builder: (ctx) => Text(ctx.tr('good_morning'))),
        locale: 'en',
      ));
      await tester.pump();
      expect(find.text('Good Morning'), findsOneWidget);
    });

    testWidgets('renders English fever label', (tester) async {
      await tester.pumpWidget(testApp(
        Builder(builder: (ctx) => Text(ctx.tr('fever'))),
        locale: 'en',
      ));
      await tester.pump();
      expect(find.text('Fever'), findsOneWidget);
    });
  });

  // ──────────────────────────────────────────────────────────────
  // Theme Tests
  // ──────────────────────────────────────────────────────────────
  group('AppTheme', () {
    test('light theme primary color is deepNavy', () {
      expect(
        AppTheme.lightTheme.colorScheme.primary,
        AppColors.deepNavy,
      );
    });

    test('dark theme brightness is dark', () {
      expect(AppTheme.darkTheme.brightness, Brightness.dark);
    });

    test('light theme scaffold background is backgroundLight', () {
      expect(
        AppTheme.lightTheme.scaffoldBackgroundColor,
        AppColors.backgroundLight,
      );
    });
  });
}
