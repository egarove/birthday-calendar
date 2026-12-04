import 'package:flutter/material.dart';

class AppTheme {
  static const primaryColor = Color(0xFFD93645);
  static const secundaryColor = Color(0xFFFFFFFF);
  static const surfaceColor = Color(0xFFFFF7EF);
  static const backgroundColor = Color(0xFFFFF7EF);
  static const errorColor = Color(0xFFB42335);
  static const textColor = Color(0xFF2D1A36);
  static const mutedTextColor = Color(0xFF756779);
  static const borderColor = Color(0xFFEBD4C4);
  static const buttonShadowColor = Color(0xFF9E2632);
  static const mutedButtonColor = Color(0xFFBAAEB0);
  static const accentYellowColor = Color(0xFFFFC42E);
  static const softRedColor = Color(0xFFFBE4E5);
  static const softPurpleColor = Color(0xFFE2D4FF);
  static const softBlueColor = Color(0xFFC9E8FF);
  static const softMintColor = Color(0xFFC6EEDF);
  static const softPeachColor = Color(0xFFFFD2C0);

  static ThemeData lightTheme() {
    return ThemeData(
      colorScheme: const ColorScheme.light(
        primary: primaryColor,
        onPrimary: Colors.white,
        secondary: accentYellowColor,
        onSecondary: textColor,
        surface: backgroundColor,
        onSurface: textColor,
        error: errorColor,
        onError: Colors.white,
      ),
      scaffoldBackgroundColor: backgroundColor,
      appBarTheme: AppBarTheme(
        backgroundColor: surfaceColor,
        foregroundColor: textColor,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: const TextStyle(
          color: textColor,
          fontSize: 17,
          fontWeight: FontWeight.w700,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          vertical: 15,
          horizontal: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: primaryColor, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: errorColor),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: errorColor, width: 1.5),
        ),
        errorStyle: const TextStyle(color: errorColor),
        labelStyle: const TextStyle(color: mutedTextColor),
        hintStyle: const TextStyle(color: mutedTextColor),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
          padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 24),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textColor,
          backgroundColor: Colors.white,
          side: const BorderSide(color: borderColor),
          shape: const StadiumBorder(),
        ),
      ),
      textTheme: const TextTheme(
        headlineLarge: TextStyle(color: textColor, fontWeight: FontWeight.bold),
        titleMedium: TextStyle(color: textColor, fontWeight: FontWeight.w600),
        bodyMedium: TextStyle(color: textColor),
        bodySmall: TextStyle(color: mutedTextColor),
      ),
      iconTheme: const IconThemeData(color: primaryColor),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: accentYellowColor,
        foregroundColor: textColor,
        elevation: 2,
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primaryColor,
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }
}
