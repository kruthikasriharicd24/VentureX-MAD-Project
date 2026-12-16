import 'package:flutter_test/flutter_test.dart';

import 'package:venturex/data/cloud_models.dart';
import 'package:venturex/logic/area_analysis.dart';

StartupIdea _idea({
  required String id,
  required String title,
  required String category,
  String country = '',
  String state = '',
  String city = '',
  double rating = 0,
  int reviews = 0,
  double sentiment = 0,
  bool saved = false,
}) =>
    StartupIdea(
      id: id,
      title: title,
      tagline: 'tagline',
      description: 'A sufficiently long description for the test fixture.',
      category: category,
      problem: 'problem',
      solution: 'solution',
      targetAudience: 'audience',
      ownerId: 'owner',
      ownerName: 'Owner',
      averageRating: rating,
      reviewCount: reviews,
      sentiment: sentiment,
      publishedAt: DateTime.utc(2026, 1, 1),
      isSaved: saved,
      country: country,
      stateRegion: state,
      city: city,
    );

void main() {
  group('AreaAnalysis', () {
    test('normalizes capitalization and spacing into one area', () {
      final analysis = AreaAnalysis.fromIdeas([
        _idea(
          id: '1',
          title: 'One',
          category: 'EdTech',
          country: ' India ',
          state: 'Karnataka',
          city: 'Bengaluru',
          rating: 5,
          reviews: 10,
        ),
        _idea(
          id: '2',
          title: 'Two',
          category: 'FinTech',
          country: 'india',
          state: 'karnataka',
          city: '  bengaluru ',
          rating: 3,
          reviews: 30,
        ),
      ]);

      expect(analysis.areas, hasLength(1));
      final area = analysis.areas.single;
      expect(area.ideaCount, 2);
      expect(area.reviewCount, 40);
      expect(area.averageRating, closeTo(3.5, 0.0001));
      expect(area.averageSentiment, isNotNull);
      expect(area.categoryCounts, {'EdTech': 1, 'FinTech': 1});
      expect(analysis.countries, ['India']);
    });

    test('keeps metrics unavailable instead of inventing zeros', () {
      final analysis = AreaAnalysis.fromIdeas([
        _idea(
          id: '1',
          title: 'No evidence',
          category: 'SaaS',
          country: 'Germany',
          state: 'Berlin',
          city: 'Berlin',
        ),
      ]);

      final area = analysis.areas.single;
      expect(area.hasReviews, isFalse);
      expect(area.averageRating, isNull);
      expect(area.averageSentiment, isNull);
      expect(area.topCategory, 'SaaS');
      expect(area.shortLabel, 'Berlin');
    });

    test('comparison reports differences only when both sides have evidence',
        () {
      final analysis = AreaAnalysis.fromIdeas([
        _idea(
          id: '1',
          title: 'Alpha',
          category: 'EdTech',
          country: 'India',
          state: 'Karnataka',
          city: 'Bengaluru',
          rating: 4,
          reviews: 120,
          sentiment: 0.6,
        ),
        _idea(
          id: '2',
          title: 'Beta',
          category: 'FinTech',
          country: 'India',
          state: 'Maharashtra',
          city: 'Mumbai',
          rating: 3,
          reviews: 80,
          sentiment: 0.2,
        ),
      ]);

      final first =
          analysis.areas.firstWhere((area) => area.city == 'Bengaluru');
      final second = analysis.areas.firstWhere((area) => area.city == 'Mumbai');
      final comparison = AreaComparison(first, second);

      expect(comparison.ideaDifference, 0);
      expect(comparison.reviewDifference, 40);
      expect(comparison.ratingDifference, closeTo(1, 0.0001));
      expect(comparison.sentimentDifference, closeTo(0.4, 0.0001));
      expect(comparison.evidenceNote, contains('review sample'));

      final noEvidence = AreaComparison(
        second,
        GeographicArea(
          key: 'empty',
          country: 'India',
          stateRegion: 'Delhi',
          city: 'New Delhi',
          ideaCount: 1,
          reviewCount: 0,
          savedCount: 0,
          averageRating: null,
          averageSentiment: null,
          categoryCounts: const {},
        ),
      );
      expect(noEvidence.ratingDifference, isNull);
      expect(noEvidence.evidenceNote, contains('does not'));
    });

    test('display formatting is stable', () {
      expect(GeographicArea.normalize('  New   Delhi. '), 'new delhi');
      expect(GeographicArea.display('new delhi'), 'New Delhi');
      expect(GeographicArea.normalize(''), '');
      expect(GeographicArea.display(''), '');
    });
  });
}
