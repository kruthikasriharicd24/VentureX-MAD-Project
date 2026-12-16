import 'package:flutter_test/flutter_test.dart';
import 'package:venturex/data/models.dart';
import 'package:venturex/data/seed.dart';
import 'package:venturex/logic/types.dart';
import 'package:venturex/logic/viability.dart';
import 'package:venturex/logic/viability_v2.dart';

EvaluationInput get _demoInput {
  final form = IdeaFormState.demo;
  return EvaluationInput(
    ideaName: form.ideaName,
    category: form.category,
    problemStatement: form.problemStatement,
    targetAudience: form.targetAudience,
    revenueModel: form.revenueModel,
    budget: double.parse(form.budget),
    teamSize: int.parse(form.teamSize),
  );
}

void main() {
  final companies = SeedData.previewCompanies();
  final reviews = SeedData.previewReviews();

  group('Viability v2 explainability', () {
    test('reproduces the bundled benchmark score and verdict', () {
      final result = ViabilityV2.evaluate(_demoInput, companies, reviews);
      expect(result.breakdown.viability.round(), 63);
      expect(result.verdict, 'Tweak');
      expect(
          result.breakdown.marketDemand,
          closeTo(
              ViabilityEngine.evaluate(_demoInput, companies, reviews)
                  .breakdown
                  .marketDemand,
              0.0001));
    });

    test('confidence interval is ordered and deterministic', () {
      final first =
          ViabilityV2.evaluate(_demoInput, companies, reviews, runs: 200);
      final second =
          ViabilityV2.evaluate(_demoInput, companies, reviews, runs: 200);
      expect(first.confidenceLow, lessThanOrEqualTo(first.confidenceHigh));
      expect(first.confidenceLow, second.confidenceLow);
      expect(first.confidenceHigh, second.confidenceHigh);
      expect(['High', 'Medium', 'Low'], contains(first.stability));
    });

    test('Monte Carlo interval stays inside the 0-100 scale', () {
      final result = ViabilityV2.evaluate(_demoInput, companies, reviews);
      expect(result.confidenceLow, inInclusiveRange(0.0, 100.0));
      expect(result.confidenceHigh, inInclusiveRange(0.0, 100.0));
    });

    test('clusters negative sentences and lists sensitivity factors', () {
      final result = ViabilityV2.evaluate(_demoInput, companies, reviews);
      expect(result.themes, isNotEmpty);
      expect(result.themes.length, lessThanOrEqualTo(3));
      expect(result.sensitivity.length, 3);
      expect(
          result.sensitivity.map((factor) => factor.name), contains('Budget'));
    });

    test('competitors carry BM25 and matched-term evidence', () {
      final result = ViabilityV2.evaluate(_demoInput, companies, reviews);
      expect(result.competitors, isNotEmpty);
      expect(result.competitors.first.name, 'Coursera');
      expect(result.competitors.first.why, contains('matched:'));
    });

    test('larger budget improves the live projection', () {
      final base = ViabilityEngine.evaluate(_demoInput, companies, reviews);
      final small =
          ViabilityV2.project(_demoInput, base.breakdown, budget: 1000);
      final large =
          ViabilityV2.project(_demoInput, base.breakdown, budget: 200000);
      expect(large.score, greaterThan(small.score));
      expect(large.delta, greaterThan(small.delta));
    });

    test('price fit and segment fit are visible levers', () {
      final base = ViabilityEngine.evaluate(_demoInput, companies, reviews);
      final matchedPrice =
          ViabilityV2.project(_demoInput, base.breakdown, pricePoint: 199);
      final highPrice =
          ViabilityV2.project(_demoInput, base.breakdown, pricePoint: 999);
      final students =
          ViabilityV2.project(_demoInput, base.breakdown, segment: 'students');
      final enterprise = ViabilityV2.project(_demoInput, base.breakdown,
          segment: 'enterprise');
      expect(matchedPrice.score, greaterThan(highPrice.score));
      expect(students.score, greaterThan(enterprise.score));
      expect(matchedPrice.note, contains('price vs'));
    });
  });
}
