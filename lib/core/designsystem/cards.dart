import 'package:flutter/material.dart';

import 'package:venturex/core/designsystem/motion.dart';
import 'package:venturex/core/designsystem/shapes.dart';
import 'package:venturex/core/designsystem/tokens.dart';

/// Branded hero used at the top of dashboard, directory and result screens.
class VxHero extends StatelessWidget {
  const VxHero({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.child,
    this.gradient,
    this.height = VxTokens.heroHeight,
  });

  final String eyebrow;
  final String title;
  final String subtitle;
  final Widget child;
  final Gradient? gradient;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: BoxConstraints(minHeight: height),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: gradient ?? VxColors.brandGradient,
        borderRadius: VxRadius.xlAll,
        border: Border.all(color: VxColors.hairline.withValues(alpha: 0.9)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x66000000),
            blurRadius: 26,
            offset: Offset(0, 14),
          ),
        ],
      ),
      child: Stack(
        children: [
          // A soft lime bloom replaces the botanical illustration: the
          // reference reads as a fintech dashboard, not an editorial page.
          Positioned(
            right: -70,
            top: -90,
            child: IgnorePointer(
              child: Container(
                width: 260,
                height: 260,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      VxColors.lime.withValues(alpha: 0.30),
                      VxColors.lime.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: -40,
            bottom: -110,
            child: IgnorePointer(
              child: Container(
                width: 220,
                height: 220,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      VxColors.lime.withValues(alpha: 0.10),
                      VxColors.lime.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(VxTokens.spaceLg),
            child: DefaultTextStyle(
              style: const TextStyle(color: Colors.white),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    eyebrow.toUpperCase(),
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.78),
                          letterSpacing: 1.6,
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: VxTokens.spaceSm),
                  Text(title,
                      style: VxType.title(context, color: Colors.white)),
                  const SizedBox(height: VxTokens.spaceXs),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: Text(
                      subtitle,
                      style: VxType.caption(
                        context,
                        color: Colors.white.withValues(alpha: 0.84),
                      ),
                    ),
                  ),
                  const SizedBox(height: VxTokens.spaceMd),
                  child,
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tonal card with a soft translucent fill and an optional glass blur.
class VxTonalCard extends StatelessWidget {
  const VxTonalCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(VxTokens.spaceMd),
    this.onTap,
    this.color,
    this.glass = false,
    this.border,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  final bool glass;
  final BoxBorder? border;

  @override
  Widget build(BuildContext context) {
    final fill = (color ?? VxTokens.surfaceTonal(context));
    final content = AnimatedContainer(
      duration: VxMotion.fast,
      padding: padding,
      decoration: BoxDecoration(
        color: glass ? fill.withValues(alpha: 0.68) : fill,
        borderRadius: VxRadius.lgAll,
        border: border ?? Border.all(color: VxTokens.outline(context)),
      ),
      // ListTile/SwitchListTile paint ink on the nearest Material ancestor.
      // Keep that Material inside this decorated (and therefore hiding) card.
      child: Material(type: MaterialType.transparency, child: child),
    );
    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: VxRadius.lgAll,
        onTap: onTap,
        child: content,
      ),
    );
  }
}

class VxSectionHeader extends StatelessWidget {
  const VxSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
    this.icon,
  });

  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: VxTokens.spaceXs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: VxTokens.primary(context).withValues(alpha: 0.10),
                borderRadius: VxRadius.smAll,
              ),
              child: Icon(icon, color: VxTokens.primary(context), size: 19),
            ),
            const SizedBox(width: VxTokens.spaceSm),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: VxType.section(context)),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: VxTokens.space2xs),
                    child: Text(subtitle!,
                        style: VxType.caption(context,
                            color: VxTokens.muted(context))),
                  ),
              ],
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              child: Text(actionLabel!),
            ),
        ],
      ),
    );
  }
}

class VxMetricTile extends StatelessWidget {
  const VxMetricTile({
    super.key,
    required this.value,
    required this.label,
    required this.icon,
    this.color,
    this.onTap,
  });

  final String value;
  final String label;
  final IconData icon;
  final Color? color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final accent = color ?? VxTokens.primary(context);
    return VxTonalCard(
      onTap: onTap,
      padding: const EdgeInsets.all(VxTokens.spaceMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accent, size: 20),
          const SizedBox(height: VxTokens.spaceSm),
          Text(value, style: VxType.metric(context, color: accent)),
          const SizedBox(height: VxTokens.space2xs),
          Text(label,
              style: VxType.caption(context, color: VxTokens.muted(context))),
        ],
      ),
    );
  }
}

/// Counts smoothly to a new score without changing the exposed text contract.
class VxAnimatedCounter extends StatelessWidget {
  const VxAnimatedCounter({
    super.key,
    required this.value,
    this.suffix = '',
    this.decimals = 0,
    this.style,
    this.duration = VxMotion.gauge,
  });

  final double value;
  final String suffix;
  final int decimals;
  final TextStyle? style;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value),
      duration: duration,
      curve: VxMotion.standard,
      builder: (context, animated, _) => Text(
        '${animated.toStringAsFixed(decimals)}$suffix',
        style: style ?? VxType.metric(context),
      ),
    );
  }
}

class VxSentimentPill extends StatelessWidget {
  const VxSentimentPill({
    super.key,
    required this.label,
    this.score,
    this.color,
    this.icon,
  });

  final String label;
  final double? score;
  final Color? color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final resolved = color ??
        (score == null
            ? VxTokens.primary(context)
            : VxTokens.forSentiment(context, score!));
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: VxTokens.spaceSm,
        vertical: VxTokens.space2xs,
      ),
      decoration: BoxDecoration(
        color: resolved.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(VxRadius.pill),
        border: Border.all(color: resolved.withValues(alpha: 0.20)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: resolved),
            const SizedBox(width: VxTokens.space2xs),
          ] else
            Container(
              width: 6,
              height: 6,
              decoration:
                  BoxDecoration(color: resolved, shape: BoxShape.circle),
            ),
          const SizedBox(width: VxTokens.space2xs),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: resolved,
                  fontWeight: FontWeight.w800,
                ),
          ),
        ],
      ),
    );
  }
}

class VxAspectChip extends StatelessWidget {
  const VxAspectChip({
    super.key,
    required this.label,
    required this.value,
    this.selected = false,
    this.onTap,
  });

  final String label;
  final double value;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = VxTokens.forSentiment(context, value);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(VxRadius.pill),
      child: AnimatedContainer(
        duration: VxMotion.fast,
        padding: const EdgeInsets.symmetric(
          horizontal: VxTokens.spaceSm + 2,
          vertical: VxTokens.spaceXs,
        ),
        decoration: BoxDecoration(
          color: selected ? color : color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(VxRadius.pill),
          border: Border.all(color: color.withValues(alpha: 0.24)),
        ),
        child: Text(
          '$label  ${value >= 0 ? '+' : ''}${value.toStringAsFixed(2)}',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: selected ? Colors.white : color,
                fontWeight: FontWeight.w800,
              ),
        ),
      ),
    );
  }
}

class VxRatingBar extends StatelessWidget {
  const VxRatingBar({super.key, required this.rating, this.size = 15});

  final double rating;
  final double size;

  @override
  Widget build(BuildContext context) {
    final rounded = rating.round();
    return Semantics(
      label: '$rating out of 5 stars',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(5, (index) {
          final filled = index < rounded;
          return Padding(
            padding: const EdgeInsets.only(right: 1),
            child: Icon(
              filled ? Icons.star_rounded : Icons.star_border_rounded,
              color: filled
                  ? VxColors.star
                  : VxTokens.muted(context).withValues(alpha: 0.45),
              size: size,
            ),
          );
        }),
      ),
    );
  }
}

/// Animated, accessible progress bar for weighted component scores.
class VxScoreBar extends StatelessWidget {
  const VxScoreBar({
    super.key,
    required this.label,
    required this.value,
    this.color,
    this.detail,
  });

  final String label;
  final double value;
  final Color? color;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final accent = color ?? VxTokens.primary(context);
    final fraction = (value.clamp(0.0, 100.0)) / 100.0;
    return Semantics(
      label: '$label ${value.toStringAsFixed(0)} of 100',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: VxType.body(context))),
              if (detail != null)
                Padding(
                  padding: const EdgeInsets.only(right: VxTokens.spaceXs),
                  child: Text(detail!,
                      style: VxType.caption(context,
                          color: VxTokens.muted(context))),
                ),
              Text(
                value.toStringAsFixed(0),
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: accent,
                      fontWeight: FontWeight.w800,
                    ),
              ),
            ],
          ),
          const SizedBox(height: VxTokens.spaceXs),
          ClipRRect(
            borderRadius: BorderRadius.circular(VxRadius.pill),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: fraction),
              duration: VxMotion.slow,
              curve: VxMotion.standard,
              builder: (context, animated, _) => LinearProgressIndicator(
                value: animated,
                minHeight: 8,
                backgroundColor: accent.withValues(alpha: 0.10),
                valueColor: AlwaysStoppedAnimation<Color>(accent),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
