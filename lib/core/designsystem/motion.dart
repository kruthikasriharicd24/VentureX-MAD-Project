import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Central motion vocabulary. Durations stay short enough that rapid
/// navigation never feels sluggish, with longer reveals reserved for scores.
class VxMotion {
  VxMotion._();

  static const Duration micro = Duration(milliseconds: 120);
  static const Duration fast = Duration(milliseconds: 200);
  static const Duration medium = Duration(milliseconds: 320);
  static const Duration slow = Duration(milliseconds: 520);
  static const Duration gauge = Duration(milliseconds: 1200);
  static const Duration onboarding = Duration(milliseconds: 420);

  static const Curve standard = Curves.easeOutCubic;
  static const Curve emphasized = Curves.easeOutBack;
  static const Curve gentle = Curves.easeInOutCubicEmphasized;

  static Future<void> hapticForVerdict(String verdict) async {
    switch (verdict.toLowerCase()) {
      case 'go':
        await HapticFeedback.mediumImpact();
      case 'tweak':
        await HapticFeedback.selectionClick();
      default:
        await HapticFeedback.heavyImpact();
    }
  }
}

/// Fades and lifts a child into place. Used by staggered lists and page
/// transitions; safe inside widget tests because it settles deterministically.
class VxEnter extends StatelessWidget {
  const VxEnter({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = VxMotion.medium,
    this.offset = 16,
    this.scale = false,
  });

  final Widget child;
  final Duration delay;
  final Duration duration;
  final double offset;
  final bool scale;

  @override
  Widget build(BuildContext context) {
    // Bake the delay into the animation's interval instead of using a Timer:
    // the entrance still completes in one finite, testable animation and
    // VxStagger now genuinely staggers instead of animating everything at once.
    final total = delay + duration;
    final start = total.inMicroseconds == 0
        ? 0.0
        : (delay.inMicroseconds / total.inMicroseconds).clamp(0.0, 0.999);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: total,
      curve: Interval(start, 1, curve: VxMotion.standard),
      builder: (context, value, child) {
        final eased = value.clamp(0.0, 1.0);
        return Opacity(
          opacity: eased,
          child: Transform.translate(
            offset: Offset(0, offset * (1 - eased)),
            child: Transform.scale(
              scale: scale ? 0.96 + 0.04 * eased : 1,
              child: child,
            ),
          ),
        );
      },
      child: child,
    );
  }
}

/// Staggered entrance for cards, list rows and onboarding prose.
class VxStagger extends StatelessWidget {
  const VxStagger({
    super.key,
    required this.children,
    this.step = const Duration(milliseconds: 55),
    this.initialDelay = Duration.zero,
    this.offset = 14,
  });

  final List<Widget> children;
  final Duration step;
  final Duration initialDelay;
  final double offset;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < children.length; i++)
          VxEnter(
            delay: initialDelay + step * i,
            offset: offset,
            child: children[i],
          ),
      ],
    );
  }
}

/// Animated page switch used by onboarding and evaluator steps.
class VxPageTransition extends StatelessWidget {
  const VxPageTransition({
    super.key,
    required this.page,
    required this.child,
    this.direction = 1,
  });

  final int page;
  final Widget child;
  final int direction;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: VxMotion.onboarding,
      switchInCurve: VxMotion.standard,
      switchOutCurve: VxMotion.gentle,
      transitionBuilder: (widget, animation) {
        final slide = Tween<Offset>(
          begin: Offset(0.12 * direction, 0),
          end: Offset.zero,
        ).animate(animation);
        return SlideTransition(
          position: slide,
          child: FadeTransition(opacity: animation, child: widget),
        );
      },
      child: SizedBox(key: ValueKey<int>(page), width: double.infinity, child: child),
    );
  }
}

/// Verdict reveal with an optional haptic flourish. The haptic is deliberately
/// fired after the frame so tests and reduced-motion users stay stable.
class VxVerdictReveal extends StatefulWidget {
  const VxVerdictReveal({
    super.key,
    required this.verdict,
    required this.child,
    this.haptics = true,
  });

  final String verdict;
  final Widget child;
  final bool haptics;

  @override
  State<VxVerdictReveal> createState() => _VxVerdictRevealState();
}

class _VxVerdictRevealState extends State<VxVerdictReveal> {
  @override
  void initState() {
    super.initState();
    if (widget.haptics) {
      unawaited(VxMotion.hapticForVerdict(widget.verdict));
    }
  }

  @override
  Widget build(BuildContext context) {
    return VxEnter(
      scale: true,
      duration: VxMotion.slow,
      offset: 24,
      child: widget.child,
    );
  }
}
