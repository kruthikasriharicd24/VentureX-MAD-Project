import 'package:flutter_test/flutter_test.dart';

import 'package:venturex/data/seed.dart';
import 'package:venturex/logic/sentiment.dart';

void main() {
  test('pre-computed seed sentiment still matches the on-device lexicon',
      () async {
    final reviews = SeedData.previewReviews();
    expect(reviews, hasLength(150));
    for (final review in reviews) {
      expect(
        review.sentimentScore,
        closeTo(SentimentScorer.score(review.text), 0.0000001),
        reason: review.text,
      );
    }
  });
}
