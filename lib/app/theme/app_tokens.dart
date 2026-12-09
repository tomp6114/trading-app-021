import 'package:flutter/material.dart';

/// Color tokens from the NSE Equities Terminal design specification.
abstract final class AppColors {
  static const Color background = Color(0xFF0E1116);
  static const Color onBackground = Color(0xFFE6EDF3);
  static const Color surface = Color(0xFF161B22);
  static const Color onSurface = Color(0xFFE6EDF3);
  static const Color surfaceElevated = Color(0xFF1C2128);
  static const Color onSurfaceElevated = Color(0xFFE6EDF3);
  static const Color divider = Color(0xFF232A33);
  static const Color textSecondary = Color(0xFF8B949E);
  static const Color primary = Color(0xFF3D8BFD);
  static const Color onPrimary = Color(0xFF0E1116);
  static const Color gain = Color(0xFF26A269);
  static const Color onGain = Color(0xFF0E1116);
  static const Color gainContainer = Color(0xFF122620);
  static const Color onGainContainer = Color(0xFF34C782);
  static const Color loss = Color(0xFFE5484D);
  static const Color onLoss = Color(0xFF0E1116);
  static const Color lossContainer = Color(0xFF2B1418);
  static const Color onLossContainer = Color(0xFFFF6B6F);
}

/// Spacing scale tokens in logical pixels.
abstract final class AppSpacing {
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 24.0;
  static const double xxl = 32.0;
  static const double tapTarget = 48.0;
}

/// Corner radius tokens in logical pixels.
abstract final class AppRadius {
  static const double none = 0.0;
  static const double sm = 4.0;
  static const double base = 6.0;
  static const double md = 8.0;
  static const double lg = 12.0;
  static const double full = 9999.0;
}

/// Motion duration tokens for mechanical terminal transitions.
abstract final class AppDurations {
  static const Duration tickFlash = Duration(milliseconds: 180);
  static const Duration stateChange = Duration(milliseconds: 100);
  static const Duration sheetEnter = Duration(milliseconds: 220);
}
