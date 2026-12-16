import 'package:flutter/material.dart';

/// VentureX visual language.
///
/// The presentation reference is a dark fintech wallet: near-black canvas,
/// raised graphite cards, one neon-lime accent and oversized numeric type.
/// Those values live here as the default theme. The legacy editorial names are
/// kept so every screen and widget keeps compiling while it inherits the new
/// look instead of forking into a second component set.
class VxColors {
  VxColors._();

  // ---------- core canvas ----------
  static const Color night = Color(0xFF07090C);
  static const Color charcoal = Color(0xFF0B0E13);
  static const Color graphite = Color(0xFF121821);
  static const Color slate = Color(0xFF1A222C);

  /// Lime accent from the reference (balance card, primary action, FAB).
  static const Color lime = Color(0xFFC9FF4D);
  static const Color limeSoft = Color(0xFFE2FF9A);
  static const Color limeDeep = Color(0xFFA6E62E);

  static const Color chalk = Color(0xFFF4F7F1);
  static const Color smoke = Color(0xFF98A3AF);
  static const Color hairline = Color(0xFF242C37);

  // ---------- legacy names (kept for compatibility) ----------
  static const Color ivory = Color(0xFFF4F7F1);
  static const Color beige = Color(0xFFE9E7DE);
  static const Color olive = Color(0xFF243018);
  static const Color forest = Color(0xFF33421F);
  static const Color sage = Color(0xFFB7C9A2);
  static const Color paper = Color(0xFFFFFFFF);
  static const Color stone = Color(0xFFCBC9C0);
  static const Color parchment = Color(0xFFDDD8CB);

  static const Color primary = lime;
  static const Color secondary = Color(0xFF7FB2FF);
  static const Color tertiary = Color(0xFFB48CFF);
  static const Color brandStart = Color(0xFF0A0D11);
  static const Color brandMid = Color(0xFF141B10);
  static const Color brandEnd = Color(0xFF24330F);
  static const Color brandSoft = Color(0xFFE9F6CF);
  static const Color canvas = night;
  static const Color ink = chalk;
  static const Color muted = smoke;

  static const Color positive = Color(0xFF9BE86A);
  static const Color positiveBright = Color(0xFFB8FF7A);
  static const Color positiveContainer = Color(0xFF1B2A12);
  static const Color negative = Color(0xFFFF6B6B);
  static const Color negativeBright = Color(0xFFFF8A8A);
  static const Color negativeContainer = Color(0xFF2A1517);
  static const Color warning = Color(0xFFFFC861);
  static const Color warningBright = Color(0xFFFFD98A);
  static const Color warningContainer = Color(0xFF2A2011);
  static const Color star = Color(0xFFFFD166);

  /// Dark hero used behind page titles.
  static const LinearGradient brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0C100A), Color(0xFF161F12), Color(0xFF21300F)],
  );

  /// Immersive gradient for splash/auth.
  static const LinearGradient coolGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [night, Color(0xFF10160D), Color(0xFF1D2A10)],
  );

  /// Signature lime balance card from the reference.
  static const LinearGradient limeGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFE6FF8F), lime, Color(0xFF9FE32B)],
  );

  static Color categoryColor(String category) {
    switch (category.trim().toLowerCase()) {
      case 'edtech':
        return const Color(0xFF9BE86A);
      case 'fintech':
        return lime;
      case 'food delivery':
        return const Color(0xFFFFB86B);
      case 'healthtech':
        return const Color(0xFF6FE3C1);
      case 'e-commerce':
        return const Color(0xFFC9A6FF);
      case 'mobility':
        return const Color(0xFF7FB2FF);
      case 'saas':
        return const Color(0xFFFFD166);
      default:
        return smoke;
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
        seedColor: VxColors.lime,
        brightness: brightness,
        primary: isDark ? VxColors.lime : VxColors.olive,
        onPrimary: isDark ? VxColors.night : VxColors.paper,
        primaryContainer:
            isDark ? const Color(0xFF223312) : const Color(0xFFE7F3CE),
        onPrimaryContainer:
            isDark ? VxColors.limeSoft : const Color(0xFF1A2410),
        secondary: isDark ? VxColors.secondary : VxColors.forest,
        tertiary: VxColors.tertiary,
        surface: isDark ? VxColors.night : const Color(0xFFF7F8F3),
        onSurface: isDark ? VxColors.chalk : VxColors.charcoal,
        onSurfaceVariant: isDark ? VxColors.smoke : const Color(0xFF5D655C),
        outline: isDark ? VxColors.hairline : const Color(0xFFC9CCC2),
        surfaceContainerLow: isDark ? VxColors.charcoal : Colors.white,
        surfaceContainerHighest:
            isDark ? VxColors.slate : const Color(0xFFEFEFE7),
        error: isDark ? VxColors.negativeBright : const Color(0xFF9E2A2B),
      );

  // One geometric sans across the product: the reference has no serif.
  const displayFont = 'DMSans';
  const bodyFont = 'DMSans';

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    fontFamily: bodyFont,
    fontFamilyFallback: const ['Segoe UI', 'sans-serif'],
    textTheme: TextTheme(
      displayLarge: TextStyle(
          fontFamily: displayFont,
          fontSize: 46,
          height: 50 / 46,
          fontWeight: FontWeight.w800,
          letterSpacing: -1.8),
      displayMedium: TextStyle(
          fontFamily: displayFont,
          fontSize: 38,
          height: 42 / 38,
          fontWeight: FontWeight.w800,
          letterSpacing: -1.4),
      displaySmall: TextStyle(
          fontFamily: displayFont,
          fontSize: 32,
          height: 36 / 32,
          fontWeight: FontWeight.w800,
          letterSpacing: -1.1),
      headlineLarge: TextStyle(
          fontFamily: displayFont,
          fontSize: 30,
          height: 34 / 30,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.8),
      headlineMedium: TextStyle(
          fontFamily: displayFont,
          fontSize: 26,
          height: 31 / 26,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.6),
      headlineSmall: TextStyle(
          fontFamily: displayFont,
          fontSize: 22,
          height: 27 / 22,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4),
      titleLarge: TextStyle(
          fontFamily: displayFont,
          fontSize: 20,
          height: 26 / 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3),
      titleMedium: TextStyle(
          fontFamily: bodyFont,
          fontSize: 16,
          height: 22 / 16,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.1),
      titleSmall: TextStyle(
          fontFamily: bodyFont,
          fontSize: 14,
          height: 20 / 14,
          fontWeight: FontWeight.w700),
      bodyLarge: const TextStyle(fontSize: 16, height: 24 / 16),
      bodyMedium: const TextStyle(fontSize: 14, height: 21 / 14),
      bodySmall: const TextStyle(fontSize: 12, height: 17 / 12),
      labelLarge: const TextStyle(
          fontSize: 14, height: 20 / 14, fontWeight: FontWeight.w700),
      labelMedium: const TextStyle(
          fontSize: 12,
          height: 16 / 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3),
      labelSmall: const TextStyle(
          fontSize: 11,
          height: 15 / 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.4),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        minimumSize: const Size.fromHeight(54),
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 0,
        textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(54),
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: scheme.onSurface,
        side: BorderSide(color: scheme.outline.withValues(alpha: 0.7)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: isDark ? VxColors.lime : VxColors.forest,
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      elevation: 0,
      height: 68,
      backgroundColor: isDark ? VxColors.charcoal : VxColors.paper,
      indicatorColor: isDark ? VxColors.slate : VxColors.beige,
      iconTheme: WidgetStateProperty.resolveWith<IconThemeData?>((states) {
        return IconThemeData(
          color: states.contains(WidgetState.selected)
              ? (isDark ? VxColors.lime : scheme.primary)
              : scheme.onSurfaceVariant,
        );
      }),
      labelTextStyle: WidgetStateProperty.resolveWith<TextStyle?>((states) {
        return TextStyle(
          color: states.contains(WidgetState.selected)
              ? (isDark ? VxColors.lime : scheme.primary)
              : scheme.onSurfaceVariant,
          fontSize: 11,
          fontWeight:
              states.contains(WidgetState.selected) ? FontWeight.w800 : FontWeight.w600,
        );
      }),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: scheme.surface,
      selectedIconTheme: IconThemeData(color: scheme.primary, size: 24),
      unselectedIconTheme:
          IconThemeData(color: scheme.onSurfaceVariant, size: 24),
      selectedLabelTextStyle: TextStyle(
          color: scheme.primary, fontWeight: FontWeight.w800, fontSize: 12),
      unselectedLabelTextStyle: TextStyle(
          color: scheme.onSurfaceVariant,
          fontWeight: FontWeight.w600,
          fontSize: 12),
      indicatorColor: scheme.primaryContainer,
      elevation: 0,
    ),
    appBarTheme: AppBarTheme(
      centerTitle: false,
      backgroundColor: isDark
          ? VxColors.night.withValues(alpha: 0.92)
          : scheme.surface.withValues(alpha: 0.94),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 1,
      titleTextStyle: TextStyle(
        fontFamily: displayFont,
        color: scheme.onSurface,
        fontSize: 20,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
      ),
      iconTheme: IconThemeData(color: scheme.onSurface),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: isDark ? VxColors.graphite : VxColors.paper,
      surfaceTintColor: Colors.transparent,
      margin: const EdgeInsets.all(8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(
            color: scheme.outline.withValues(alpha: isDark ? 0.9 : 0.4)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: isDark ? VxColors.graphite : VxColors.paper,
      hintStyle: TextStyle(color: scheme.onSurfaceVariant.withValues(alpha: 0.8)),
      labelStyle: TextStyle(color: scheme.onSurfaceVariant),
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: scheme.outline.withValues(alpha: 0.8)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: scheme.outline.withValues(alpha: 0.8)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: scheme.primary, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: scheme.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: scheme.error, width: 1.6),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: isDark ? VxColors.slate : VxColors.beige,
      selectedColor: isDark ? VxColors.lime : VxColors.olive,
      labelStyle: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
      secondaryLabelStyle: TextStyle(color: scheme.onPrimary),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      side: BorderSide(color: scheme.outline.withValues(alpha: 0.6)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: isDark ? VxColors.graphite : scheme.surface,
      surfaceTintColor: Colors.transparent,
      modalBackgroundColor: isDark ? VxColors.graphite : scheme.surface,
      showDragHandle: true,
      dragHandleColor: scheme.onSurfaceVariant.withValues(alpha: 0.4),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: isDark ? VxColors.graphite : scheme.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      titleTextStyle: TextStyle(
        fontFamily: displayFont,
        color: scheme.onSurface,
        fontSize: 20,
        fontWeight: FontWeight.w800,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: isDark ? VxColors.slate : VxColors.charcoal,
      contentTextStyle: TextStyle(color: VxColors.chalk, fontSize: 13),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    dividerTheme: DividerThemeData(
      color: scheme.outline.withValues(alpha: 0.6),
      thickness: 1,
      space: 1,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: scheme.primary,
      linearTrackColor: scheme.primary.withValues(alpha: 0.14),
      circularTrackColor: scheme.primary.withValues(alpha: 0.14),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
      elevation: 0,
      extendedPadding: const EdgeInsets.symmetric(horizontal: 22),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    listTileTheme: ListTileThemeData(
      minLeadingWidth: 36,
      iconColor: scheme.onSurfaceVariant,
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
        color: isDark ? VxColors.slate : VxColors.charcoal,
        borderRadius: BorderRadius.circular(10),
      ),
      textStyle: const TextStyle(color: VxColors.chalk, fontSize: 12),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? scheme.onPrimary
            : scheme.onSurfaceVariant,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? scheme.primary
            : scheme.surfaceContainerHighest,
      ),
      trackOutlineColor:
          WidgetStatePropertyAll(scheme.outline.withValues(alpha: 0.6)),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? scheme.primary
              : Colors.transparent,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? scheme.onPrimary
              : scheme.onSurfaceVariant,
        ),
        side: WidgetStatePropertyAll(
          BorderSide(color: scheme.outline.withValues(alpha: 0.7)),
        ),
        textStyle: const WidgetStatePropertyAll(
          TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
        ),
      ),
    ),
  );
}
