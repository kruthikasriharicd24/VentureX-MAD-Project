import 'package:flutter/material.dart';

import 'package:venturex/core/designsystem/tokens.dart';

/// Shape and elevation language for the redesigned Flutter UI.
class VxRadius {
  VxRadius._();

  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 28;
  static const double pill = 999;

  static BorderRadius get xsAll => BorderRadius.circular(xs);
  static BorderRadius get smAll => BorderRadius.circular(sm);
  static BorderRadius get mdAll => BorderRadius.circular(md);
  static BorderRadius get lgAll => BorderRadius.circular(lg);
  static BorderRadius get xlAll => BorderRadius.circular(xl);

  static BorderRadius top(double radius) => BorderRadius.vertical(
        top: Radius.circular(radius),
      );
}

class VxElevation {
  VxElevation._();

  static const List<BoxShadow> soft = [
    BoxShadow(
      color: Color(0x140F172A),
      blurRadius: 18,
      offset: Offset(0, 8),
    ),
  ];

  static const List<BoxShadow> lifted = [
    BoxShadow(
      color: Color(0x1F0F172A),
      blurRadius: 28,
      offset: Offset(0, 12),
    ),
  ];

  static List<BoxShadow> tinted(Color color) => [
        BoxShadow(
          color: color.withValues(alpha: 0.22),
          blurRadius: 18,
          offset: const Offset(0, 8),
        ),
      ];
}

/// A subtle container decoration used for cards and grouped settings.
class VxSurface {
  VxSurface._();

  static BoxDecoration tonal(BuildContext context, {Color? color}) =>
      BoxDecoration(
        color: color ?? VxTokens.surfaceTonal(context),
        borderRadius: VxRadius.lgAll,
        border: Border.all(color: VxTokens.outline(context)),
      );

  static BoxDecoration outlined(BuildContext context, {Color? color}) =>
      BoxDecoration(
        color: color ?? VxTokens.surface(context),
        borderRadius: VxRadius.lgAll,
        border: Border.all(color: VxTokens.outline(context)),
      );

  static BoxDecoration accent(BuildContext context, Color color) => BoxDecoration(
        gradient: LinearGradient(
          colors: [
            color.withValues(alpha: 0.16),
            color.withValues(alpha: 0.05),
          ],
        ),
        borderRadius: VxRadius.lgAll,
        border: Border.all(color: color.withValues(alpha: 0.24)),
      );
}
