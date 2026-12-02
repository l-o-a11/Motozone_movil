import 'package:flutter/material.dart';

class MotoColors {
  static const Color electricBlue = Color(0xFF2F2FE4);
  static const Color deepBlue = Color(0xFF162E93);
  static const Color darkBlue = Color(0xFF1A1953);
  static const Color voidBlack = Color(0xFF080616);
  static const Color cardSurface = Color(0xFF100E2B);
}

ThemeData buildMotoTheme() {
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: MotoColors.voidBlack,
    colorScheme: const ColorScheme.dark(
      primary: MotoColors.electricBlue,
      secondary: MotoColors.deepBlue,
      surface: MotoColors.darkBlue,
      onPrimary: Colors.white,
      onSecondary: Colors.white,
      onSurface: Colors.white,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xE6080616),
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: Colors.white,
        fontSize: 18,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.1,
      ),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Color(0xF0080616),
      indicatorColor: Color(0x472F2FE4),
    ),
  );
}
