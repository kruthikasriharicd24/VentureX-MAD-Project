import 'package:flutter_test/flutter_test.dart';
import 'package:venturex/data/models.dart';
import 'package:venturex/logic/trends.dart';

ReviewEntity _review(int id, DateTime date, double sentiment) => ReviewEntity(
      id: id,
      companyId: 1,
      userId: 1,
      rating: 3,
      title: 'Review',
      text: 'Local review text',
      aspects: 'ux',
      sentimentScore: sentiment,
      createdAt: date.millisecondsSinceEpoch,
      updatedAt: date.millisecondsSinceEpoch,
    );

void main() {
  final now = DateTime(2026, 11, 15);

  group('Monthly sentiment trends', () {
    test('buckets reviews by calendar month and fills gaps', () {
      final reviews = [
        _review(1, DateTime(2026, 9, 4), 0.8),
        _review(2, DateTime(2026, 11, 4), -0.6),
      ];
      final months = MonthlyTrendAnalyzer.analyze(reviews, months: 6, now: now);
      expect(months.length, 6);
      expect(months.first.month, DateTime(2026, 6));
      expect(months.last.reviewCount, 1);
      expect(months[3].averageSentiment, closeTo(0.8, 0.001));
      expect(months[0].averageSentiment, 0);
    });

    test('ignores future and out-of-window reviews', () {
      final months = MonthlyTrendAnalyzer.analyze([
        _review(1, DateTime(2027, 1, 1), 1),
        _review(2, DateTime(2020, 1, 1), -1),
      ], months: 3, now: now);
      expect(months.fold<int>(0, (sum, month) => sum + month.reviewCount), 0);
    });

    test('positive momentum compares recent and previous windows', () {
      final months = MonthlyTrendAnalyzer.analyze([
        _review(1, DateTime(2026, 6, 1), -0.8),
        _review(2, DateTime(2026, 7, 1), -0.8),
        _review(3, DateTime(2026, 9, 1), 0.8),
        _review(4, DateTime(2026, 10, 1), 0.8),
        _review(5, DateTime(2026, 11, 1), 0.8),
      ], months: 6, now: now);
      final momentum = MonthlyTrendAnalyzer.momentum(months);
      expect(momentum, greaterThan(0));
      expect(MonthlyTrendAnalyzer.describe(momentum), 'Improving');
    });

    test('empty data has zero momentum', () {
      final months = MonthlyTrendAnalyzer.analyze([], months: 6, now: now);
      expect(MonthlyTrendAnalyzer.momentum(months), 0);
      expect(MonthlyTrendAnalyzer.describe(0), 'Steady');
    });
  });
}
