import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const bg = Color(0xFF0D0E11);
  static const surface = Color(0xFF14151A);
  static const card = Color(0xFF1A1B22);
  static const border = Color(0xFF252730);
  static const blue = Color(0xFF4A90E2);
  static const blueDim = Color(0xFF182A44);
  static const textPrimary = Color(0xFFECEDF2);
  static const textSecondary = Color(0xFF7C8090);
  static const textDim = Color(0xFF3E414D);
  static const green = Color(0xFF3DD68C);
  static const red = Color(0xFFF05252);
  static const amber = Color(0xFFF5A623);
  static const gold = Color(0xFFFFD055);
}

class AppTheme {
  static ThemeData get dark {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.bg,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.blue,
        surface: AppColors.surface,
        background: AppColors.bg,
      ),
      textTheme: GoogleFonts.dmSansTextTheme(ThemeData.dark().textTheme).apply(
        bodyColor: AppColors.textPrimary,
        displayColor: AppColors.textPrimary,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.blue,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          padding: const EdgeInsets.symmetric(vertical: 16),
          textStyle: GoogleFonts.dmSans(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.card,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.blue, width: 1.5),
        ),
        hintStyle: const TextStyle(color: AppColors.textSecondary),
        labelStyle: const TextStyle(color: AppColors.textSecondary),
      ),
      cardColor: AppColors.card,
      dividerColor: AppColors.border,
    );
  }
}

class AppStrings {
  static const appName = 'StakeUp';
  static const stakeAndStart = 'Stake & Start';
  static const completeTask = 'Complete Task';
  static const abandonSession = 'Abandon';
  static const confirmQuit = 'Confirm Quit';
  static const keepGoing = 'Keep Going';
}

const double kDefaultPadding = 20.0;
const double kCardRadius = 16.0;
const double kBtnRadius = 14.0;
