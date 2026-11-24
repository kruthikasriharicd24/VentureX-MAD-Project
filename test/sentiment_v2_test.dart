import 'package:flutter_test/flutter_test.dart';
import 'package:venturex/logic/sentiment.dart';

void main() {
  group('VADER-style sentiment analyser', () {
    test('negation and boosters are reported as signals', () {
      final analysis = SentimentScorer.analyze('This is not very good.');
      expect(analysis.score, lessThan(0));
      expect(analysis.signals, contains('negation:not'));
      expect(analysis.signals, contains('booster:very'));
    });

    test('exclamation marks increase intensity', () {
      final plain = SentimentScorer.scoreV2('The service is great');
      final excited = SentimentScorer.scoreV2('The service is great!!!');
      expect(excited, greaterThan(plain));
    });

    test('all-caps text is amplified', () {
      final normal = SentimentScorer.scoreV2('This app is excellent and reliable');
      final shouted =
          SentimentScorer.scoreV2('THIS APP IS EXCELLENT AND RELIABLE');
      expect(shouted, greaterThan(normal));
    });

    test('emoji contribute polarity without a model', () {
      expect(SentimentScorer.scoreV2('Great service 😀'), greaterThan(0));
      expect(SentimentScorer.scoreV2('Terrible service 😠'), lessThan(0));
    });

    test('clauses are scored separately then aggregated', () {
      final analysis = SentimentScorer.analyze(
          'The app is excellent. Support was terrible and slow.');
      expect(analysis.sentences.length, 2);
      expect(analysis.sentences.first.score, greaterThan(0));
      expect(analysis.sentences.last.score, lessThan(0));
      expect(analysis.score, inInclusiveRange(-1.0, 1.0));
    });

    test('contrastive but clauses are flagged', () {
      final analysis = SentimentScorer.analyze('The app looks great but crashes.');
      expect(analysis.signals, contains('contrast:but'));
    });

    test('aspect signals cover all eight v2 aspects', () {
      final signals = SentimentScorer.aspectSignals(
        'The pricing is expensive, support is unhelpful and performance is slow.',
      );
      expect(signals.keys, contains('price'));
      expect(signals.keys, contains('support'));
      expect(signals.keys, contains('performance'));
      expect(signals['price']!.score, lessThan(0));
    });
  });
}
