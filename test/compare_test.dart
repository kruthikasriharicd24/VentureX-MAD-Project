import 'package:flutter_test/flutter_test.dart';

import 'package:venturex/data/models.dart';
import 'package:venturex/logic/compare.dart';

EvaluationEntity _idea({
  required int id,
  required String name,
  required double score,
  double demand = 70,
  double gap = 60,
  double saturation = 40,
  double feasibility = 80,
}) {
  return EvaluationEntity(
    id: id,
    userId: 1,
    ideaName: name,
    category: 'SaaS',
    problemStatement: 'A concrete problem',
    targetAudience: 'Founders',
    revenueModel: 'Subscription',
    budget: 1000,
    teamSize: 2,
    marketDemand: demand,
    painPointGap: gap,
    competitionSaturation: saturation,
    feasibility: feasibility,
    viabilityScore: score,
    verdict: 'Tweak',
    recommendations: 'Interview users',
    competitors: '',
    painPoints: '',
    createdAt: 1700000000000,
  );
}

void main() {
  test('compare radar overlays two higher-is-better profiles', () {
    final first = _idea(id: 1, name: 'Alpha', score: 61, saturation: 80);
    final second = _idea(id: 2, name: 'Beta', score: 72, saturation: 20);

    final series = VxCompare.radarSeries(first, second);
    expect(VxCompare.radarLabels, hasLength(4));
    expect(series, hasLength(2));
    expect(series.first, [70, 60, 20, 80]);
    expect(series.last, [70, 60, 80, 80]);
    expect(series.last[2], greaterThan(series.first[2]));
  });

  test('compare leader respects scores and reports ties', () {
    final first = _idea(id: 1, name: 'Alpha', score: 61);
    final second = _idea(id: 2, name: 'Beta', score: 72);
    final tied = _idea(id: 3, name: 'Gamma', score: 72);

    expect(VxCompare.leader(first, second), 1);
    expect(VxCompare.leader(second, first), 0);
    expect(VxCompare.leader(second, tied), -1);
  });
}
