import 'package:flutter/material.dart';
import 'package:galdi/core/theme/palette.dart';

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: dark ? Palette.teal : Palette.ocean,
    onPrimary: Colors.white,
    secondary: Palette.sun,
    onSecondary: Palette.oceanDark,
    tertiary: Palette.orange,
    onTertiary: Palette.oceanDark,
    error: Palette.orangeStrong,
    onError: Colors.white,
    surface: dark ? Palette.darkSurface : Colors.white,
    onSurface: dark ? const Color(0xFFE6EEF5) : Palette.oceanDark,
  );
  final background = dark ? Palette.darkBackground : Palette.background;
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: background,
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      foregroundColor: scheme.onSurface,
      elevation: 0,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Palette.sun,
        foregroundColor: Palette.oceanDark,
        minimumSize: const Size(64, 50),
        shape: shape,
        textStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: scheme.primary,
        minimumSize: const Size(64, 46),
        side: BorderSide(color: scheme.primary, width: 2.5),
        shape: shape,
        textStyle: const TextStyle(fontWeight: FontWeight.w800),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surface,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surface,
      indicatorColor: Palette.sun.withValues(alpha: 0.5),
    ),
  );
}
