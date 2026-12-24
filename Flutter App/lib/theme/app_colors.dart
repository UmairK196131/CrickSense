import 'package:flutter/material.dart';

/// CrickSense colour palette: dark charcoal surfaces with a cricket-green accent.
class AppColors {
  static const background = Color(0xFF0B0D0C);
  static const surface = Color(0xFF151917);
  static const surfaceRaised = Color(0xFF1D2220);
  static const border = Color(0xFF2C3330);
  static const green = Color(0xFF22C55E);
  static const greenDark = Color(0xFF15803D);
  static const greenMuted = Color(0xFF1C3A28);
  static const textPrimary = Color(0xFFF1F4F2);
  static const textSecondary = Color(0xFFA3ACA7);
  static const textMuted = Color(0xFF6B746F);
  static const amber = Color(0xFFF5B041);
  static const red = Color(0xFFEF5350);
  static const blue = Color(0xFF60A5FA);

  /// Colour for a 0-100 score: green when good, amber when fair, red when low.
  static Color forScore(double? score) {
    if (score == null) return textMuted;
    if (score >= 75) return green;
    if (score >= 50) return amber;
    return red;
  }
}
