import 'package:flutter_test/flutter_test.dart';

import 'package:venturex/data/models.dart';
import 'package:venturex/logic/types.dart';
import 'package:venturex/logic/viability_engine.dart';

void main() {
  test('complete idea inputs produce a local evaluation without reviews', () {
    final form = IdeaFormState.demo;
    final input = EvaluationInput(
      ideaName: form.ideaName,
      category: form.category,
      problemStatement: form.problemStatement,
      targetAudience: form.targetAudience,
      revenueModel: form.revenueModel,
      budget: double.parse(form.budget),
      teamSize: int.parse(form.teamSize),
    );

    final result = ViabilityEngine.evaluate(input);

    expect(result.categoryReviewCount, 0);
    expect(result.breakdown.viability, inInclusiveRange(0, 100));
    expect(result.factors, hasLength(5));
    expect(['Go', 'Tweak', 'Reconsider'], contains(result.verdict));
  });
}
