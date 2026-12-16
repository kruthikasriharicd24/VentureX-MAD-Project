import 'package:flutter_test/flutter_test.dart';
import 'package:venturex/logic/types.dart';
import 'package:venturex/logic/viability_engine.dart';

final _input = EvaluationInput(
  ideaName: 'Study Loop',
  category: 'EdTech',
  problemStatement: 'Students need affordable exam practice and lessons.',
  targetAudience: 'College students',
  revenueModel: 'Monthly subscription',
  budget: 80000,
  teamSize: 3,
);

void main() {
  group('Local what-if projections', () {
    test('a larger budget improves founder readiness and projected score', () {
      final base = ViabilityEngine.evaluate(_input);
      final low = ViabilityEngine.project(
        _input.copyWith(budget: 1000),
        base.breakdown,
      );
      final high = ViabilityEngine.project(
        _input.copyWith(budget: 200000),
        base.breakdown,
      );

      expect(high.score, greaterThan(low.score));
      expect(high.combinedFeasibility, greaterThan(low.combinedFeasibility));
      expect(high.delta, greaterThan(low.delta));
    });

    test('price and audience segment change the local estimate', () {
      final base = ViabilityEngine.evaluate(_input);
      final inBandPrice = ViabilityEngine.project(
        _input.copyWith(pricePoint: 199),
        base.breakdown,
      );
      final outOfBandPrice = ViabilityEngine.project(
        _input.copyWith(pricePoint: 3000),
        base.breakdown,
      );
      final matchingSegment = ViabilityEngine.project(
        _input.copyWith(segment: 'Students'),
        base.breakdown,
      );
      final differentSegment = ViabilityEngine.project(
        _input.copyWith(segment: 'Enterprise'),
        base.breakdown,
      );

      expect(inBandPrice.score, greaterThan(outOfBandPrice.score));
      expect(matchingSegment.score, greaterThan(differentSegment.score));
    });

    test('confidence interval is deterministic and inside the score scale', () {
      final first = ViabilityEngine.evaluate(_input);
      final second = ViabilityEngine.evaluate(_input);
      expect(first.confidenceLow, second.confidenceLow);
      expect(first.confidenceHigh, second.confidenceHigh);
      expect(first.confidenceLow, inInclusiveRange(0, 100));
      expect(first.confidenceHigh, inInclusiveRange(0, 100));
      expect(first.confidenceLevel, isNotEmpty);
    });
  });
}
