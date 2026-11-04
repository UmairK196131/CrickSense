import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class CrickSenseColors {
  // Main Theme Tokens from uiux.md
  static const Color bgMain = Color(0xFF0B0F19);
  static const Color surfaceCard = Color(0xFF161E2E);
  static const Color surfaceElevated = Color(0xFF232D42);
  static const Color primaryGreen = Color(0xFF10B981);
  static const Color cricketRed = Color(0xFFEF4444);
  static const Color speedGold = Color(0xFFF59E0B);
  static const Color textPrimary = Color(0xFFF9FAFB);
  static const Color textSecondary = Color(0xFF9CA3AF);
  static const Color border = Color(0xFF2D3748);

  // Length Zone Colors
  static const Color zoneYorker = Color(0xFF6366F1);
  static const Color zoneFull = Color(0xFF3B82F6);
  static const Color zoneGoodLength = Color(0xFF10B981);
  static const Color zoneShort = Color(0xFFF59E0B);
  static const Color zoneBouncer = Color(0xFFEF4444);
}

class CrickSenseTheme {
  static ThemeData get darkTheme {
    final baseTextTheme = GoogleFonts.outfitTextTheme();

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: CrickSenseColors.bgMain,
      colorScheme: const ColorScheme.dark(
        primary: CrickSenseColors.primaryGreen,
        secondary: CrickSenseColors.cricketRed,
        surface: CrickSenseColors.surfaceCard,
        error: CrickSenseColors.cricketRed,
        onPrimary: Colors.black,
        onSecondary: Colors.white,
        onSurface: CrickSenseColors.textPrimary,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: CrickSenseColors.bgMain,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.outfit(
          fontSize: 22,
          fontWeight: FontWeight.bold,
          color: CrickSenseColors.textPrimary,
        ),
        iconTheme: const IconThemeData(color: CrickSenseColors.textPrimary),
      ),
      cardTheme: CardThemeData(
        color: CrickSenseColors.surfaceCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: CrickSenseColors.border, width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: CrickSenseColors.primaryGreen,
          foregroundColor: Colors.black,
          elevation: 2,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: GoogleFonts.outfit(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: CrickSenseColors.textPrimary,
          side: const BorderSide(color: CrickSenseColors.border, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: GoogleFonts.outfit(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: CrickSenseColors.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: CrickSenseColors.border, width: 1),
        ),
      ),
      textTheme: baseTextTheme.copyWith(
        displayLarge: GoogleFonts.outfit(
          fontSize: 34,
          fontWeight: FontWeight.w800,
          color: CrickSenseColors.textPrimary,
        ),
        headlineMedium: GoogleFonts.outfit(
          fontSize: 22,
          fontWeight: FontWeight.bold,
          color: CrickSenseColors.textPrimary,
        ),
        titleLarge: GoogleFonts.outfit(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: CrickSenseColors.textPrimary,
        ),
        titleMedium: GoogleFonts.outfit(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: CrickSenseColors.textPrimary,
        ),
        bodyLarge: GoogleFonts.inter(
          fontSize: 15,
          color: CrickSenseColors.textPrimary,
        ),
        bodyMedium: GoogleFonts.inter(
          fontSize: 13,
          color: CrickSenseColors.textSecondary,
        ),
        labelLarge: GoogleFonts.outfit(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
          color: CrickSenseColors.textPrimary,
        ),
      ),
    );
  }
}
