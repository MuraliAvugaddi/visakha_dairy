// theme.dart — colours and look. The colours come from the Visakha Dairy logo: royal blue, green leaves, a little red.
// Big text and big buttons: many users are not used to apps.
import 'package:flutter/material.dart';

class Brand {
  static const blue = Color(0xFF1E3CB4);
  static const blueDark = Color(0xFF142A86);
  static const blueSoft = Color(0xFFE9EDFB);
  static const green = Color(0xFF2E8B3E);
  static const amber = Color(0xFFD98A00);
  static const red = Color(0xFFD23B3B);
  static const bg = Color(0xFFF4F6FB);
  static const ink = Color(0xFF16213A);
  static const muted = Color(0xFF5E6A82);
  static const line = Color(0xFFE0E5F0);
  static const grey = Color(0xFF9AA3B8);
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: Brand.blue, primary: Brand.blue, secondary: Brand.green, surface: Colors.white);
  OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c, width: w));
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: Brand.bg,
    // Telugu falls back to the bundled Noto Sans Telugu font (English stays in the normal font)
    fontFamilyFallback: const ['NotoSansTelugu'],
    textTheme: ThemeData.light().textTheme.apply(bodyColor: Brand.ink, displayColor: Brand.ink, fontFamilyFallback: const ['NotoSansTelugu']),
    appBarTheme: const AppBarTheme(backgroundColor: Colors.white, foregroundColor: Brand.ink, elevation: 0, scrolledUnderElevation: 1, surfaceTintColor: Colors.white),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      border: border(Brand.line),
      enabledBorder: border(Brand.line),
      focusedBorder: border(Brand.blue, 2),
      errorBorder: border(Brand.red),
      focusedErrorBorder: border(Brand.red, 2),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: const Size(64, 52), textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(minimumSize: const Size(64, 52), textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
    ),
    chipTheme: ChipThemeData(selectedColor: Brand.blueSoft, backgroundColor: Colors.white, side: const BorderSide(color: Brand.line), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
    navigationBarTheme: NavigationBarThemeData(backgroundColor: Colors.white, indicatorColor: Brand.blueSoft, labelTextStyle: WidgetStateProperty.all(const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
  );
}
