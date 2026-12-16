/// Inputs collected by the Idea Evaluator form.
class EvaluationInput {
  final String ideaName;
  final String category;
  final String problemStatement;
  final String targetAudience;
  final String revenueModel;
  final double budget;
  final int teamSize;
  final String selectedCity;

  /// Optional v2 what-if levers. They never alter the stored base verdict.
  final double pricePoint;
  final String segment;

  const EvaluationInput({
    required this.ideaName,
    required this.category,
    required this.problemStatement,
    required this.targetAudience,
    required this.revenueModel,
    required this.budget,
    required this.teamSize,
    this.selectedCity = '',
    this.pricePoint = 0,
    this.segment = '',
  });

  EvaluationInput copyWith({
    String? ideaName,
    String? category,
    String? problemStatement,
    String? targetAudience,
    String? revenueModel,
    double? budget,
    int? teamSize,
    double? pricePoint,
    String? segment,
    String? selectedCity,
  }) =>
      EvaluationInput(
        ideaName: ideaName ?? this.ideaName,
        category: category ?? this.category,
        problemStatement: problemStatement ?? this.problemStatement,
        targetAudience: targetAudience ?? this.targetAudience,
        revenueModel: revenueModel ?? this.revenueModel,
        budget: budget ?? this.budget,
        teamSize: teamSize ?? this.teamSize,
        selectedCity: selectedCity ?? this.selectedCity,
        pricePoint: pricePoint ?? this.pricePoint,
        segment: segment ?? this.segment,
      );
}

/// The four explainable sub-scores and the final weighted score.
class ScoreBreakdown {
  final double marketDemand;
  final double painPointGap;
  final double competitionSaturation;
  final double opportunity;
  final double feasibility;
  final double viability;

  const ScoreBreakdown({
    required this.marketDemand,
    required this.painPointGap,
    required this.competitionSaturation,
    required this.opportunity,
    required this.feasibility,
    required this.viability,
  });
}

class CompetitorMatch {
  final String name;
  final double similarity;
  final double rating;
  final String category;
  final double bm25;
  final List<String> whyTerms;

  const CompetitorMatch({
    required this.name,
    required this.similarity,
    required this.rating,
    required this.category,
    this.bm25 = 0,
    this.whyTerms = const [],
  });

  String get why => whyTerms.isEmpty
      ? 'shared category and wording'
      : 'matched: ${whyTerms.join(', ')}';
}

class PainPoint {
  final String aspect;
  final int mentions;
  final double share;

  const PainPoint({
    required this.aspect,
    required this.mentions,
    required this.share,
  });
}

/// A k-means theme found in negative review sentences.
class PainTheme {
  final String label;
  final int mentions;
  final double share;
  final String representative;
  final List<String> keywords;

  const PainTheme({
    required this.label,
    required this.mentions,
    required this.share,
    required this.representative,
    this.keywords = const [],
  });
}

/// One "what moves the score?" factor from the sensitivity analysis.
class SensitivityFactor {
  final String name;
  final double low;
  final double high;
  final double delta;
  final String detail;

  const SensitivityFactor({
    required this.name,
    required this.low,
    required this.high,
    required this.delta,
    required this.detail,
  });
}

/// One bucket in the rolling monthly sentiment timeline.
class MonthlySentiment {
  final DateTime month;
  final double averageSentiment;
  final int reviewCount;

  const MonthlySentiment({
    required this.month,
    required this.averageSentiment,
    required this.reviewCount,
  });

  String get shortLabel => '${const [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec'
      ][month.month - 1]} ${month.year % 100}';
}

/// Result of a live what-if projection. The saved verdict never changes.
class WhatIfProjection {
  final double score;
  final double delta;
  final double combinedFeasibility;
  final String note;

  const WhatIfProjection({
    required this.score,
    required this.delta,
    required this.combinedFeasibility,
    required this.note,
  });
}

/// Everything the result screen, history and share sheet need.
class EvaluationResult {
  final ScoreBreakdown breakdown;
  final String verdict;
  final List<String> recommendations;
  final List<CompetitorMatch> competitors;
  final List<PainPoint> painPoints;
  final int negativeReviewCount;
  final int categoryReviewCount;
  final String formula;
  final String explanation;

  // v2 explainability (defaults keep the original engine and tests intact).
  final double confidenceLow;
  final double confidenceHigh;
  final String stability;
  final List<PainTheme> themes;
  final List<SensitivityFactor> sensitivity;

  const EvaluationResult({
    required this.breakdown,
    required this.verdict,
    required this.recommendations,
    required this.competitors,
    required this.painPoints,
    required this.negativeReviewCount,
    required this.categoryReviewCount,
    required this.formula,
    required this.explanation,
    this.confidenceLow = 0,
    this.confidenceHigh = 100,
    this.stability = 'Medium',
    this.themes = const [],
    this.sensitivity = const [],
  });
}

class ParsedCompetitor {
  final String name;
  final double similarity;
  final double rating;
  final String category;
  final double bm25;
  final String why;

  const ParsedCompetitor({
    required this.name,
    required this.similarity,
    required this.rating,
    required this.category,
    this.bm25 = 0,
    this.why = '',
  });
}

class ParsedPainPoint {
  final String aspect;
  final int mentions;
  final double share;

  const ParsedPainPoint({
    required this.aspect,
    required this.mentions,
    required this.share,
  });
}
