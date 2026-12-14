import 'package:flutter/material.dart';

import 'package:venturex/core/designsystem/components.dart';
import 'package:venturex/data/models.dart';

/// Compact sentiment chart of average review sentiment per category.
///
/// The public API and its empty/legend strings are deliberately unchanged so
/// existing widgets and tests can keep using it as a drop-in replacement.
class SentimentChart extends StatelessWidget {
  const SentimentChart({super.key, required this.trends});

  final List<CategoryTrend> trends;

  @override
  Widget build(BuildContext context) {
    if (trends.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(VxSpacing.lg),
        child: Text('No review data yet.'),
      );
    }

    return Semantics(
      label: 'Average review sentiment for ${trends.length} categories',
      child: Column(
        children: [
          SizedBox(
            height: 184,
            child: CustomPaint(
              size: Size.infinite,
              painter: _BarChartPainter(
                trends,
                mutedColor: VxTokens.muted(context),
                surfaceColor: VxTokens.surface(context),
                positiveColor: VxTokens.positive(context),
                negativeColor: VxTokens.negative(context),
                warningColor: VxTokens.warning(context),
              ),
            ),
          ),
          const SizedBox(height: VxSpacing.sm),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: VxSpacing.md,
            runSpacing: VxSpacing.xs,
            children: [
              _legendItem(
                context,
                color: VxTokens.negative(context),
                label: 'Negative',
              ),
              _legendItem(
                context,
                color: VxTokens.warning(context),
                label: 'Mixed',
              ),
              _legendItem(
                context,
                color: VxTokens.positive(context),
                label: 'Positive',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legendItem(BuildContext context, {required Color color, required String label}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context)
              .textTheme
              .labelSmall
              ?.copyWith(color: VxTokens.muted(context)),
        ),
      ],
    );
  }
}

class _BarChartPainter extends CustomPainter {
  _BarChartPainter(
    this.trends, {
    required this.mutedColor,
    required this.surfaceColor,
    required this.positiveColor,
    required this.negativeColor,
    required this.warningColor,
  });

  final List<CategoryTrend> trends;
  final Color mutedColor;
  final Color surfaceColor;
  final Color positiveColor;
  final Color negativeColor;
  final Color warningColor;

  Color sentimentColor(double score) {
    if (score > 0.15) return positiveColor;
    if (score < -0.15) return negativeColor;
    return warningColor;
  }

  static const shortLabels = {
    'EdTech': 'EdTech',
    'FinTech': 'FinTech',
    'Food Delivery': 'Food',
    'HealthTech': 'Health',
    'E-commerce': 'E-com',
    'Mobility': 'Mobility',
    'SaaS': 'SaaS',
  };

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || trends.isEmpty) return;

    final baseline = size.height - 28;
    const top = 14.0;
    final chartHeight = baseline - top;
    final step = size.width / trends.length;

    final grid = Paint()
      ..color = mutedColor.withValues(alpha: 0.18)
      ..strokeWidth = 1;

    // Two quiet guide lines make the zero/midpoint readable without clutter.
    canvas.drawLine(Offset(6, baseline), Offset(size.width - 6, baseline), grid);
    canvas.drawLine(
      Offset(6, top + chartHeight / 2),
      Offset(size.width - 6, top + chartHeight / 2),
      grid..color = mutedColor.withValues(alpha: 0.10),
    );

    for (var i = 0; i < trends.length; i++) {
      final trend = trends[i];
      final color = sentimentColor(trend.averageSentiment);
      final normalized = ((trend.averageSentiment + 1) / 2).clamp(0.0, 1.0);
      final barHeight = (chartHeight * normalized).clamp(6.0, chartHeight);
      final barWidth = (step * 0.52).clamp(10.0, 36.0);
      final left = 6 + i * step + (step - barWidth) / 2;
      final rect = Rect.fromLTWH(left, baseline - barHeight, barWidth, barHeight);
      final radius = Radius.circular(barWidth.clamp(4.0, 8.0));

      canvas.drawRRect(
        RRect.fromRectAndCorners(
          rect,
          topLeft: radius,
          topRight: radius,
          bottomLeft: Radius.zero,
          bottomRight: Radius.zero,
        ),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [color.withValues(alpha: 0.42), color],
          ).createShader(rect),
      );

      // A small cap keeps each bar legible on both light and dark surfaces.
      canvas.drawCircle(
        Offset(rect.center.dx, rect.top + 4),
        2.6,
        Paint()..color = surfaceColor.withValues(alpha: 0.9),
      );

      final label = shortLabels[trend.category] ?? trend.category;
      final textPainter = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            color: mutedColor,
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
        maxLines: 1,
        ellipsis: '…',
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: step < 8 ? 8 : step);
      textPainter.paint(
        canvas,
        Offset(6 + i * step + (step - textPainter.width) / 2, baseline + 7),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BarChartPainter old) =>
      old.trends != trends ||
      old.mutedColor != mutedColor ||
      old.surfaceColor != surfaceColor;
}
