import 'package:flutter/material.dart';

/// Brand palette matching the polished Compose redesign.
class VxColors {
  VxColors._();

  static const Color primary = Color(0xFF0F766E);
  static const Color secondary = Color(0xFF1D4ED8);
  static const Color tertiary = Color(0xFFB45309);
  static const Color brandStart = Color(0xFF0F766E);
  static const Color brandMid = Color(0xFF0284C7);
  static const Color brandEnd = Color(0xFF4F46E5);
  static const Color brandSoft = Color(0xFFECFEFF);
  static const Color canvas = Color(0xFFF3F7F9);
  static const Color ink = Color(0xFF0B1220);
  static const Color muted = Color(0xFF526174);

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
    colors: [Color(0xFF071426), Color(0xFF0F766E), Color(0xFF1D4ED8)],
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
    // Roboto ships with Android; fall back to the platform UI font elsewhere.
    // No font assets are bundled, keeping the build fully offline.
    fontFamily: 'Roboto',
    fontFamilyFallback: const ['Segoe UI', ' sans-serif'],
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
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: scheme.surface,
      selectedIconTheme: IconThemeData(color: scheme.primary, size: 24),
      unselectedIconTheme:
          IconThemeData(color: scheme.onSurfaceVariant, size: 24),
      selectedLabelTextStyle: TextStyle(
        color: scheme.primary,
        fontWeight: FontWeight.w700,
        fontSize: 12,
      ),
      unselectedLabelTextStyle: TextStyle(
        color: scheme.onSurfaceVariant,
        fontWeight: FontWeight.w500,
        fontSize: 12,
      ),
      indicatorColor: scheme.primaryContainer,
      elevation: 0,
    ),
    appBarTheme: AppBarTheme(
      centerTitle: false,
      backgroundColor: scheme.surface.withValues(alpha: 0.92),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 1,
      titleTextStyle: TextStyle(
        color: scheme.onSurface,
        fontSize: 21,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
      ),
      iconTheme: IconThemeData(color: scheme.onSurface),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: scheme.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      margin: const EdgeInsets.all(8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: scheme.outline.withValues(alpha: 0.10)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: isDark ? scheme.surfaceContainerHighest : Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: scheme.outline.withValues(alpha: 0.35)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: scheme.outline.withValues(alpha: 0.35)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: scheme.primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: scheme.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: scheme.error, width: 2),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: scheme.surfaceContainerHighest.withValues(alpha: 0.55),
      selectedColor: scheme.primaryContainer,
      labelStyle: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
      secondaryLabelStyle: TextStyle(color: scheme.onPrimaryContainer),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      side: BorderSide(color: scheme.outline.withValues(alpha: 0.12)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      modalBackgroundColor: scheme.surface,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      titleTextStyle: TextStyle(
        color: scheme.onSurface,
        fontSize: 20,
        fontWeight: FontWeight.w700,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: isDark ? scheme.surfaceContainerHighest : scheme.inverseSurface,
      contentTextStyle: TextStyle(
        color: isDark ? scheme.onSurface : scheme.onInverseSurface,
        fontSize: 13,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    dividerTheme: DividerThemeData(
      color: scheme.outline.withValues(alpha: 0.12),
      thickness: 1,
      space: 1,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: scheme.primary,
      linearTrackColor: scheme.primary.withValues(alpha: 0.12),
      circularTrackColor: scheme.primary.withValues(alpha: 0.12),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
      elevation: 2,
      extendedPadding: const EdgeInsets.symmetric(horizontal: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    listTileTheme: ListTileThemeData(
      minLeadingWidth: 36,
      contentPadding:
          const EdgeInsets.symmetric(horizontal: VxSpacing.md, vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      titleTextStyle: TextStyle(
        color: scheme.onSurface,
        fontSize: 15,
        fontWeight: FontWeight.w600,
      ),
      subtitleTextStyle: TextStyle(
        color: scheme.onSurfaceVariant,
        fontSize: 12,
      ),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: isDark ? scheme.surfaceContainerHighest : scheme.inverseSurface,
        borderRadius: BorderRadius.circular(8),
      ),
      textStyle: TextStyle(
        color: isDark ? scheme.onSurface : scheme.onInverseSurface,
        fontSize: 12,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    ),
  );
}
