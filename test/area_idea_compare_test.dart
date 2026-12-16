import 'package:flutter_test/flutter_test.dart';

import 'package:venturex/data/cloud_models.dart';
import 'package:venturex/data/models.dart';
import 'package:venturex/logic/area_analysis.dart';

StartupIdea _idea({
  required String id,
  required String city,
  required String title,
  required String description,
  required int reviewCount,
  required double rating,
  bool isSynthetic = false,
}) =>
    StartupIdea(
      id: id,
      title: title,
      tagline: '',
      description: description,
      category: 'edtech',
      problem: '',
      solution: '',
      targetAudience: '',
      ownerId: 'owner-$id',
      ownerName: 'Founder',
      averageRating: rating,
      reviewCount: reviewCount,
      publishedAt: DateTime.utc(2025),
      country: 'India',
      stateRegion: 'State',
      city: city,
      isSynthetic: isSynthetic,
    );

EvaluationEntity _evaluation() => const EvaluationEntity(
      userId: 1,
      ideaName: 'Learning helper',
      category: 'EdTech',
      problemStatement: 'Help students prepare for exams',
      targetAudience: 'College students',
      revenueModel: 'Subscription',
      budget: 100000,
      teamSize: 3,
      marketDemand: 0,
      painPointGap: 0,
      competitionSaturation: 0,
      feasibility: 0,
      viabilityScore: 0,
      verdict: 'Tweak',
      recommendations: '',
      competitors: '',
      painPoints: '',
      createdAt: 1,
    );

void main() {
  test('compares the same idea using real city evidence only', () {
    final signals = AreaIdeaAnalyzer.compareIndiaCities(
      _evaluation(),
      [
        _idea(
          id: 'bengaluru',
          city: 'Bengaluru',
          title: 'Local study support',
          description: 'Students need affordable help preparing for exams.',
          reviewCount: 24,
          rating: 4.5,
        ),
        _idea(
          id: 'mumbai',
          city: 'Mumbai',
          title: 'Exam preparation courses',
          description: 'Affordable courses for students preparing for exams.',
          reviewCount: 6,
          rating: 3.2,
        ),
        _idea(
          id: 'seeded',
          city: 'Hyderabad',
          title: 'Sample course app',
          description: 'Exam preparation for students.',
          reviewCount: 100,
          rating: 5,
          isSynthetic: true,
        ),
      ],
    );

    expect(signals.map((signal) => signal.city), ['Bengaluru', 'Mumbai']);
    expect(signals.first.score, greaterThan(signals.last.score!));
    expect(signals.first.reviewCount, 24);
  });

  test('does not score a city without published review evidence', () {
    final signals = AreaIdeaAnalyzer.compareIndiaCities(
      _evaluation(),
      [
        _idea(
          id: 'no-reviews',
          city: 'Pune',
          title: 'Study group',
          description: 'Small group learning for college exams.',
          reviewCount: 0,
          rating: 0,
        ),
      ],
    );

    expect(signals, hasLength(1));
    expect(signals.single.score, isNull);
    expect(signals.single.averageRating, isNull);
  });
}
