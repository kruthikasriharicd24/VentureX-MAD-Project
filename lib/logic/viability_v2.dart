import 'dart:math' as math;

import 'package:venturex/data/models.dart';
import 'package:venturex/logic/clustering.dart';
import 'package:venturex/logic/sentiment.dart';
import 'package:venturex/logic/tfidf.dart';
import 'package:venturex/logic/types.dart';
import 'package:venturex/logic/viability.dart';

/// Explainability layer around the untouched classical scoring engine.
///
/// The base score, verdict and four components come from [ViabilityEngine].
/// v2 only adds deterministic uncertainty, clustering, sensitivity and live
/// projections, so all existing seeded and unit-test expectations remain valid.
class ViabilityV2 {
  ViabilityV2._();

  static const int defaultRuns = 1000;

  static const Map<String, double> priceBenchmark = {
    'EdTech': 199,
    'FinTech': 499,
    'Food Delivery': 149,
    'HealthTech': 399,
    'E-commerce': 299,
    'Mobility': 249,
    'SaaS': 799,
  };

  /// Full evaluation with v2 evidence attached.
  static EvaluationResult evaluate(
    EvaluationInput input,
    List<CompanyEntity> companies,
    List<ReviewEntity> reviews, {
    int runs = defaultRuns,
  }) {
    final base = ViabilityEngine.evaluate(input, companies, reviews);
    final interval =
        confidenceInterval(base, input, companies, reviews, runs: runs);
    final themes = NegativeClusterer.cluster(
      negativeSentences(input, companies, reviews),
      k: 3,
    );
    final enrichedCompetitors =
        _enrichCompetitors(input, companies, base.competitors);
    final sensitivity = sensitivityAnalysis(input, base);

    return EvaluationResult(
      breakdown: base.breakdown,
      verdict: base.verdict,
      recommendations: [
        ...base.recommendations,
        'The score may change as more feedback becomes available. Use it as a guide, not a promise of success.',
      ],
      competitors: enrichedCompetitors,
      painPoints: base.painPoints,
      negativeReviewCount: base.negativeReviewCount,
      categoryReviewCount: base.categoryReviewCount,
      formula: base.formula,
      explanation: base.explanation,
      confidenceLow: interval.$1,
      confidenceHigh: interval.$2,
      stability: _stabilityLabel(interval.$1, interval.$2),
      themes: themes,
      sensitivity: sensitivity,
    );
  }

  /// Deterministic percentile interval for the weighted score.
  static (double, double) confidenceInterval(
    EvaluationResult base,
    EvaluationInput input,
    List<CompanyEntity> companies,
    List<ReviewEntity> reviews, {
    int runs = defaultRuns,
  }) {
    final count = runs < 32 ? 32 : runs;
    final reviewCount = math.max(1, base.categoryReviewCount);
    final negativeCount = math.max(1, base.negativeReviewCount);
    final companyCount = math.max(1, companies.length);
    final margins = <double>[
      12 / math.sqrt(reviewCount) + 2,
      10 / math.sqrt(negativeCount) + 3,
      8 / math.sqrt(companyCount + 1) + 2,
      4,
    ];
    final random = _DeterministicRandom(_seed(input));
    final samples = <double>[];
    for (var i = 0; i < count; i++) {
      final demand = _perturb(
          base.breakdown.marketDemand, margins[0], random.nextDouble());
      final gap = _perturb(
          base.breakdown.painPointGap, margins[1], random.nextDouble());
      final opportunity =
          _perturb(base.breakdown.opportunity, margins[2], random.nextDouble());
      final feasibility =
          _perturb(base.breakdown.feasibility, margins[3], random.nextDouble());
      samples.add(
        (ViabilityEngine.weightDemand * demand +
                ViabilityEngine.weightGap * gap +
                ViabilityEngine.weightOpportunity * opportunity +
                ViabilityEngine.weightFeasibility * feasibility)
            .clamp(0.0, 100.0)
            .toDouble(),
      );
    }
    samples.sort();
    final lowIndex = (0.05 * (samples.length - 1)).round();
    final highIndex = (0.95 * (samples.length - 1)).round();
    return (samples[lowIndex], samples[highIndex]);
  }

  static String _stabilityLabel(double low, double high) {
    final width = high - low;
    if (width < 10) return 'High';
    if (width < 18) return 'Medium';
    return 'Low';
  }

  static double _perturb(double value, double margin, double unit) =>
      (value + (unit * 2 - 1) * margin).clamp(0.0, 100.0).toDouble();

  static int _seed(EvaluationInput input) {
    var seed = 2166136261;
    for (final codeUnit
        in '${input.ideaName}${input.problemStatement}${input.category}'
            .codeUnits) {
      seed = ((seed ^ codeUnit) * 16777619) & 0x7fffffff;
    }
    return seed == 0 ? 1 : seed;
  }

  /// Selects negative feedback that matches this idea's problem and audience.
  static List<String> negativeSentences(
    EvaluationInput input,
    List<CompanyEntity> companies,
    List<ReviewEntity> reviews,
  ) {
    final ids = companies
        .where(
            (c) => ViabilityEngine.categoriesMatch(c.category, input.category))
        .map((c) => c.id)
        .toSet();
    final out = <String>[];
    for (final review in reviews.where((r) => ids.contains(r.companyId))) {
      final negative = review.rating <= 2 || review.sentimentScore < -0.15;
      if (!negative) continue;
      final clauses = SentimentScorer.splitSentences(review.text)
          .where((clause) => SentimentScorer.scoreV2(clause) < 0.05)
          .toList();
      out.addAll(clauses.isEmpty ? [review.text] : clauses);
    }
    final query = [
      input.problemStatement,
      input.targetAudience,
      input.ideaName,
    ].where((part) => part.trim().isNotEmpty).join(' ');
    final similarity = TfidfSimilarity([...out, query]);
    final queryVector = similarity.vector(query);
    if (queryVector.isEmpty) return const [];
    final relevant = <MapEntry<String, double>>[
      for (final sentence in out)
        MapEntry(
          sentence,
          similarity.similarityVectors(
            queryVector,
            similarity.vector(sentence),
          ),
        ),
    ]..sort((a, b) => b.value.compareTo(a.value));
    return relevant
        .where((entry) => entry.value >= 0.02)
        .take(30)
        .map((entry) => entry.key)
        .toList();
  }

  static List<CompetitorMatch> _enrichCompetitors(
    EvaluationInput input,
    List<CompanyEntity> companies,
    List<CompetitorMatch> base,
  ) {
    if (companies.isEmpty || base.isEmpty) return base;
    final documents = [
      for (final company in companies) '${company.name} ${company.description}',
    ];
    final ranker = TfidfSimilarity(documents);
    final ranked = ranker.rank(
      '${input.ideaName} ${input.problemStatement} ${input.targetAudience}',
      limit: companies.length,
    );
    final byIndex = {for (final item in ranked) item.index: item};
    return base.map((match) {
      final index = companies.indexWhere((c) => c.name == match.name);
      final item = index < 0 ? null : byIndex[index];
      return CompetitorMatch(
        name: match.name,
        similarity: match.similarity,
        rating: match.rating,
        category: match.category,
        bm25: item?.bm25 ?? 0,
        whyTerms: item?.matchedTerms ?? const [],
      );
    }).toList();
  }

  /// Which inputs would move the stored score, and by roughly how much.
  static List<SensitivityFactor> sensitivityAnalysis(
    EvaluationInput input,
    EvaluationResult base,
  ) {
    final budgetLow = math.max(1.0, input.budget * 0.75);
    final budgetHigh = input.budget * 1.25;
    final lowBudgetFeasibility =
        ViabilityEngine.feasibility(input.copyWith(budget: budgetLow));
    final highBudgetFeasibility =
        ViabilityEngine.feasibility(input.copyWith(budget: budgetHigh));
    final teamLow = math.max(1, input.teamSize - 2);
    final teamHigh = math.min(500, input.teamSize + 2);
    final lowTeamFeasibility =
        ViabilityEngine.feasibility(input.copyWith(teamSize: teamLow));
    final highTeamFeasibility =
        ViabilityEngine.feasibility(input.copyWith(teamSize: teamHigh));

    final clarity =
        (input.problemStatement.trim().length / 120).clamp(0.0, 1.0).toDouble();
    final gapLow = base.breakdown.painPointGap * (0.80 + 0.20 * clarity);
    final gapHigh =
        math.min(100.0, base.breakdown.painPointGap * (1.10 + 0.10 * clarity));

    double delta(double low, double high, double weight) =>
        (weight * (high - low)).clamp(-100.0, 100.0).toDouble();

    return [
      SensitivityFactor(
        name: 'Available budget',
        low: lowBudgetFeasibility,
        high: highBudgetFeasibility,
        delta: delta(lowBudgetFeasibility, highBudgetFeasibility,
            ViabilityEngine.weightFeasibility),
        detail: '${budgetLow.toInt()} → ${budgetHigh.toInt()}',
      ),
      SensitivityFactor(
        name: 'Team size',
        low: lowTeamFeasibility,
        high: highTeamFeasibility,
        delta: delta(lowTeamFeasibility, highTeamFeasibility,
            ViabilityEngine.weightFeasibility),
        detail: '$teamLow → $teamHigh people',
      ),
      SensitivityFactor(
        name: 'Problem clarity',
        low: gapLow,
        high: gapHigh,
        delta: delta(gapLow, gapHigh, ViabilityEngine.weightGap),
        detail: 'how clearly the problem is described',
      ),
    ];
  }

  /// Live, on-device what-if projection. Never persisted as the verdict.
  static WhatIfProjection project(
    EvaluationInput input,
    ScoreBreakdown base, {
    double? budget,
    int? teamSize,
    double? pricePoint,
    String? segment,
  }) {
    final adjusted = input.copyWith(
      budget: budget ?? input.budget,
      teamSize: teamSize ?? input.teamSize,
      pricePoint: pricePoint ?? input.pricePoint,
      segment: segment ?? input.segment,
    );
    final feasibility = ViabilityEngine.feasibility(adjusted);
    final benchmark = priceBenchmark[adjusted.category] ?? 299.0;
    final price = adjusted.pricePoint;
    final priceScore = price <= 0
        ? 70.0
        : (100 - (price - benchmark).abs() / benchmark * 100)
            .clamp(0.0, 100.0)
            .toDouble();
    final chosenSegment = adjusted.segment.trim().toLowerCase();
    final audience = adjusted.targetAudience.toLowerCase();
    final segmentScore = chosenSegment.isEmpty
        ? 70.0
        : audience.contains(chosenSegment)
            ? 100.0
            : 55.0;
    final combined =
        (0.65 * feasibility + 0.25 * priceScore + 0.10 * segmentScore)
            .clamp(0.0, 100.0)
            .toDouble();
    final score = (ViabilityEngine.weightDemand * base.marketDemand +
            ViabilityEngine.weightGap * base.painPointGap +
            ViabilityEngine.weightOpportunity * base.opportunity +
            ViabilityEngine.weightFeasibility * combined)
        .clamp(0.0, 100.0)
        .toDouble();
    return WhatIfProjection(
      score: score,
      delta: score - base.viability,
      combinedFeasibility: combined,
      note: price <= 0
          ? 'Set a price point to see price fit'
          : '${price.toInt()} price vs ${benchmark.toInt()} category benchmark',
    );
  }
}

class _DeterministicRandom {
  _DeterministicRandom(this._state);

  int _state;

  double nextDouble() {
    _state = (_state * 1664525 + 1013904223) & 0x7fffffff;
    return _state / 0x7fffffff;
  }
}
