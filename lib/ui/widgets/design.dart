import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:venturex/core/designsystem/components.dart';

/// Reusable branded widgets — the Flutter counterpart of the Compose design system.

class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 52});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: VxColors.brandGradient,
        borderRadius: BorderRadius.circular(size * 0.32),
        boxShadow: VxElevation.tinted(VxColors.primary),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Text(
            'V',
            style: TextStyle(
              color: Colors.white,
              fontSize: size * 0.52,
              fontWeight: FontWeight.w900,
            ),
          ),
          Positioned(
            right: size * 0.18,
            top: size * 0.18,
            child: Container(
              width: size * 0.11,
              height: size * 0.11,
              decoration: const BoxDecoration(
                  color: Color(0xFFFDE68A), shape: BoxShape.circle),
            ),
          ),
        ],
      ),
    );
  }
}

class GradientCard extends StatelessWidget {
  const GradientCard({
    super.key,
    required this.child,
    this.brush = VxColors.brandGradient,
    this.padding = const EdgeInsets.all(VxSpacing.lg),
    this.margin,
  });

  final Widget child;
  final Gradient brush;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final sheen = Theme.of(context).colorScheme.onPrimary;
    return Container(
      width: double.infinity,
      margin: margin,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: brush,
        borderRadius: VxRadius.xlAll,
        boxShadow: VxElevation.soft,
      ),
      child: Stack(
        children: [
          Positioned(
            right: -60,
            top: -80,
            child: Container(
              width: 190,
              height: 190,
              decoration: BoxDecoration(
                  color: sheen.withValues(alpha: 0.10),
                  shape: BoxShape.circle),
            ),
          ),
          Positioned(
            left: -70,
            bottom: -110,
            child: Container(
              width: 210,
              height: 210,
              decoration: BoxDecoration(
                  color: sheen.withValues(alpha: 0.07),
                  shape: BoxShape.circle),
            ),
          ),
          Padding(padding: padding, child: child),
        ],
      ),
    );
  }
}

class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(VxSpacing.md),
    this.onTap,
    this.color,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: VxTonalCard(
        padding: padding,
        onTap: onTap,
        color: color,
        child: child,
      ),
    );
  }
}

class VxGradientButton extends StatelessWidget {
  const VxGradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.enabled = true,
    this.loading = false,
    this.icon,
    this.height = 54,
    this.brush = VxColors.brandGradient,
  });

  final String label;
  final VoidCallback onPressed;
  final bool enabled;
  final bool loading;
  final IconData? icon;
  final double height;
  final Gradient brush;

  @override
  Widget build(BuildContext context) {
    final radius = VxRadius.mdAll;
    final active = enabled && !loading;
    return Semantics(
      button: true,
      enabled: active,
      child: Container(
        width: double.infinity,
        height: math.max(height, VxTokens.hitTarget),
        decoration: BoxDecoration(
          gradient: active
              ? brush
              : LinearGradient(colors: [
                  VxTokens.surfaceTonal(context),
                  VxTokens.surface(context),
                ]),
          borderRadius: radius,
          boxShadow: active ? VxElevation.tinted(VxColors.primary) : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: radius,
            onTap: active ? onPressed : null,
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (loading)
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                  else if (icon != null)
                    Icon(icon, color: Colors.white, size: 20),
                  const SizedBox(width: 10),
                  Text(
                    label,
                    style: Theme.of(context)
                        .textTheme
                        .labelLarge
                        ?.copyWith(color: Colors.white, fontSize: 15),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class VxTextField extends StatelessWidget {
  const VxTextField({
    super.key,
    required this.label,
    required this.controller,
    this.error,
    this.hint,
    this.maxLength,
    this.keyboardType,
    this.obscureText = false,
    this.maxLines = 1,
    this.enabled = true,
    this.onChanged,
    this.prefixIcon,
    this.textInputAction,
    this.onSubmitted,
  });

  final String label;
  final TextEditingController controller;
  final String? error;
  final String? hint;
  final int? maxLength;
  final TextInputType? keyboardType;
  final bool obscureText;
  final int maxLines;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final IconData? prefixIcon;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fillColor = enabled
        ? theme.inputDecorationTheme.fillColor ?? VxTokens.surfaceTonal(context)
        : VxTokens.surfaceTonal(context).withValues(alpha: 0.62);
    final outline = BorderSide(color: VxTokens.outline(context));
    return TextField(
      controller: controller,
      onChanged: onChanged,
      obscureText: obscureText,
      keyboardType: keyboardType,
      maxLines: maxLines,
      enabled: enabled,
      textInputAction: textInputAction,
      onSubmitted: onSubmitted,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        errorText: error,
        prefixIcon: prefixIcon == null ? null : Icon(prefixIcon, size: 20),
        filled: true,
        fillColor: fillColor,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: VxRadius.smAll,
          borderSide: outline,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: VxRadius.smAll,
          borderSide: outline,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: VxRadius.smAll,
          borderSide: BorderSide(color: VxTokens.primary(context), width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: VxRadius.smAll,
          borderSide: BorderSide(color: VxTokens.negative(context)),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: VxRadius.smAll,
          borderSide: BorderSide(color: VxTokens.negative(context), width: 2),
        ),
      ),
      maxLength: maxLength,
      buildCounter: maxLength == null
          ? null
          : (context, {required currentLength, required maxLength, required isFocused}) =>
              Padding(
                padding: const EdgeInsets.only(top: VxTokens.space3xs),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    '$currentLength/$maxLength',
                    style: Theme.of(context)
                        .textTheme
                        .labelSmall
                        ?.copyWith(color: VxTokens.muted(context)),
                  ),
                ),
              ),
    );
  }
}

class CategoryPill extends StatelessWidget {
  const CategoryPill({super.key, required this.category});

  final String category;

  @override
  Widget build(BuildContext context) {
    final color = VxColors.categoryColor(category);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: VxTokens.spaceSm + 2,
        vertical: VxTokens.space2xs,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(VxRadius.pill),
        border: Border.all(color: color.withValues(alpha: 0.20)),
      ),
      child: Text(
        category,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

class SentimentBadge extends StatelessWidget {
  const SentimentBadge({super.key, required this.label, required this.score});

  final String label;
  final double score;

  @override
  Widget build(BuildContext context) {
    return VxSentimentPill(label: label, score: score);
  }
}

class VerdictPill extends StatelessWidget {
  const VerdictPill({super.key, required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: VxTokens.spaceMd - 2,
          vertical: VxTokens.spaceSm - 2,
        ),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(VxRadius.pill),
          border: Border.all(color: color.withValues(alpha: 0.22)),
        ),
        child: Text(
          label.toUpperCase(),
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.w800,
              ),
        ),
      ),
    );
  }
}

class RankBadge extends StatelessWidget {
  const RankBadge({super.key, required this.rank, this.color = VxColors.primary});

  final int rank;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Rank $rank',
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: Text('$rank',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w800,
                )),
      ),
    );
  }
}

class CompanyAvatar extends StatelessWidget {
  const CompanyAvatar({
    super.key,
    required this.name,
    required this.category,
    this.diameter = 44,
  });

  final String name;
  final String category;
  final double diameter;

  @override
  Widget build(BuildContext context) {
    final initials = name.trim().split(RegExp(r'\s+')).take(2)
        .map((word) => word.isEmpty ? '' : word[0].toUpperCase()).join();
    final color = VxColors.categoryColor(category);
    return Semantics(
      label: name,
      child: Container(
        width: diameter,
        height: diameter,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(colors: [color, color.withValues(alpha: 0.5)]),
        ),
        alignment: Alignment.center,
        child: Text(
          initials.isEmpty ? '?' : initials,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: diameter * 0.36,
          ),
        ),
      ),
    );
  }
}

class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: VxRadius.smAll,
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: VxTokens.spaceSm),
          Text(value, style: Theme.of(context).textTheme.headlineSmall),
          Text(label,
              style: Theme.of(context)
                  .textTheme
                  .labelSmall
                  ?.copyWith(color: VxTokens.muted(context))),
        ],
      ),
    );
  }
}

class SectionHeading extends StatelessWidget {
  const SectionHeading({
    super.key,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return VxSectionHeader(
      title: title,
      subtitle: subtitle,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }
}

class ScoreBar extends StatelessWidget {
  const ScoreBar({
    super.key,
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final displayed = value.toInt();
    if (label.isNotEmpty) {
      return VxScoreBar(
        label: label,
        value: displayed.toDouble(),
        color: color,
      );
    }
    final fraction = value.clamp(0.0, 100.0) / 100.0;
    return Semantics(
      label: '$displayed of 100',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(VxRadius.pill),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: fraction.toDouble()),
              duration: VxMotion.slow,
              curve: VxMotion.standard,
              builder: (context, animated, _) => LinearProgressIndicator(
                value: animated,
                minHeight: 8,
                backgroundColor: color.withValues(alpha: 0.10),
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class RatingBar extends StatelessWidget {
  const RatingBar({super.key, required this.rating, this.size = 16});

  final double rating;
  final double size;

  @override
  Widget build(BuildContext context) {
    return VxRatingBar(rating: rating, size: size);
  }
}

class AnimatedScoreGauge extends StatelessWidget {
  const AnimatedScoreGauge({
    super.key,
    required this.score,
    required this.label,
    required this.color,
    this.diameter = 196,
    this.haptics = true,
  });

  final double score;
  final String label;
  final Color color;
  final double diameter;
  final bool haptics;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$score out of 100. $label',
      child: VxVerdictReveal(
        verdict: label,
        haptics: haptics,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(
            begin: 0,
            end: score.clamp(0.0, 100.0).toDouble(),
          ),
          duration: const Duration(milliseconds: 1300),
          curve: VxMotion.standard,
          builder: (context, animated, _) {
            return SizedBox(
              width: diameter,
              height: diameter,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CustomPaint(
                    size: Size.square(diameter),
                    painter: _GaugePainter(animated, color),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('${animated.toInt()}',
                          style: Theme.of(context)
                              .textTheme
                              .displayMedium
                              ?.copyWith(color: color)),
                      Text('/ 100',
                          style: Theme.of(context)
                              .textTheme
                              .labelSmall
                              ?.copyWith(color: VxTokens.muted(context))),
                      const SizedBox(height: 6),
                      VerdictPill(label: label, color: color),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  _GaugePainter(this.score, this.color);

  final double score;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = 15.0;
    final inset = stroke / 2 + 6;
    final rect = Rect.fromLTWH(
        inset, inset, size.width - inset * 2, size.height - inset * 2);
    final track = Paint()
      ..color = color.withValues(alpha: 0.10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    final glow = Paint()
      ..color = color.withValues(alpha: 0.10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke * 1.9
      ..strokeCap = StrokeCap.round;
    final foreground = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    const start = 135.0;
    final sweep = 270.0 * score / 100.0;
    canvas.drawArc(rect, start, 270, false, track);
    canvas.drawArc(rect, start, sweep, false, glow);
    canvas.drawArc(rect, start, sweep, false, foreground);

    final angle = (start + sweep) * math.pi / 180;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = rect.width / 2;
    final marker = Offset(
        center.dx + math.cos(angle) * radius,
        center.dy + math.sin(angle) * radius);
    canvas.drawCircle(marker, stroke * 0.46, Paint()..color = Colors.white);
    canvas.drawCircle(marker, stroke * 0.24, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _GaugePainter old) =>
      old.score != score || old.color != color;
}

class LoadingState extends StatelessWidget {
  const LoadingState({super.key, this.message = 'Loading…'});

  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
        label: message,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(VxTokens.spaceXl),
            child: VxEnter(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: VxTokens.primary(context)),
                  const SizedBox(height: VxTokens.spaceMd),
                  Text(message,
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: VxTokens.muted(context))),
                ],
              ),
            ),
          ),
        ),
      );
}

class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) =>
      VxErrorState(message: message, onRetry: onRetry);
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    required this.message,
    this.icon = Icons.inbox,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => VxEmptyState(
        title: title,
        message: message,
        icon: icon,
        actionLabel: actionLabel,
        onAction: onAction,
      );
}
