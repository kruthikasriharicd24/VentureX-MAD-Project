import 'package:flutter_test/flutter_test.dart';
import 'package:venturex/data/models.dart';
import 'package:venturex/logic/sentiment.dart';
import 'package:venturex/logic/types.dart';
import 'package:venturex/logic/viability.dart';

CompanyEntity company(int id, String name,
        {String category = 'EdTech',
        String description = 'A learning platform'}) =>
    CompanyEntity(
      id: id,
      name: name,
      normalizedName: name.toLowerCase(),
      category: category,
      description: description,
      website: '',
      createdAt: 0,
    );

ReviewEntity review(
        int id, int companyId, int rating, String text, String aspects) =>
    ReviewEntity(
      id: id,
      companyId: companyId,
      userId: id + 100,
      rating: rating,
      title: 'Review $id',
      text: text,
      aspects: aspects,
      sentimentScore: SentimentScorer.score(text),
      createdAt: 0,
      updatedAt: 0,
    );

EvaluationInput input(String name, String problem,
        {double budget = 80000, int team = 3}) =>
    EvaluationInput(
      ideaName: name,
      category: 'EdTech',
      problemStatement: problem,
      targetAudience: 'College students',
      revenueModel: 'Freemium',
      budget: budget,
      teamSize: team,
    );

void main() {
  group('ViabilityEngine', () {
    test('result with no data is still bounded and actionable', () {
      final result =
          ViabilityEngine.evaluate(input('StudyLoop', 'A new idea'), [], []);
      expect(result.breakdown.viability, inInclusiveRange(0.0, 100.0));
      expect(['Go', 'Tweak', 'Reconsider'], contains(result.verdict));
      expect(result.recommendations, isNotEmpty);
      expect(
        result.recommendations.first,
        contains('Talk to five people'),
      );
    });

    test('recommendations turn published complaints into clear next steps', () {
      final result = ViabilityEngine.evaluate(
        input('StudyLoop', 'Affordable exam preparation for students'),
        [company(1, 'Course app')],
        [
          review(
            1,
            1,
            2,
            'The pricing is expensive and the subscription fee is too high.',
            'price',
          ),
        ],
      );

      expect(
        result.recommendations.any((line) => line.contains('lower-cost plan')),
        isTrue,
      );
      expect(
        result.recommendations.join(' ').toLowerCase(),
        isNot(contains('text similarity')),
      );
      expect(result.recommendations.join(' '), isNot(contains('%')));
    });

    test('demand grows with review volume and rating', () {
      final base =
          ViabilityEngine.evaluate(input('StudyLoop', 'A new idea'), [], []);
      final companies = [company(1, 'Coursera')];
      final reviews = List.generate(
        30,
        (i) => review(i + 1, 1, 5, 'Excellent reliable service', 'ux'),
      );
      final result = ViabilityEngine.evaluate(
          input('StudyLoop', 'A new idea'), companies, reviews);
      expect(result.breakdown.marketDemand,
          greaterThan(base.breakdown.marketDemand));
    });

    test('matching problem raises pain point gap', () {
      final companies = [company(1, 'Coursera')];
      final reviews = List.generate(
        10,
        (i) => review(
          i + 1,
          1,
          2,
          'The pricing is expensive and the subscription fee is too high',
          'price',
        ),
      );
      final matching = ViabilityEngine.evaluate(
          input('StudyLoop',
              'Students face expensive pricing and hidden subscription fees for exam practice.'),
          companies,
          reviews);
      final unrelated = ViabilityEngine.evaluate(
          input('FoodRunner',
              'Late food delivery and courier tracking problems.'),
          companies,
          reviews);
      expect(matching.breakdown.painPointGap,
          greaterThan(unrelated.breakdown.painPointGap));
    });

    test('similar competitors raise saturation', () {
      final companies = List.generate(
        8,
        (i) => company(i + 1, 'Clone $i',
            description:
                'affordable adaptive exam preparation courses for college students'),
      );
      final saturated = ViabilityEngine.evaluate(
          input('StudyLoop', 'A new idea'), companies, []);
      final empty =
          ViabilityEngine.evaluate(input('StudyLoop', 'A new idea'), [], []);
      expect(saturated.breakdown.competitionSaturation,
          greaterThan(empty.breakdown.competitionSaturation));
    });

    test('strong signals produce Go verdict', () {
      final companies = [company(1, 'Coursera')];
      final reviews = <ReviewEntity>[
        ...List.generate(
          40,
          (i) => review(i + 1, 1, 5,
              'Excellent reliable service and intuitive app', 'ux,reliability'),
        ),
        ...List.generate(
          5,
          (i) => review(
              i + 100,
              1,
              2,
              'The pricing is expensive and the subscription fees are too high',
              'price'),
        ),
      ];
      final result = ViabilityEngine.evaluate(
          input(
            'StudyLoop',
            'Students face expensive pricing and hidden subscription fees for exam practice.',
          ),
          companies,
          reviews);
      expect(result.verdict, 'Go');
      expect(result.breakdown.viability, greaterThanOrEqualTo(70));
    });

    test('weak signals produce Reconsider verdict', () {
      final companies = List.generate(
        8,
        (i) => company(i + 1, 'Clone $i',
            description:
                'affordable adaptive exam preparation courses for college students'),
      );
      final result = ViabilityEngine.evaluate(
          input('StudyLoop', 'A new idea', budget: 100, team: 1),
          companies, []);
      expect(result.verdict, 'Reconsider');
    });

    test('feasibility rewards budget and team', () {
      final weak = ViabilityEngine.evaluate(
          input('StudyLoop', 'A new idea', budget: 1000, team: 1), [], []);
      final strong = ViabilityEngine.evaluate(
          input('StudyLoop', 'A new idea', budget: 200000, team: 4), [], []);
      expect(strong.breakdown.feasibility,
          greaterThan(weak.breakdown.feasibility));
    });

    test('result carries recommendations competitors and pain points', () {
      final companies = [company(1, 'Coursera'), company(2, 'Udemy')];
      final reviews = [
        review(
            1,
            1,
            2,
            'The pricing is expensive and support ignored my ticket',
            'price,support'),
        review(
            2, 2, 2, 'The app is buggy and the interface is confusing', 'ux'),
      ];
      final result = ViabilityEngine.evaluate(
          input('StudyLoop', 'Students face expensive pricing and buggy apps.'),
          companies,
          reviews);
      expect(result.competitors, isNotEmpty);
      expect(result.competitors.length, lessThanOrEqualTo(3));
      expect(result.painPoints, isNotEmpty);
      expect(result.painPoints.length, lessThanOrEqualTo(3));
      expect(result.recommendations, isNotEmpty);
      expect(result.formula, contains('0.30'));
      expect(result.explanation, contains('EdTech'));
    });

    test('opportunity is complement of saturation', () {
      final companies = List.generate(
        3,
        (i) => company(i + 1, 'Rival $i',
            description: 'online courses and exam preparation for students'),
      );
      final result = ViabilityEngine.evaluate(
          input('StudyLoop', 'Students need affordable exam practice.'),
          companies, []);
      expect(
          result.breakdown.competitionSaturation + result.breakdown.opportunity,
          closeTo(100.0, 0.01));
    });
  });
}
