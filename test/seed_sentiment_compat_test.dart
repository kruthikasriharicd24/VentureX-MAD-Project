import 'package:flutter_test/flutter_test.dart';

import 'package:venturex/data/seed.dart';
import 'package:venturex/logic/sentiment.dart';

void main() {
  test('synthetic seed sentiment matches the on-device lexicon per company',
      () async {
    final report = SeedData.verifyPreview();
    expect(report.isValid, isTrue, reason: report.summary);
    expect(report.sentimentMismatches, 0);
    expect(report.labelMismatches, 0);

    final reviews = SeedData.previewReviews();
    expect(reviews, isNotEmpty);
    for (final review in reviews) {
      expect(review.isSynthetic, isTrue);
      expect(
        review.sentimentScore,
        closeTo(SentimentScorer.score(review.text), 0.0000001),
        reason: review.text,
      );
    }
  });
}
