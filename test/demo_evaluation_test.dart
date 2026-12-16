import 'package:flutter_test/flutter_test.dart';

import 'package:venturex/data/models.dart';
import 'package:venturex/data/seed.dart';
import 'package:venturex/logic/types.dart';
import 'package:venturex/logic/viability.dart';

void main() {
  test('Bundled synthetic benchmark reproduces the evaluation contract', () {
    final form = IdeaFormState.demo;
    final companies = SeedData.previewCompanies();
    final reviews = SeedData.previewReviews();

    final report = SeedData.verifyPreview();
    expect(report.isValid, isTrue, reason: report.summary);
    expect(report.companyCount, companies.length);
    expect(report.minPerCompany,
        greaterThanOrEqualTo(SeedData.minReviewsPerCompany));
    expect(
        report.maxPerCompany, lessThanOrEqualTo(SeedData.maxReviewsPerCompany));

    final input = EvaluationInput(
      ideaName: form.ideaName,
      category: form.category,
      problemStatement: form.problemStatement,
      targetAudience: form.targetAudience,
      revenueModel: form.revenueModel,
      budget: double.parse(form.budget),
      teamSize: int.parse(form.teamSize),
    );

    final result = ViabilityEngine.evaluate(input, companies, reviews);

    expect(result.breakdown.viability.round(), 63);
    expect(result.verdict, 'Tweak');
  });
}
