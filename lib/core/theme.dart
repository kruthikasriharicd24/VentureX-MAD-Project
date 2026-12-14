import 'package:flutter/material.dart';

/// VentureX editorial palette.
///
/// Light palette is derived from the MOYA reference (warm ivory, beige, olive).
/// The dark palette is derived from the KOH reference (near-black charcoal with
/// warm stone overlays). All names used by existing screens are retained so
/// the visual refresh does not break working business logic.
class VxColors {
  VxColors._();

  static const Color ivory = Color(0xFFF5F0E6);
  static const Color beige = Color(0xFFE8DFD0);
  static const Color olive = Color(0xFF343D2C);
  static const Color forest = Color(0xFF45543C);
  static const Color sage = Color(0xFFA5AD96);
  static const Color charcoal = Color(0xFF25251F);
  static const Color paper = Color(0xFFFFFFFF);
  static const Color stone = Color(0xFFCBC5B9);
  static const Color parchment = Color(0xFFDDD2BF);
  static const Color night = Color(0xFF0E0E0E);

  static const Color primary = olive;
  static const Color secondary = forest;
  static const Color tertiary = Color(0xFF8C6A4A);
  static const Color brandStart = olive;
  static const Color brandMid = forest;
  static const Color brandEnd = Color(0xFF6B7559);
  static const Color brandSoft = beige;
  static const Color canvas = ivory;
  static const Color ink = charcoal;
  static const Color muted = Color(0xFF6F6B5F);

  static const Color positive = Color(0xFF3E5B39);
  static const Color positiveBright = Color(0xFF9FBE86);
  static const Color positiveContainer = Color(0xFFE2E9D8);
  static const Color negative = Color(0xFF8B4A3F);
  static const Color negativeBright = Color(0xFFD79A8D);
  static const Color negativeContainer = Color(0xFFF2E2DD);
  static const Color warning = Color(0xFF8A6A33);
  static const Color warningBright = Color(0xFFD9BC7C);
  static const Color warningContainer = Color(0xFFF3E9D2);
  static const Color star = Color(0xFFA9823C);

  static const LinearGradient brandGradient = LinearGradient(
    colors: [brandStart, brandMid, brandEnd],
  );

  /// Immersive dark treatment inspired by the KOH reference.
  static const LinearGradient coolGradient = LinearGradient(
    colors: [night, olive, Color(0xFF6B7258)],
  );

  static Color categoryColor(String category) {
    switch (category.trim().toLowerCase()) {
      case 'edtech':
        return const Color(0xFF45543C);
      case 'fintech':
        return const Color(0xFF6B7258);
      case 'food delivery':
        return const Color(0xFF8C6A4A);
      case 'healthtech':
        return const Color(0xFF7A8B72);
      case 'e-commerce':
        return const Color(0xFF8C7B61);
      case 'mobility':
        return const Color(0xFF5C6B5A);
      case 'saas':
        return const Color(0xFF343D2C);
      default:
        return const Color(0xFF6F6B5F);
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
  final isDark = brightness == Brightness.dark;
  final scheme = colorScheme ??
      ColorScheme.fromSeed(
        seedColor: VxColors.olive,
        brightness: brightness,
        primary: isDark ? VxColors.sage : VxColors.olive,
        secondary: isDark ? VxColors.stone : VxColors.forest,
        tertiary: VxColors.tertiary,
        surface: isDark ? const Color(0xFF171714) : VxColors.ivory,
        onSurface: isDark ? VxColors.stone : VxColors.charcoal,
        error: isDark ? VxColors.negativeBright : VxColors.negative,
      );

  const displayFont = 'Fraunces';
  const bodyFont = 'DMSans';

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    fontFamily: bodyFont,
    fontFamilyFallback: const ['Segoe UI', 'sans-serif'],
    textTheme: TextTheme(
      displayLarge: TextStyle(
          fontFamily: displayFont,
          fontSize: 48,
          height: 54 / 48,
          fontWeight: FontWeight.w500,
          letterSpacing: -1.5),
      displayMedium: TextStyle(
          fontFamily: displayFont,
          fontSize: 40,
          height: 46 / 40,
          fontWeight: FontWeight.w500,
          letterSpacing: -1.2),
      displaySmall: TextStyle(
          fontFamily: displayFont,
          fontSize: 34,
          height: 40 / 34,
          fontWeight: FontWeight.w500,
          letterSpacing: -0.9),
      headlineLarge: TextStyle(
          fontFamily: displayFont,
          fontSize: 32,
          height: 38 / 32,
          fontWeight: FontWeight.w500),
      headlineMedium: TextStyle(
          fontFamily: displayFont,
          fontSize: 28,
          height: 34 / 28,
          fontWeight: FontWeight.w500,
          letterSpacing: -0.5),
      headlineSmall: TextStyle(
          fontFamily: displayFont,
          fontSize: 24,
          height: 31 / 24,
          fontWeight: FontWeight.w500,
          letterSpacing: -0.3),
      titleLarge: TextStyle(
          fontFamily: displayFont,
          fontSize: 22,
          height: 28 / 22,
          fontWeight: FontWeight.w500),
      titleMedium: TextStyle(
          fontFamily: bodyFont,
          fontSize: 17,
          height: 24 / 17,
          fontWeight: FontWeight.w600),
      titleSmall: TextStyle(
          fontFamily: bodyFont,
          fontSize: 15,
          height: 22 / 15,
          fontWeight: FontWeight.w600),
      bodyLarge: const TextStyle(fontSize: 16, height: 24 / 16),
      bodyMedium: const TextStyle(fontSize: 14, height: 21 / 14),
      bodySmall: const TextStyle(fontSize: 12, height: 17 / 12),
      labelLarge: const TextStyle(
          fontSize: 14, height: 20 / 14, fontWeight: FontWeight.w600),
      labelMedium: const TextStyle(
          fontSize: 12, height: 16 / 12, fontWeight: FontWeight.w600,
          letterSpacing: 0.3),
      labelSmall: const TextStyle(
          fontSize: 11, height: 15 / 11, fontWeight: FontWeight.w500,
          letterSpacing: 0.2),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        minimumSize: const Size.fromHeight(54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      elevation: 0,
      backgroundColor: isDark
          ? const Color(0xFF1E1E1A)
          : VxColors.paper.withValues(alpha: 0.94),
      indicatorColor: isDark ? VxColors.olive : VxColors.beige,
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
          color: scheme.primary, fontWeight: FontWeight.w700, fontSize: 12),
      unselectedLabelTextStyle: TextStyle(
          color: scheme.onSurfaceVariant,
          fontWeight: FontWeight.w500,
          fontSize: 12),
      indicatorColor: scheme.primaryContainer,
      elevation: 0,
    ),
    appBarTheme: AppBarTheme(
      centerTitle: false,
      backgroundColor: scheme.surface.withValues(alpha: 0.94),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 1,
      titleTextStyle: TextStyle(
        fontFamily: displayFont,
        color: scheme.onSurface,
        fontSize: 21,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.3,
      ),
      iconTheme: IconThemeData(color: scheme.onSurface),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: isDark ? const Color(0xFF20201C) : VxColors.paper,
      surfaceTintColor: Colors.transparent,
      margin: const EdgeInsets.all(8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(
            color: scheme.outline.withValues(alpha: isDark ? 0.18 : 0.10)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: isDark ? const Color(0xFF24241F) : VxColors.paper,
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: scheme.outline.withValues(alpha: 0.35)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: scheme.outline.withValues(alpha: 0.35)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: scheme.primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: scheme.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: scheme.error, width: 2),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: isDark
          ? VxColors.olive.withValues(alpha: 0.6)
          : VxColors.beige.withValues(alpha: 0.7),
      selectedColor: isDark ? VxColors.forest : VxColors.olive,
      labelStyle: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
      secondaryLabelStyle: TextStyle(color: scheme.onPrimary),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      side: BorderSide(color: scheme.outline.withValues(alpha: 0.12)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      modalBackgroundColor: scheme.surface,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      titleTextStyle: TextStyle(
        fontFamily: displayFont,
        color: scheme.onSurface,
        fontSize: 22,
        fontWeight: FontWeight.w600,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: isDark ? const Color(0xFF30302A) : VxColors.charcoal,
      contentTextStyle: const TextStyle(color: VxColors.ivory, fontSize: 13),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    dividerTheme: DividerThemeData(
      color: scheme.outline.withValues(alpha: 0.14),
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
      extendedPadding: const EdgeInsets.symmetric(horizontal: 22),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    listTileTheme: ListTileThemeData(
      minLeadingWidth: 36,
      contentPadding:
          const EdgeInsets.symmetric(horizontal: VxSpacing.md, vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      titleTextStyle: TextStyle(
          color: scheme.onSurface, fontSize: 15, fontWeight: FontWeight.w600),
      subtitleTextStyle:
          TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF30302A) : VxColors.charcoal,
        borderRadius: BorderRadius.circular(8),
      ),
      textStyle: const TextStyle(color: VxColors.ivory, fontSize: 12),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    ),
  );
}
