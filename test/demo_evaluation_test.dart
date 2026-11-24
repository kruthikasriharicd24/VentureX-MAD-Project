import 'package:flutter_test/flutter_test.dart';

import 'package:venturex/data/models.dart';
import 'package:venturex/data/seed.dart';
import 'package:venturex/logic/types.dart';
import 'package:venturex/logic/viability.dart';

void main() {
  test('Profile demo evaluation reproduces StudyLoop 61 / Tweak', () {
    final form = IdeaFormState.demo;
    final companies = SeedData.previewCompanies();
    final reviews = SeedData.previewReviews();

    expect(companies.length, 25);
    expect(reviews.length, 150);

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

    expect(result.breakdown.viability.round(), 61);
    expect(result.verdict, 'Tweak');
  });
}
