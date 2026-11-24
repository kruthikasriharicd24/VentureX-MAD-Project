import 'package:flutter_test/flutter_test.dart';
import 'package:venturex/logic/aspects.dart';
import 'package:venturex/logic/sentiment.dart';

void main() {
  group('SentimentScorer', () {
    test('positive text scores above zero', () {
      expect(SentimentScorer.score('This app is excellent and very reliable'), greaterThan(0.5));
    });

    test('negative text scores below zero', () {
      expect(
          SentimentScorer.score('The service is terrible and completely unreliable'),
          lessThan(-0.5));
    });

    test('neutral text scores zero', () {
      expect(SentimentScorer.score('The sky is blue today'), closeTo(0, 0.001));
    });

    test('negation flips polarity', () {
      expect(SentimentScorer.score('not good'), lessThan(0));
      expect(SentimentScorer.score('good'), greaterThan(0));
    });

    test('intensifier increases magnitude', () {
      expect(
          SentimentScorer.score('very good'),
          greaterThan(SentimentScorer.score('good')));
    });

    test('score stays within bounds', () {
      final score = SentimentScorer.score(
          'excellent amazing outstanding fantastic love loved perfect brilliant');
      expect(score, inInclusiveRange(-1.0, 1.0));
    });

    test('label buckets are correct', () {
      expect(SentimentScorer.label(0.6), 'Positive');
      expect(SentimentScorer.label(-0.6), 'Negative');
      expect(SentimentScorer.label(0), 'Mixed');
    });

    test('aspect sentiment is local to the mentioned aspect', () {
      expect(
          SentimentScorer.aspectSentiment(
              'Support was unhelpful and ignored my ticket', 'support'),
          lessThan(-0.4));
      expect(
          SentimentScorer.aspectSentiment(
              'The app is intuitive and works smoothly', 'ux'),
          greaterThan(0.4));
    });

    test('aspect extractor finds relevant aspects', () {
      final aspects = AspectExtractor.extract(
          'The pricing is expensive and support ignored my ticket');
      expect(aspects, contains('price'));
      expect(aspects, contains('support'));
    });
  });
}
