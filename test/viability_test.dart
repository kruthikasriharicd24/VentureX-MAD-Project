import 'package:flutter_test/flutter_test.dart';
import 'package:venturex/logic/area_fit.dart';
import 'package:venturex/logic/types.dart';
import 'package:venturex/logic/viability_engine.dart';

EvaluationInput _idea({
  String name = 'Study Loop',
  String category = 'EdTech',
  String problem = 'Students need affordable exam practice and lessons.',
  String audience = 'College students',
  String revenue = 'Monthly subscription',
  double budget = 120000,
  int team = 3,
}) =>
    EvaluationInput(
      ideaName: name,
      category: category,
      problemStatement: problem,
      targetAudience: audience,
      revenueModel: revenue,
      budget: budget,
      teamSize: team,
    );

void main() {
  group('ViabilityEngine', () {
    test('weights exactly five explainable factors into a bounded score', () {
      final result = ViabilityEngine.evaluate(_idea());
      final factors = result.factors;
      final weightedScore = factors.fold<double>(
        0,
        (sum, factor) => sum + factor.score * factor.weight,
      );

      expect(factors, hasLength(5));
      expect(factors.map((factor) => factor.name), [
        'Market demand',
        'Problem match',
        'Room to stand out',
        'Area fit',
        'Founder readiness',
      ]);
      expect(factors.fold<double>(0, (sum, factor) => sum + factor.weight),
          closeTo(1, 0.0001));
      expect(result.breakdown.viability, closeTo(weightedScore, 0.0001));
      expect(result.breakdown.viability, inInclusiveRange(0, 100));
      expect(
          result.factors.every((factor) => factor.reason.isNotEmpty), isTrue);
    });

    test('EdTech and FinTech ideas produce different scores', () {
      final edtech = ViabilityEngine.evaluate(_idea(
        category: 'EdTech',
        problem:
            'Students need affordable exam practice, tutoring and language lessons.',
        audience: 'Rural high school students',
      ));
      final fintech = ViabilityEngine.evaluate(_idea(
        name: 'Merchant Wallet',
        category: 'FinTech',
        problem:
            'Small merchants need quick payments, cashflow credit and loan tracking.',
        audience: 'Small business merchants',
      ));

      expect(
        (edtech.breakdown.viability - fintech.breakdown.viability).abs(),
        greaterThan(3),
      );
    });

    test('rural AgriTech and metro food ideas rank different cities', () {
      final rural = AreaFitEngine.rankCities(
        category: 'AgriTech',
        targetAudience: 'Rural farmers',
      );
      final metro = AreaFitEngine.rankCities(
        category: 'FoodTech',
        targetAudience: 'Urban commuters ordering meals',
      );

      expect(rural.first.city, isNot(metro.first.city));
      expect(
        rural.take(3).map((city) => city.city).toList(),
        isNot(metro.take(3).map((city) => city.city).toList()),
      );
    });

    test('zero reviews still yields a score and lowers confidence only', () {
      final result = ViabilityEngine.evaluate(_idea());

      expect(result.categoryReviewCount, 0);
      expect(result.breakdown.viability, inInclusiveRange(0, 100));
      expect(result.confidenceLow, lessThanOrEqualTo(result.confidenceHigh));
      expect(result.confidenceLevel, isNotEmpty);
      expect(['High', 'Medium', 'Low'], contains(result.confidenceLevel));
      expect(result.recommendations, isNotEmpty);
      expect(result.bestFitCities, hasLength(3));
    });

    test('category-matched need words improve problem match', () {
      final matched = ViabilityEngine.evaluate(_idea(
        problem:
            'Students struggle with exam practice, affordable tutoring and lessons.',
      ));
      final vague = ViabilityEngine.evaluate(_idea(
        problem: 'I want to build a new platform for people.',
      ));

      expect(matched.breakdown.painPointGap,
          greaterThan(vague.breakdown.painPointGap));
    });

    test('local feedback adds a bounded demand bonus', () {
      final withoutReviews = ViabilityEngine.evaluate(_idea());
      final withReviews = ViabilityEngine.evaluate(
        _idea(),
        reviewEvidence: const LocalReviewEvidence(
          count: 5,
          averageSentiment: 0.8,
          complaintTexts: ['Exam lessons are hard to find'],
        ),
      );

      expect(withReviews.breakdown.marketDemand,
          greaterThan(withoutReviews.breakdown.marketDemand));
      expect(
          withReviews.breakdown.marketDemand -
              withoutReviews.breakdown.marketDemand,
          lessThanOrEqualTo(5));
    });

    test('founder readiness reflects budget and team inputs', () {
      final early = ViabilityEngine.evaluate(
        _idea(budget: 1000, team: 1),
      );
      final ready = ViabilityEngine.evaluate(
        _idea(budget: 200000, team: 4),
      );
      expect(ready.breakdown.founderReadiness,
          greaterThan(early.breakdown.founderReadiness));
    });

    test('customer yes-count raises readiness and confidence evidence', () {
      final withoutValidation = ViabilityEngine.evaluate(_idea());
      final withValidation = ViabilityEngine.evaluate(
        _idea().copyWith(customerValidationYesCount: 5),
      );

      expect(withValidation.breakdown.founderReadiness,
          greaterThan(withoutValidation.breakdown.founderReadiness));
      expect(withValidation.factors.last.reason, contains('5 people said yes'));
      expect(withValidation.factors.last.evidence,
          greaterThan(withoutValidation.factors.last.evidence));
    });

    test('competitors and recommendations come from bundled snapshots', () {
      final result = ViabilityEngine.evaluate(_idea());

      expect(result.competitors, isNotEmpty);
      expect(result.competitors.length, lessThanOrEqualTo(5));
      expect(result.competitors.every((item) => item.description.isNotEmpty),
          isTrue);
      expect(result.recommendations, isNotEmpty);
      expect(result.formula, contains('25%'));
    });
  });
}
