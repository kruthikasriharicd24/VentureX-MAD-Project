import 'package:flutter_test/flutter_test.dart';
import 'package:venturex/data/models.dart';

void main() {
  test('local evaluation cache retains its cloud history identifier', () {
    const evaluation = EvaluationEntity(
      id: 17,
      userId: 9,
      cloudId: '4a6297c4-48ef-4bb7-868d-8718fb798d1b',
      ideaName: 'StudyLoop',
      category: 'EdTech',
      problemStatement: 'Students need more practice.',
      targetAudience: 'University students',
      revenueModel: 'Subscription',
      budget: 12000,
      teamSize: 4,
      marketDemand: 62,
      painPointGap: 70,
      competitionSaturation: 35,
      feasibility: 65,
      viabilityScore: 66.4,
      verdict: 'Tweak',
      recommendations: 'Validate with users',
      competitors: '',
      painPoints: '',
      createdAt: 1760000000000,
      categoryReviewCount: 19,
      negativeReviewCount: 6,
    );

    final reopened = EvaluationEntity.fromMap(evaluation.toMap());

    expect(reopened.id, evaluation.id);
    expect(reopened.cloudId, evaluation.cloudId);
    expect(reopened.categoryReviewCount, evaluation.categoryReviewCount);
    expect(reopened.negativeReviewCount, evaluation.negativeReviewCount);
    expect(
      reopened.copyWith(userId: 11).cloudId,
      evaluation.cloudId,
    );
  });
}
