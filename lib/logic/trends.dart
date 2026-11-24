import 'package:venturex/data/models.dart';
import 'package:venturex/logic/types.dart';

/// Rolling monthly sentiment aggregation and momentum for the dashboard.
class MonthlyTrendAnalyzer {
  MonthlyTrendAnalyzer._();

  /// Returns the last [months] calendar months, filling empty months with 0 so
  /// sparklines stay continuous. Uses the stored review sentiment (never a
  /// network service) and clamps each contribution to [-1, 1].
  static List<MonthlySentiment> analyze(
    List<ReviewEntity> reviews, {
    int months = 6,
    DateTime? now,
  }) {
    final reference = now ?? DateTime.now();
    final current = DateTime(reference.year, reference.month);
    final buckets = <DateTime, List<double>>{};
    for (final review in reviews) {
      final date = DateTime.fromMillisecondsSinceEpoch(review.createdAt);
      final month = DateTime(date.year, date.month);
      if (month.isAfter(current)) continue;
      final earliest = DateTime(current.year, current.month - (months - 1));
      if (month.isBefore(earliest)) continue;
      buckets.putIfAbsent(month, () => []).add(
          review.sentimentScore.clamp(-1.0, 1.0).toDouble());
    }
    final result = <MonthlySentiment>[];
    for (var offset = months - 1; offset >= 0; offset--) {
      final month = DateTime(current.year, current.month - offset);
      final values = buckets[month] ?? const <double>[];
      result.add(MonthlySentiment(
        month: month,
        averageSentiment: values.isEmpty
            ? 0
            : values.reduce((a, b) => a + b) / values.length,
        reviewCount: values.length,
      ));
    }
    return result;
  }

  /// Recent window minus the preceding window, in score points [-1, 1].
  static double momentum(List<MonthlySentiment> months, {int window = 3}) {
    if (months.length < 4) return 0.0;
    final size = window > months.length ~/ 2 ? months.length ~/ 2 : window;
    if (size < 1) return 0.0;
    final recent = months.sublist(months.length - size);
    final previous = months.sublist(months.length - size * 2, months.length - size);
    double average(List<MonthlySentiment> items) => items.isEmpty
        ? 0
        : items.fold<double>(0, (sum, item) => sum + item.averageSentiment) /
            items.length;
    return (average(recent) - average(previous)).clamp(-2.0, 2.0).toDouble();
  }

  static String describe(double momentum) {
    if (momentum > 0.08) return 'Improving';
    if (momentum < -0.08) return 'Declining';
    return 'Steady';
  }
}
