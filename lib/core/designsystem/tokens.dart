import 'package:flutter/material.dart';

import 'package:venturex/core/theme.dart';

export 'package:venturex/core/theme.dart' show VxColors, VxSpacing;

/// Design tokens shared by every redesigned screen.
///
/// Values stay deliberately small and semantic: screens should ask for
/// "section spacing" or a "hero radius" rather than raw pixel numbers.
class VxTokens {
  VxTokens._();

  static const double space3xs = 2;
  static const double space2xs = 4;
  static const double spaceXs = VxSpacing.xs;
  static const double spaceSm = VxSpacing.sm;
  static const double spaceMd = VxSpacing.md;
  static const double spaceLg = VxSpacing.lg;
  static const double spaceXl = VxSpacing.xl;
  static const double spaceXxl = VxSpacing.xxl;

  static const double hitTarget = 48;
  static const double compactHitTarget = 40;
  static const double heroHeight = 190;
  static const double maxContentWidth = 1180;

  static const double textScaleCeiling = 2.0;

  static Color surface(BuildContext context) =>
      Theme.of(context).colorScheme.surface;

  static Color surfaceTonal(BuildContext context) => Theme.of(context)
      .colorScheme
      .surfaceContainerHighest
      .withValues(alpha: 0.86);

  static Color onSurface(BuildContext context) =>
      Theme.of(context).colorScheme.onSurface;

  static Color muted(BuildContext context) =>
      Theme.of(context).colorScheme.onSurfaceVariant;

  static Color outline(BuildContext context) => Theme.of(context)
      .colorScheme
      .outline
      .withValues(alpha: Theme.of(context).brightness == Brightness.dark ? 0.24 : 0.12);

  static Color primary(BuildContext context) =>
      Theme.of(context).colorScheme.primary;

  /// Foreground for always-dark olive/forest branded surfaces. The brand
  /// gradient stays dark in both themes, so `onPrimary` (which flips with the
  /// scheme) is deliberately not used here.
  static Color onBrand(BuildContext context) => VxColors.ivory;

  static Color positive(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? VxColors.positiveBright
          : VxColors.positive;

  static Color negative(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? VxColors.negativeBright
          : VxColors.negative;

  static Color warning(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? VxColors.warningBright
          : VxColors.warning;

  static Color forVerdict(BuildContext context, String verdict) {
    final value = verdict.toLowerCase();
    if (value == 'go') return positive(context);
    if (value == 'tweak') return warning(context);
    return negative(context);
  }

  static Color forSentiment(BuildContext context, double score) {
    if (score > 0.15) return positive(context);
    if (score < -0.15) return negative(context);
    return warning(context);
  }
}

/// Type scale helpers that respect the ambient theme and large-text settings.
class VxType {
  VxType._();

  static TextStyle hero(BuildContext context, {Color? color}) => Theme.of(context)
      .textTheme
      .displaySmall!
      .copyWith(color: color, fontWeight: FontWeight.w800, letterSpacing: -0.8);

  static TextStyle title(BuildContext context, {Color? color}) => Theme.of(context)
      .textTheme
      .headlineSmall!
      .copyWith(color: color, fontWeight: FontWeight.w700, letterSpacing: -0.4);

  static TextStyle section(BuildContext context, {Color? color}) => Theme.of(context)
      .textTheme
      .titleLarge!
      .copyWith(color: color, fontWeight: FontWeight.w700, letterSpacing: -0.2);

  static TextStyle cardTitle(BuildContext context, {Color? color}) => Theme.of(context)
      .textTheme
      .titleMedium!
      .copyWith(color: color, fontWeight: FontWeight.w700);

  static TextStyle body(BuildContext context, {Color? color}) =>
      Theme.of(context).textTheme.bodyMedium!.copyWith(color: color, height: 1.45);

  static TextStyle caption(BuildContext context, {Color? color}) =>
      Theme.of(context).textTheme.bodySmall!.copyWith(color: color, height: 1.4);

  static TextStyle label(BuildContext context, {Color? color}) => Theme.of(context)
      .textTheme
      .labelLarge!
      .copyWith(color: color, fontWeight: FontWeight.w700);

  static TextStyle metric(BuildContext context, {Color? color}) => Theme.of(context)
      .textTheme
      .displaySmall!
      .copyWith(color: color, fontWeight: FontWeight.w800, letterSpacing: -1);
}
