import 'package:flutter/material.dart';

/// Brand palette matching the polished Compose redesign.
class VxColors {
  VxColors._();

  static const Color primary = Color(0xFF4F46E5);
  static const Color secondary = Color(0xFF7C3AED);
  static const Color tertiary = Color(0xFF0D9488);
  static const Color brandStart = Color(0xFF4F46E5);
  static const Color brandMid = Color(0xFF7C3AED);
  static const Color brandEnd = Color(0xFFDB2777);
  static const Color brandSoft = Color(0xFFEEF2FF);
  static const Color canvas = Color(0xFFF6F7FB);
  static const Color ink = Color(0xFF111827);
  static const Color muted = Color(0xFF64748B);

  static const Color positive = Color(0xFF047857);
  static const Color positiveBright = Color(0xFF10B981);
  static const Color positiveContainer = Color(0xFFD1FAE5);
  static const Color negative = Color(0xFFB91C1C);
  static const Color negativeBright = Color(0xFFEF4444);
  static const Color negativeContainer = Color(0xFFFEE2E2);
  static const Color warning = Color(0xFFB45309);
  static const Color warningBright = Color(0xFFF59E0B);
  static const Color warningContainer = Color(0xFFFEF3C7);
  static const Color star = Color(0xFFF59E0B);

  static const LinearGradient brandGradient = LinearGradient(
    colors: [brandStart, brandMid, brandEnd],
  );

  static const LinearGradient coolGradient = LinearGradient(
    colors: [Color(0xFF312E81), Color(0xFF6D28D9), Color(0xFF9D174D)],
  );

  static Color categoryColor(String category) {
    switch (category.trim().toLowerCase()) {
      case 'edtech':
        return const Color(0xFF4F46E5);
      case 'fintech':
        return const Color(0xFF059669);
      case 'food delivery':
        return const Color(0xFFEA580C);
      case 'healthtech':
        return const Color(0xFFE11D48);
      case 'e-commerce':
        return const Color(0xFF7C3AED);
      case 'mobility':
        return const Color(0xFF0284C7);
      case 'saas':
        return const Color(0xFF0D9488);
      default:
        return const Color(0xFF475569);
    }
  }

  static Color sentimentColor(double score) {
    if (score > 0.15) return positiveBright;
    if (score < -0.15) return negativeBright;
    return warningBright;
  }

  static Color verdictColor(String verdict) {
    switch (verdict.toLowerCase()) {
      case 'go':
        return positiveBright;
      case 'tweak':
        return warningBright;
      default:
        return negativeBright;
    }
  }
}

class VxSpacing {
  VxSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;
}

ThemeData buildVxTheme({
  Brightness brightness = Brightness.light,
  ColorScheme? colorScheme,
}) {
  final scheme = colorScheme ??
      ColorScheme.fromSeed(
        seedColor: VxColors.primary,
        brightness: brightness,
        primary: VxColors.primary,
        secondary: VxColors.secondary,
        tertiary: VxColors.tertiary,
        surface: brightness == Brightness.dark
            ? const Color(0xFF0B1020)
            : VxColors.canvas,
        error: VxColors.negative,
      );
  final isDark = scheme.brightness == Brightness.dark;

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    fontFamily: 'Roboto',
    textTheme: const TextTheme(
      displayLarge: TextStyle(
          fontSize: 48, height: 54 / 48, fontWeight: FontWeight.bold, letterSpacing: -1.5),
      displayMedium: TextStyle(
          fontSize: 40, height: 46 / 40, fontWeight: FontWeight.bold, letterSpacing: -1.2),
      headlineMedium: TextStyle(
          fontSize: 28, height: 34 / 28, fontWeight: FontWeight.bold, letterSpacing: -0.5),
      headlineSmall: TextStyle(
          fontSize: 24, height: 31 / 24, fontWeight: FontWeight.w600, letterSpacing: -0.3),
      titleMedium: TextStyle(fontSize: 18, height: 24 / 18, fontWeight: FontWeight.w600),
      titleSmall: TextStyle(fontSize: 16, height: 22 / 16, fontWeight: FontWeight.w500),
      bodyLarge: TextStyle(fontSize: 16, height: 24 / 16),
      bodyMedium: TextStyle(fontSize: 14, height: 21 / 14),
      bodySmall: TextStyle(fontSize: 12, height: 17 / 12),
      labelLarge: TextStyle(fontSize: 14, height: 20 / 14, fontWeight: FontWeight.w600),
      labelMedium: TextStyle(
          fontSize: 12, height: 16 / 12, fontWeight: FontWeight.w600, letterSpacing: 0.3),
      labelSmall: TextStyle(
          fontSize: 11, height: 15 / 11, fontWeight: FontWeight.w500, letterSpacing: 0.2),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        minimumSize: const Size.fromHeight(54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      elevation: 0,
      backgroundColor: isDark ? scheme.surfaceContainer : Colors.white,
      indicatorColor: isDark
          ? scheme.primaryContainer
          : VxColors.brandSoft,
      iconTheme: WidgetStateProperty.resolveWith<IconThemeData?>((states) {
        return IconThemeData(
          color: states.contains(WidgetState.selected)
              ? scheme.primary
              : scheme.onSurfaceVariant,
        );
      }),
      labelTextStyle: WidgetStateProperty.resolveWith<TextStyle?>((states) {
        return TextStyle(
          color: states.contains(WidgetState.selected)
              ? scheme.primary
              : scheme.onSurfaceVariant,
          fontSize: 11,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
        );
      }),
    ),
  );
}
