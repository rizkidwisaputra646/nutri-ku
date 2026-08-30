import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  // ── Primary Brand: Vivid Spring Green ────────────────────────────────────
  static const primary       = Color(0xFF00C875);   // Bright spring green
  static const primaryDark   = Color(0xFF00A35E);   // Deep forest green
  static const primaryLight  = Color(0xFF4ADEAA);   // Light mint

  // ── Accent ────────────────────────────────────────────────────────────────
  static const accent        = Color(0xFFA8F07A);   // Lime green highlight
  static const accentYellow  = Color(0xFFFFE566);   // Warm yellow accent

  // ── Macro Colors (vivid, each distinct) ───────────────────────────────────
  static const macroProtein  = Color(0xFFFF6B6B);   // Coral red
  static const macroCarbs    = Color(0xFF4FC3F7);   // Clear sky blue
  static const macroFat      = Color(0xFFFFD54F);   // Amber yellow

  // ── Backgrounds ───────────────────────────────────────────────────────────
  static const background    = Color(0xFFF0FFF8);   // Fresh mint-tinted white
  static const surface       = Colors.white;

  // ── Text ──────────────────────────────────────────────────────────────────
  static const textDark      = Color(0xFF0D2B1A);   // Deep forest navy
  static const textMuted     = Color(0xFF6B7280);   // Neutral grey

  // ── Borders ───────────────────────────────────────────────────────────────
  static const borderLight   = Color(0xFFD1FAE5);   // Mint border
  static const borderSlate   = Color(0xFFE5E7EB);   // Neutral grey border

  // ── Gradients ─────────────────────────────────────────────────────────────
  static const primaryGradient = LinearGradient(
    colors: [Color(0xFF4ADEAA), Color(0xFF00C875)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const heroGradient = LinearGradient(
    colors: [Color(0xFF00C875), Color(0xFF009959)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const subtleGradient = LinearGradient(
    colors: [Color(0xFF00C875), Color(0xFF00A35E)],
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
  );
}

class AppStyles {
  static BoxDecoration cardDecoration = BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: AppColors.borderLight),
  );
}

class AppTheme {
  static ThemeData get light {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary),
      textTheme: GoogleFonts.plusJakartaSansTextTheme(),
    );
  }
}