import 'package:flutter/material.dart';

// Colors taken from the app icon.
const kPrimary = Color(0xFF0F766E);

const kBg = Color(0xFFF8FAFC);

const kSafe = Color(0xFF059669);

const kUnsafe = Color(0xFFDC2626);

const kMay = Color(0xFFD97706);

const kTealMid = Color(0xFF0D9488);

const kTealLight = Color(0xFF14B8A6);

const kTealDark = Color(0xFF115E59);

const kNavy = Color(0xFF1E293B);

const kLeaf = Color(0xFFFEF08A);

const kAmber = Color(0xFFF59E0B);

// Text colors used on top of the dark gradient (splash, headers).
const kTextPrimary = Colors.white;
const kTextSecondary = Color(0xCCFFFFFF);

// Dark mode surfaces.
const kDarkBg = Color(0xFF0B1220);
const kDarkCard = Color(0xFF152033);
const kDarkBorder = Color(0xFF263349);

const kHeaderGradient = LinearGradient(
  begin: Alignment.topRight,
  end: Alignment.bottomLeft,
  colors: [kTealMid, kTealDark, kNavy],
);

// Builds the light or dark theme of the app.
ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: ColorScheme.fromSeed(
      seedColor: kPrimary,
      brightness: brightness,
    ),
    scaffoldBackgroundColor: dark ? kDarkBg : kBg,
    appBarTheme: const AppBarTheme(
      backgroundColor: kPrimary,
      foregroundColor: Colors.white,
    ),
  );
}

// Colors that change with light / dark mode.
extension AppColorsX on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  Color get cardBg => isDark ? kDarkCard : Colors.white;

  Color get borderCol => isDark ? kDarkBorder : const Color(0xFFE2E8F0);

  Color get textMain =>
      isDark ? const Color(0xFFE2E8F0) : const Color(0xFF334155);

  Color get textSub =>
      isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

  Color get selectedBg =>
      isDark ? const Color(0xFF123A35) : const Color(0xFFECFDF5);

  // Brighter teal for text/icons on dark surfaces.
  Color get accent => isDark ? kTealLight : kPrimary;
}
