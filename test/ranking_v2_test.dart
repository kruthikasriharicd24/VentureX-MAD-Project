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

  group('BM25 + hybrid ranking', () {
    test('BM25 ranks the relevant document above unrelated ones', () {
      final tfidf = TfidfSimilarity(corpus);
      final relevant = tfidf.bm25('affordable courses', corpus.first);
      final unrelated = tfidf.bm25('affordable courses', corpus[1]);
      expect(relevant, greaterThan(unrelated));
    });

    test('hybrid ranking is deterministic and top result is relevant', () {
      final first = TfidfSimilarity(corpus).rank('affordable courses');
      final second = TfidfSimilarity(corpus).rank('affordable courses');
      expect(first.map((item) => item.index), second.map((item) => item.index));
      expect(first.first.index, 0);
    });

    test('hybrid score blends TF-IDF and normalised BM25', () {
      final ranked = TfidfSimilarity(corpus).rank('courses', limit: 1).first;
      expect(ranked.tfidf, greaterThan(0));
      expect(ranked.bm25, greaterThan(0));
      expect(ranked.hybrid, inInclusiveRange(0.0, 1.0));
    });

    test('matched terms explain why a document ranked highly', () {
      final ranked = TfidfSimilarity(corpus).rank('affordable courses').first;
      expect(ranked.matchedTerms, isNotEmpty);
      expect(ranked.why, contains('matched:'));
    });

    test('empty queries produce no ranking', () {
      expect(TfidfSimilarity(corpus).rank(''), isEmpty);
    });
  });
}
