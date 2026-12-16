import 'dart:math' as math;

import 'package:venturex/data/models.dart';
import 'package:venturex/logic/aspects.dart';
import 'package:venturex/logic/tfidf.dart';
import 'package:venturex/logic/types.dart';

/// The explainable, on-device scoring engine. Classical rules only.
class ViabilityEngine {
  ViabilityEngine._();

  static const double weightDemand = 0.30;
  static const double weightGap = 0.30;
  static const double weightOpportunity = 0.20;
  static const double weightFeasibility = 0.20;

  static const Map<String, double> budgetBenchmark = {
    'EdTech': 80000,
    'FinTech': 150000,
    'Food Delivery': 200000,
    'HealthTech': 120000,
    'E-commerce': 100000,
    'Mobility': 250000,
    'SaaS': 60000,
  };

  static const String formula =
      'Viability = 0.30×Market Demand + 0.30×Pain-Point Gap + '
      '0.20×(100−Competition Saturation) + 0.20×Feasibility';

  static EvaluationResult evaluate(
    EvaluationInput input,
    List<CompanyEntity> companies,
    List<ReviewEntity> reviews,
  ) {
    final categoryCompanies = companies
        .where((c) => categoriesMatch(c.category, input.category))
        .toList();
    final categoryIds = categoryCompanies.map((c) => c.id).toSet();
    final categoryReviews =
        reviews.where((r) => categoryIds.contains(r.companyId)).toList();

    final demand = marketDemand(categoryReviews.length, categoryReviews);
    final negativeReviews = categoryReviews
        .where((r) => r.rating <= 2 || r.sentimentScore < -0.15)
        .toList();

    final corpus = <String>[
      '${input.problemStatement} ${input.targetAudience} ${input.ideaName}',
      ...AspectExtractor.all.map(AspectExtractor.phrase),
      ...negativeReviews.take(40).map((r) => r.text),
      ...companies.map((c) => '${c.name} ${c.description}'),
    ];
    final tfidf = TfidfSimilarity(corpus);
    final problemVector =
        tfidf.vector('${input.problemStatement} ${input.targetAudience}');

    final gap = painPointGap(negativeReviews, problemVector, tfidf);
    final competitionData = competition(input, companies, reviews, tfidf);
    final saturation = competitionData.saturation;
    final opportunity = 100.0 - saturation;
    final feasibilityScore = feasibility(input);

    final viability = (weightDemand * demand +
            weightGap * gap +
            weightOpportunity * opportunity +
            weightFeasibility * feasibilityScore)
        .clamp(0.0, 100.0)
        .toDouble();

    final verdict = viability >= 70
        ? 'Go'
        : viability >= 50
            ? 'Tweak'
            : 'Reconsider';
    final painPoints = topPainPoints(negativeReviews);
    final suggestions = recommendations(
      input,
      demand,
      gap,
      saturation,
      feasibilityScore,
      painPoints,
      competitionData.matches,
    );

    return EvaluationResult(
      breakdown: ScoreBreakdown(
        marketDemand: demand,
        painPointGap: gap,
        competitionSaturation: saturation,
        opportunity: opportunity,
        feasibility: feasibilityScore,
        viability: viability,
      ),
      verdict: verdict,
      recommendations: suggestions,
      competitors: competitionData.matches,
      painPoints: painPoints,
      negativeReviewCount: negativeReviews.length,
      categoryReviewCount: categoryReviews.length,
      formula: formula,
      explanation:
          'Based on ${categoryReviews.length} ${input.category} reviews '
          '(${negativeReviews.length} negative) and '
          '${categoryCompanies.length} competitors.',
    );
  }

  static double marketDemand(int reviewCount, List<ReviewEntity> reviews) {
    final volume = reviewCount <= 0
        ? 0.0
        : (math.log(1 + reviewCount) / math.log(41) * 100)
            .toDouble()
            .clamp(0.0, 100.0)
            .toDouble();
    final rating = reviews.isEmpty
        ? 0.0
        : ((reviews.map((r) => r.rating).reduce((a, b) => a + b) /
                    reviews.length -
                1.0) /
            4.0 *
            100.0);
    return (0.6 * volume + 0.4 * rating.clamp(0.0, 100.0).toDouble())
        .clamp(0.0, 100.0)
        .toDouble();
  }

  static double painPointGap(
    List<ReviewEntity> negativeReviews,
    Map<String, double> problemVector,
    TfidfSimilarity tfidf,
  ) {
    final phraseVectors = {
      for (final aspect in AspectExtractor.all)
        aspect: tfidf.vector(AspectExtractor.phrase(aspect))
    };
    var mentions = 0;
    var addressed = 0.0;
    for (final review in negativeReviews) {
      final aspects = review.aspectList.isEmpty
          ? AspectExtractor.extract(review.text)
          : review.aspectList;
      for (final aspect in aspects) {
        final vector = phraseVectors[aspect];
        if (vector == null) continue;
        mentions++;
        final similarity = tfidf.similarityVectors(problemVector, vector);
        addressed += (similarity / 0.35).clamp(0.0, 1.0).toDouble();
      }
    }
    if (mentions == 0) return 25.0;
    return (addressed / mentions * 100).clamp(0.0, 100.0).toDouble();
  }

  static CompetitionData competition(
    EvaluationInput input,
    List<CompanyEntity> companies,
    List<ReviewEntity> reviews,
    TfidfSimilarity tfidf,
  ) {
    final ideaVector = tfidf.vector(
        '${input.ideaName} ${input.problemStatement} ${input.targetAudience}');
    final grouped = <int, List<int>>{};
    for (final review in reviews) {
      grouped.putIfAbsent(review.companyId, () => []).add(review.rating);
    }
    final averageRatings = grouped.map(
      (key, values) =>
          MapEntry(key, values.reduce((a, b) => a + b) / values.length),
    );

    final matches = companies.map((company) {
      final sameCategory = categoriesMatch(company.category, input.category);
      final raw = tfidf.similarityVectors(
          ideaVector, tfidf.vector('${company.name} ${company.description}'));
      final adjusted =
          (raw + (sameCategory ? 0.05 : 0.0)).clamp(0.0, 1.0).toDouble();
      return CompetitorMatch(
        name: company.name,
        similarity: adjusted,
        rating: averageRatings[company.id] ?? 0.0,
        category: company.category,
      );
    }).toList()
      ..sort((a, b) => b.similarity.compareTo(a.similarity));

    final top5 = matches.take(5).toList();
    final avgTop = top5.isEmpty
        ? 0.0
        : top5
                .map((m) => (m.similarity / 0.30).clamp(0.0, 1.0).toDouble())
                .reduce((a, b) => a + b) /
            top5.length;
    final closeCount = matches.where((m) => m.similarity >= 0.12).length;
    final crowd = (closeCount / 8.0).clamp(0.0, 1.0).toDouble();
    final saturation =
        ((0.7 * avgTop + 0.3 * crowd) * 100).clamp(0.0, 100.0).toDouble();
    return CompetitionData(saturation, matches.take(3).toList());
  }

  static double feasibility(EvaluationInput input) {
    final normalizedCategory = normalizeCategory(input.category);
    final benchmark = budgetBenchmark[normalizedCategory] ?? 90000.0;
    final budgetScore = ((input.budget / benchmark) * 70)
        .toDouble()
        .clamp(0.0, 70.0)
        .toDouble();
    final teamScore = input.teamSize == 1
        ? 12.0
        : (input.teamSize >= 2 && input.teamSize <= 8 ? 20.0 : 10.0);
    final planScore = input.revenueModel.trim().isNotEmpty &&
            input.targetAudience.trim().length >= 8
        ? 10.0
        : 4.0;
    return (budgetScore + teamScore + planScore).clamp(0.0, 100.0).toDouble();
  }

  static bool categoriesMatch(String first, String second) =>
      normalizeCategory(first) == normalizeCategory(second);

  static String normalizeCategory(String value) {
    final normalized = value
        .toLowerCase()
        .replaceAll(RegExp(r'[-_]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return switch (normalized) {
      'edtech' || 'education' || 'education technology' => 'EdTech',
      'fintech' || 'finance technology' => 'FinTech',
      'food delivery' => 'Food Delivery',
      'healthtech' || 'health technology' => 'HealthTech',
      'e commerce' || 'ecommerce' => 'E-commerce',
      'mobility' => 'Mobility',
      'saas' || 'software as a service' => 'SaaS',
      _ => value.trim(),
    };
  }

  static List<PainPoint> topPainPoints(List<ReviewEntity> negativeReviews) {
    final counts = <String, int>{};
    for (final review in negativeReviews) {
      final aspects = review.aspectList.isEmpty
          ? AspectExtractor.extract(review.text)
          : review.aspectList;
      for (final aspect in aspects) {
        counts[aspect] = (counts[aspect] ?? 0) + 1;
      }
    }
    final total = counts.values.fold<int>(0, (sum, value) => sum + value);
    final entries = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return entries
        .take(3)
        .map((entry) => PainPoint(
              aspect: entry.key,
              mentions: entry.value,
              share: total == 0 ? 0.0 : entry.value / total,
            ))
        .toList();
  }

  static List<String> recommendations(
    EvaluationInput input,
    double demand,
    double gap,
    double saturation,
    double feasibilityScore,
    List<PainPoint> painPoints,
    List<CompetitorMatch> competitors,
  ) {
    final out = <String>[];
    final audience = input.targetAudience.trim().isEmpty
        ? 'people who may use your idea'
        : input.targetAudience.trim();
    final top = painPoints.isEmpty ? null : painPoints.first;
    if (top != null) {
      final suggestion = switch (top.aspect) {
        'price' =>
          'Test a lower-cost plan with people who fit your target audience ($audience) before choosing your final price.',
        'ux' =>
          'Ask five people in $audience to try your first version and note where they get stuck.',
        'support' =>
          'Choose a clear way for customers to get help and tell them when you will reply.',
        'reliability' =>
          'Test your first version with real users and fix crashes before adding more features.',
        'delivery' =>
          'Show clear delivery times and send customers an update if an order is delayed.',
        'trust' =>
          'Explain in plain language how you protect customer data and handle refunds.',
        _ =>
          'Ask five people in $audience what would make this solution more useful to them.',
      };
      out.add(suggestion);
    } else {
      out.add(
        'Talk to five people who fit your target audience ($audience). Ask how they solve this problem today and what they would change.',
      );
    }
    if (saturation >= 65) {
      out.add(
        'Several similar ideas appear in the available records. Explain what makes yours different for people in your target audience ($audience) before expanding.',
      );
    } else {
      out.add(
        'Test your idea with a small group of potential customers from $audience and use their feedback to choose what to build first.',
      );
    }
    if (gap < 35) {
      out.add(
        'Check that this is a problem people in $audience actually face. Ask five how they handle it now.',
      );
    } else {
      out.add(
        'Your idea lines up with some complaints in the available reviews. Ask potential customers if solving this would help them.',
      );
    }
    if (feasibilityScore < 55) {
      out.add(
        'Start with one small version that fits your current budget and team. Get feedback before investing more.',
      );
    }
    if (demand < 45) {
      out.add(
        'There is limited published feedback to judge demand. Speak with potential customers or test a simple sign-up page before spending more.',
      );
    }
    if (competitors.isNotEmpty && competitors.first.similarity >= 0.12) {
      final closest = competitors.first;
      out.add(
        'Review ${closest.name} and decide what your idea will do differently for people in $audience.',
      );
    }
    return out.take(6).toList();
  }
}

class CompetitionData {
  final double saturation;
  final List<CompetitorMatch> matches;

  const CompetitionData(this.saturation, this.matches);
}
