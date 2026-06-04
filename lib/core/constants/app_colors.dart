import 'package:flutter/material.dart';

// ============================================================
// ThermoWatch - Brand Color System
// ============================================================

class AppColors {
  AppColors._();

  // Primary Brand Colors
  static const Color deepNavy = Color(0xFF031F5B);
  static const Color medicalBlue = Color(0xFF0D99FF);
  static const Color alertRed = Color(0xFFFF4D4D);
  static const Color healthGreen = Color(0xFF22D17D);
  static const Color white = Color(0xFFFFFFFF);

  // Background Colors
  static const Color backgroundDark = Color(0xFF071633);
  static const Color backgroundLight = Color(0xFFF7FAFC);

  // Surface Colors
  static const Color surfaceDark = Color(0xFF0D2347);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color cardDark = Color(0xFF112952);
  static const Color cardLight = Color(0xFFFFFFFF);

  // Text Colors
  static const Color textPrimaryDark = Color(0xFFFFFFFF);
  static const Color textPrimaryLight = Color(0xFF031F5B);
  static const Color textSecondaryDark = Color(0xFF8BAAD4);
  static const Color textSecondaryLight = Color(0xFF64748B);

  // Border Colors
  static const Color borderDark = Color(0xFF1E3A6B);
  static const Color borderLight = Color(0xFFE2E8F0);

  // Status Colors
  static const Color hypothermiaColor = Color(0xFF0D99FF);
  static const Color normalColor = Color(0xFF22D17D);
  static const Color feverColor = Color(0xFFFF4D4D);

  // Gradient Colors
  static const List<Color> splashGradient = [
    Color(0xFF031F5B),
    Color(0xFF071633),
  ];

  static const List<Color> cardGradientDark = [
    Color(0xFF112952),
    Color(0xFF0D2347),
  ];

  // Chart Colors
  static const Color chartHypothermia = Color(0xFF0D99FF);
  static const Color chartNormal = Color(0xFF22D17D);
  static const Color chartFever = Color(0xFFFF4D4D);
  static const Color chartGrid = Color(0xFF1E3A6B);

  // Overlay / Shimmer
  static const Color shimmerBase = Color(0xFF0D2347);
  static const Color shimmerHighlight = Color(0xFF1E3A6B);
}
