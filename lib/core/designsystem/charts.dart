import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:venturex/core/designsystem/cards.dart';
import 'package:venturex/core/designsystem/motion.dart';
import 'package:venturex/core/designsystem/tokens.dart';

/// Compact offline sparkline used for trend and momentum summaries.
class VxSparkline extends StatelessWidget {
  const VxSparkline({
    super.key,
    required this.values,
    this.color,
    this.height = 48,
    this.showFill = true,
  });

  final List<double> values;
  final Color? color;
  final double height;
  final bool showFill;

  @override
  Widget build(BuildContext context) {
    if (values.isEmpty) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text('No trend data yet', style: VxType.caption(context, color: VxTokens.muted(context))),
        ),
      );
    }
    final accent = color ?? VxTokens.primary(context);
    return SizedBox(
      height: height,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: VxMotion.slow,
        curve: VxMotion.standard,
        builder: (context, progress, _) => CustomPaint(
          size: Size.infinite,
          painter: _SparklinePainter(values, accent, progress, showFill),
        ),
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  _SparklinePainter(this.values, this.color, this.progress, this.showFill);

  final List<double> values;
  final Color color;
  final double progress;
  final bool showFill;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0 || values.isEmpty) return;
    final min = values.reduce(math.min);
    final max = values.reduce(math.max);
    final span = max - min;
    final step = values.length == 1 ? 0.0 : size.width / (values.length - 1);
    Offset point(int i) {
      final y = span == 0
          ? size.height / 2
          : size.height - 6 - ((values[i] - min) / span) * (size.height - 12);
      return Offset(step * i, y);
    }

    final path = Path()..moveTo(point(0).dx, point(0).dy);
    for (var i = 1; i < values.length; i++) {
      path.lineTo(point(i).dx, point(i).dy);
    }
    final visible = Path();
    final targetWidth = size.width * progress;
    for (var i = 0; i < values.length; i++) {
      final p = point(i);
      if (p.dx > targetWidth) break;
      if (i == 0) {
        visible.moveTo(p.dx, p.dy);
      } else {
        visible.lineTo(p.dx, p.dy);
      }
    }
    if (values.length > 1) {
      final lastIndex = math.min(values.length - 1, (targetWidth / (step == 0 ? 1 : step)).floor());
      final nextIndex = math.min(values.length - 1, lastIndex + 1);
      final a = point(lastIndex);
      final b = point(nextIndex);
      final clamped = targetWidth.clamp(a.dx, b.dx);
      final t = b.dx == a.dx ? 0.0 : (clamped - a.dx) / (b.dx - a.dx);
      visible.lineTo(clamped, a.dy + (b.dy - a.dy) * t);
    }

    final fill = Path.from(visible)
      ..lineTo(targetWidth, size.height)
      ..lineTo(0, size.height)
      ..close();
    if (showFill) {
      canvas.drawPath(
        fill,
        Paint()
          ..shader = LinearGradient(
            colors: [color.withValues(alpha: 0.30), color.withValues(alpha: 0.0)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
      );
    }
    canvas.drawPath(
      visible,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    final end = Offset(targetWidth, point(values.length - 1).dy);
    canvas.drawCircle(end, 4, Paint()..color = color);
    canvas.drawCircle(end, 7, Paint()..color = color.withValues(alpha: 0.18));
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter old) =>
      old.values != values || old.color != color || old.progress != progress;
}

/// Small radar chart for comparing two or three ideas without any chart
/// package. Values are interpreted on a 0..[maxValue] scale.
class VxRadarChart extends StatelessWidget {
  const VxRadarChart({
    super.key,
    required this.labels,
    required this.series,
    this.colors = const [VxColors.primary, VxColors.tertiary],
    this.maxValue = 100,
    this.size = 240,
  });

  final List<String> labels;
  final List<List<double>> series;
  final List<Color> colors;
  final double maxValue;
  final double size;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: VxMotion.slow,
      curve: VxMotion.standard,
      builder: (context, progress, _) => CustomPaint(
        size: Size.square(size),
        painter: _RadarPainter(
          labels: labels,
          series: series,
          colors: colors,
          maxValue: maxValue,
          progress: progress,
          labelStyle: Theme.of(context).textTheme.labelSmall ??
              const TextStyle(fontSize: 11),
          gridColor: VxTokens.outline(context),
          textColor: VxTokens.muted(context),
        ),
      ),
    );
  }
}

class _RadarPainter extends CustomPainter {
  _RadarPainter({
    required this.labels,
    required this.series,
    required this.colors,
    required this.maxValue,
    required this.progress,
    required this.labelStyle,
    required this.gridColor,
    required this.textColor,
  });

  final List<String> labels;
  final List<List<double>> series;
  final List<Color> colors;
  final double maxValue;
  final double progress;
  final TextStyle labelStyle;
  final Color gridColor;
  final Color textColor;

  @override
  void paint(Canvas canvas, Size size) {
    final count = labels.length;
    if (count < 3) return;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 34;
    final step = math.pi * 2 / count;
    Offset vertex(int i, double distance) => Offset(
          center.dx + math.cos(-math.pi / 2 + i * step) * distance,
          center.dy + math.sin(-math.pi / 2 + i * step) * distance,
        );

    for (var ring = 1; ring <= 4; ring++) {
      final ringRadius = radius * ring / 4;
      final ringPath = Path()..moveTo(vertex(0, ringRadius).dx, vertex(0, ringRadius).dy);
      for (var i = 1; i < count; i++) {
        final p = vertex(i, ringRadius);
        ringPath.lineTo(p.dx, p.dy);
      }
      ringPath.close();
      canvas.drawPath(
        ringPath,
        Paint()
          ..color = gridColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    }
    for (var i = 0; i < count; i++) {
      final p = vertex(i, radius);
      canvas.drawLine(center, p, Paint()..color = gridColor..strokeWidth = 1);
    }

    for (var s = 0; s < series.length; s++) {
      final values = series[s];
      final color = colors[s % colors.length];
      final dataPath = Path();
      for (var i = 0; i < count; i++) {
        final raw = i < values.length ? values[i] : 0.0;
        final distance = radius * (raw.clamp(0, maxValue) / maxValue) * progress;
        final p = vertex(i, distance);
        if (i == 0) {
          dataPath.moveTo(p.dx, p.dy);
        } else {
          dataPath.lineTo(p.dx, p.dy);
        }
      }
      dataPath.close();
      canvas.drawPath(dataPath, Paint()..color = color.withValues(alpha: 0.18));
      canvas.drawPath(
        dataPath,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
      for (var i = 0; i < count; i++) {
        final raw = i < values.length ? values[i] : 0.0;
        final distance = radius * (raw.clamp(0, maxValue) / maxValue) * progress;
        canvas.drawCircle(vertex(i, distance), 3.5, Paint()..color = color);
      }
    }

    for (var i = 0; i < count; i++) {
      final p = vertex(i, radius + 18);
      final painter = TextPainter(
        text: TextSpan(text: labels[i], style: labelStyle.copyWith(color: textColor)),
        textAlign: p.dx < center.dx - 8
            ? TextAlign.right
            : p.dx > center.dx + 8
                ? TextAlign.left
                : TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: 74);
      final left = p.dx < center.dx - 8
          ? p.dx - 72
          : p.dx > center.dx + 8
              ? p.dx
              : p.dx - painter.width / 2;
      painter.paint(canvas, Offset(left, p.dy - painter.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant _RadarPainter old) =>
      old.labels != labels ||
      old.series != series ||
      old.colors != colors ||
      old.progress != progress ||
      old.maxValue != maxValue;
}

/// Visualises signed aspect sentiment at a glance.
class VxAspectHeatmap extends StatelessWidget {
  const VxAspectHeatmap({super.key, required this.values});

  final Map<String, double> values;

  @override
  Widget build(BuildContext context) {
    if (values.isEmpty) {
      return Text('No aspect signals yet', style: VxType.caption(context, color: VxTokens.muted(context)));
    }
    return Wrap(
      spacing: VxTokens.spaceXs,
      runSpacing: VxTokens.spaceXs,
      children: [
        for (final entry in values.entries)
          VxAspectChip(label: entry.key, value: entry.value),
      ],
    );
  }
}
