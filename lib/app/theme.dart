import 'package:flutter/material.dart';

class MediMateTheme {
  // Brand colors
  static const Color primaryGreen = Color(0xFF2E7D6F);
  static const Color primaryGreenLight = Color(0xFF4DB6A4);
  static const Color primaryGreenDark = Color(0xFF1B5E50);
  static const Color accentCoral = Color(0xFFE57373);
  static const Color accentAmber = Color(0xFFFFB74D);
  static const Color successGreen = Color(0xFF66BB6A);
  static const Color surfaceWhite = Color(0xFFF8FAF9);
  static const Color cardWhite = Color(0xFFFFFFFF);
  static const Color textDark = Color(0xFF1A2E2A);
  static const Color textMedium = Color(0xFF5A6E6A);
  static const Color textLight = Color(0xFF8A9E9A);
  static const Color backgroundGreenTint = Color(0xFFF0F7F5);
  static const Color streakOrange = Color(0xFFFF8A65);
  static const Color streakGold = Color(0xFFFFD54F);

  static ThemeData get lightTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: primaryGreen,
      brightness: Brightness.light,
      primary: primaryGreen,
      onPrimary: Colors.white,
      primaryContainer: const Color(0xFFB2DFDB),
      onPrimaryContainer: primaryGreenDark,
      secondary: primaryGreenLight,
      onSecondary: Colors.white,
      secondaryContainer: const Color(0xFFE0F2F1),
      onSecondaryContainer: primaryGreenDark,
      error: accentCoral,
      onError: Colors.white,
      surface: surfaceWhite,
      onSurface: textDark,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: backgroundGreenTint,
      cardTheme: CardThemeData(
        elevation: 0,
        color: cardWhite,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: backgroundGreenTint,
        foregroundColor: textDark,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: 'Outfit',
          fontSize: 22,
          fontWeight: FontWeight.w600,
          color: textDark,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryGreen,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Outfit',
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryGreen,
          side: const BorderSide(color: primaryGreen, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Outfit',
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primaryGreen,
          textStyle: const TextStyle(
            fontFamily: 'Outfit',
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: textLight.withValues(alpha: 0.3)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: textLight.withValues(alpha: 0.3)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primaryGreen, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        labelStyle: TextStyle(color: textMedium),
        hintStyle: TextStyle(color: textLight),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: const Color(0xFFE0F2F1),
        selectedColor: primaryGreen,
        labelStyle: const TextStyle(fontFamily: 'Outfit', fontSize: 13),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: Colors.white,
        selectedItemColor: primaryGreen,
        unselectedItemColor: textLight,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
        selectedLabelStyle: const TextStyle(
          fontFamily: 'Outfit',
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: const TextStyle(
          fontFamily: 'Outfit',
          fontSize: 12,
          fontWeight: FontWeight.w400,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: primaryGreen.withValues(alpha: 0.15),
        elevation: 3,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return TextStyle(
              fontFamily: 'Outfit',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: primaryGreen,
            );
          }
          return TextStyle(
            fontFamily: 'Outfit',
            fontSize: 12,
            fontWeight: FontWeight.w400,
            color: textLight,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return IconThemeData(color: primaryGreen, size: 24);
          }
          return IconThemeData(color: textLight, size: 24);
        }),
      ),
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      textTheme: const TextTheme(
        displayLarge: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w700),
        displayMedium: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w700),
        displaySmall: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w600),
        headlineLarge: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w600),
        headlineMedium: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w600),
        headlineSmall: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w600),
        titleLarge: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w600),
        titleMedium: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w500),
        titleSmall: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w500),
        bodyLarge: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w400),
        bodyMedium: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w400),
        bodySmall: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w400),
        labelLarge: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w600),
        labelMedium: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w500),
        labelSmall: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w500),
      ),
    );
  }

  static ThemeData get darkTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: primaryGreen,
      brightness: Brightness.dark,
      primary: primaryGreenLight,
      onPrimary: Colors.black,
      secondary: primaryGreen,
      error: accentCoral,
      surface: const Color(0xFF1A2E2A),
      onSurface: const Color(0xFFE0F2F1),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: const Color(0xFF0F1F1C),
      textTheme: const TextTheme(
        displayLarge: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w700),
        displayMedium: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w700),
        displaySmall: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w600),
        headlineLarge: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w600),
        headlineMedium: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w600),
        headlineSmall: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w600),
        titleLarge: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w600),
        titleMedium: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w500),
        titleSmall: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w500),
        bodyLarge: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w400),
        bodyMedium: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w400),
        bodySmall: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w400),
        labelLarge: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w600),
        labelMedium: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w500),
        labelSmall: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w500),
      ),
    );
  }
}
