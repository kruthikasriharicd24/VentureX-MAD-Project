import 'package:flutter_test/flutter_test.dart';
import 'package:venturex/logic/tfidf.dart';

void main() {
  const corpus = [
    'affordable online courses for college students',
    'late food delivery and unhelpful support',
    'secure payments and reliable banking service',
    'confusing interface with frequent crashes',
    'fast ride booking with transparent pricing',
  ];

  group('TfidfSimilarity', () {
    test('identical text has perfect similarity', () {
      final tfidf = TfidfSimilarity(corpus);
      expect(tfidf.similarity('affordable courses', 'affordable courses'),
          greaterThan(0.99));
    });

    test('unrelated text has zero similarity', () {
      final tfidf = TfidfSimilarity(corpus);
      expect(tfidf.similarity('quantum physics', 'chocolate cake'),
          closeTo(0, 0.001));
    });

    test('similarity is symmetric', () {
      final tfidf = TfidfSimilarity(corpus);
      final ab = tfidf.similarity('late delivery', 'late support');
      final ba = tfidf.similarity('late support', 'late delivery');
      expect(ab, closeTo(ba, 0.001));
    });

    test('stop words are ignored', () {
      final tfidf = TfidfSimilarity(corpus);
      expect(tfidf.similarity('the student', 'student'), greaterThan(0.99));
    });

    test('simple stemming matches plurals', () {
      final tfidf = TfidfSimilarity(corpus);
      expect(tfidf.similarity('customer reviews', 'customer review'),
          greaterThan(0.99));
    });

    test('empty text has zero similarity', () {
      final tfidf = TfidfSimilarity(corpus);
      expect(tfidf.similarity('', 'anything'), closeTo(0, 0.001));
    });

    test('vectors are unit length', () {
      final tfidf = TfidfSimilarity(corpus);
      final vector = tfidf.vector('reliable service reliable service');
      final squared = vector.values.fold<double>(
          0, (sum, value) => sum + value * value);
      expect(squared, closeTo(1.0, 0.001));
    });
  });
}
