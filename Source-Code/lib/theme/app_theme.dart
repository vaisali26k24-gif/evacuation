import 'package:material_ui/material_ui.dart';

abstract final class AppColors {
  static const modernBlue = Color(0xFF1565C0);
  static const deepBlue = Color(0xFF0D47A1);
  static const softBlue = Color(0xFFE8F1FC);
  static const emergencyRed = Color(0xFFD32F2F);
  static const softRed = Color(0xFFFDECEC);
  static const pureWhite = Color(0xFFFFFFFF);
  static const lightGrey = Color(0xFFF3F5F8);
  static const borderGrey = Color(0xFFE2E8F0);
  static const slateText = Color(0xFF1E293B);
  static const mutedText = Color(0xFF64748B);
}

abstract final class AppTheme {
  static ThemeData get light {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.modernBlue,
      onPrimary: AppColors.pureWhite,
      primaryContainer: AppColors.softBlue,
      onPrimaryContainer: AppColors.deepBlue,
      secondary: AppColors.emergencyRed,
      onSecondary: AppColors.pureWhite,
      secondaryContainer: AppColors.softRed,
      onSecondaryContainer: AppColors.emergencyRed,
      tertiary: AppColors.deepBlue,
      onTertiary: AppColors.pureWhite,
      error: AppColors.emergencyRed,
      onError: AppColors.pureWhite,
      surface: AppColors.pureWhite,
      onSurface: AppColors.slateText,
      onSurfaceVariant: AppColors.mutedText,
      outline: AppColors.borderGrey,
      surfaceContainerLowest: AppColors.pureWhite,
      surfaceContainerLow: AppColors.lightGrey,
      surfaceContainer: AppColors.lightGrey,
      surfaceContainerHigh: Color(0xFFEAEFF5),
      surfaceContainerHighest: AppColors.borderGrey,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.lightGrey,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.pureWhite,
        foregroundColor: AppColors.slateText,
        elevation: 0,
        scrolledUnderElevation: 0.5,
      ),
      cardTheme: const CardThemeData(
        color: AppColors.pureWhite,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(18)),
          side: BorderSide(color: AppColors.borderGrey),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.pureWhite,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.borderGrey),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.borderGrey),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.modernBlue, width: 1.6),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.modernBlue,
          foregroundColor: AppColors.pureWhite,
          minimumSize: const Size.fromHeight(50),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
    );
  }

  static ThemeData get dark {
    const background = Color(0xFF101820);
    const appBarSurface = Color(0xFF19232E);
    const contentSurface = Color(0xFFF5F7FA);
    const border = Color(0xFF344454);
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.modernBlue,
      secondary: AppColors.emergencyRed,
      brightness: Brightness.dark,
    ).copyWith(
      surface: contentSurface,
      onSurface: AppColors.slateText,
      onSurfaceVariant: AppColors.mutedText,
      outline: border,
      primary: const Color(0xFF90CAF9),
      onPrimary: const Color(0xFF002B50),
      primaryContainer: const Color(0xFF153D62),
      onPrimaryContainer: const Color(0xFFD7E9FF),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      appBarTheme: const AppBarTheme(
        backgroundColor: appBarSurface,
        foregroundColor: Color(0xFFE6EDF5),
        elevation: 0,
      ),
      cardTheme: const CardThemeData(
        color: Color(0xFFE9EEF5),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(18)),
          side: BorderSide(color: border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: contentSurface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF90CAF9), width: 1.6),
        ),
      ),
    );
  }
}
