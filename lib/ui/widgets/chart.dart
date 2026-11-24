import 'package:flutter/material.dart';

import 'package:venturex/core/theme.dart';
import 'package:venturex/data/models.dart';

/// Small offline bar chart of average review sentiment per category.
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
    return Column(
      children: [
        SizedBox(
          height: 178,
          child: CustomPaint(
            size: Size.infinite,
            painter: _BarChartPainter(trends),
          ),
        ),
        const SizedBox(height: VxSpacing.sm),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: const BoxDecoration(
                  color: VxColors.negativeBright, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Text('Negative',
                style: Theme.of(context)
                    .textTheme
                    .labelSmall
                    ?.copyWith(color: VxColors.muted)),
            const SizedBox(width: VxSpacing.md),
            Container(
              width: 10,
              height: 10,
              decoration: const BoxDecoration(
                  color: VxColors.warningBright, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Text('Mixed',
                style: Theme.of(context)
                    .textTheme
                    .labelSmall
                    ?.copyWith(color: VxColors.muted)),
            const SizedBox(width: VxSpacing.md),
            Container(
              width: 10,
              height: 10,
              decoration: const BoxDecoration(
                  color: VxColors.positiveBright, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Text('Positive',
                style: Theme.of(context)
                    .textTheme
                    .labelSmall
                    ?.copyWith(color: VxColors.muted)),
          ],
        ),
      ],
    );
  }
}

class _BarChartPainter extends CustomPainter {
  _BarChartPainter(this.trends);

  final List<CategoryTrend> trends;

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
    final baseline = size.height - 26;
    final top = 12.0;
    final chartHeight = baseline - top;
    final step = size.width / trends.length;

    final axis = Paint()
      ..color = VxColors.muted.withValues(alpha: 0.22)
      ..strokeWidth = 1;
    canvas.drawLine(Offset(6, baseline), Offset(size.width - 6, baseline), axis);
    canvas.drawLine(
        Offset(6, top + chartHeight / 2),
        Offset(size.width - 6, top + chartHeight / 2),
        axis..color = VxColors.muted.withValues(alpha: 0.12));

    for (var i = 0; i < trends.length; i++) {
      final trend = trends[i];
      final color = VxColors.sentimentColor(trend.averageSentiment);
      final normalized = ((trend.averageSentiment + 1) / 2).clamp(0.0, 1.0);
      final barHeight = (chartHeight * normalized).clamp(4.0, chartHeight);
      final barWidth = (step * 0.52).clamp(10.0, 34.0);
      final left = 6 + i * step + (step - barWidth) / 2;
      final rect = Rect.fromLTWH(left, baseline - barHeight, barWidth, barHeight);
      final gradient = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [color.withValues(alpha: 0.45), color],
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(7)),
        Paint()..shader = gradient.createShader(rect),
      );

      final label = shortLabels[trend.category] ?? trend.category;
      final textPainter = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            color: VxColors.muted,
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: step);
      textPainter.paint(
        canvas,
        Offset(6 + i * step + (step - textPainter.width) / 2, baseline + 6),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BarChartPainter old) => old.trends != trends;
}
