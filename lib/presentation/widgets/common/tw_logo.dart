import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';

/// ThermoWatch brand logo widget.
/// Uses the real logo asset when available, falls back to icon.
class TwLogo extends StatelessWidget {
  final double size;
  const TwLogo({super.key, this.size = 80});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: ClipOval(
        child: Image.asset(
          'assets/images/logo_thermo.png',
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _fallback(),
        ),
      ),
    );
  }

  /// Fallback if image fails to load
  Widget _fallback() => Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0D99FF), Color(0xFF031F5B)],
          ),
        ),
        child: Icon(
          Icons.thermostat_rounded,
          color: AppColors.white,
          size: size * 0.5,
        ),
      );
}
