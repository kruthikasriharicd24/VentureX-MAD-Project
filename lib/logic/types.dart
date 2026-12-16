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
  final int customerValidationYesCount;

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
    this.customerValidationYesCount = 0,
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
    int? customerValidationYesCount,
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
        customerValidationYesCount:
            customerValidationYesCount ?? this.customerValidationYesCount,
      );
}

/// The four explainable sub-scores and the final weighted score.
class ScoreBreakdown {
  final double marketDemand;
  final double painPointGap;
  final double competitionSaturation;
  final double opportunity;
  final double feasibility;
  final double areaFit;
  final double founderReadiness;
  final double viability;

  const ScoreBreakdown({
    required this.marketDemand,
    required this.painPointGap,
    required this.competitionSaturation,
    required this.opportunity,
    required this.feasibility,
    required this.viability,
    this.areaFit = 0,
    this.founderReadiness = 0,
  });
}

class EvaluationFactor {
  const EvaluationFactor({
    required this.name,
    required this.score,
    required this.weight,
    required this.reason,
    required this.evidence,
  });

  final String name;
  final double score;
  final double weight;
  final String reason;
  final double evidence;
}

class CityRecommendation {
  const CityRecommendation({
    required this.city,
    required this.state,
    required this.score,
    required this.demand,
    required this.competitorCount,
    required this.ecosystem,
    required this.audienceFit,
    required this.talent,
    required this.reason,
  });

  final String city;
  final String state;
  final double score;
  final int demand;
  final int competitorCount;
  final int ecosystem;
  final int audienceFit;
  final int talent;
  final String reason;

  String get label => '$city, $state';
}

class CompetitorMatch {
  final String name;
  final double similarity;
  final double rating;
  final String category;
  final double bm25;
  final List<String> whyTerms;
  final String description;
  final String city;
  final int? foundedYear;
  final String stage;
  final int localReviewCount;
  final double localReviewSentiment;

  const CompetitorMatch({
    required this.name,
    required this.similarity,
    required this.rating,
    required this.category,
    this.bm25 = 0,
    this.whyTerms = const [],
    this.description = '',
    this.city = '',
    this.foundedYear,
    this.stage = '',
    this.localReviewCount = 0,
    this.localReviewSentiment = 0,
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
  final List<EvaluationFactor> factors;
  final String confidenceLevel;
  final List<CityRecommendation> bestFitCities;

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
    this.factors = const [],
    this.confidenceLevel = 'Low',
    this.bestFitCities = const [],
  });
}

class LocalReviewEvidence {
  const LocalReviewEvidence({
    this.count = 0,
    this.averageSentiment = 0,
    this.complaintTexts = const [],
    this.competitors = const {},
  });

  final int count;
  final double averageSentiment;
  final List<String> complaintTexts;
  final Map<String, LocalCompanyFeedback> competitors;
}

class LocalCompanyFeedback {
  const LocalCompanyFeedback({
    required this.reviewCount,
    required this.averageSentiment,
  });

  final int reviewCount;
  final double averageSentiment;
}

class ParsedCompetitor {
  final String name;
  final double similarity;
  final double rating;
  final String category;
  final double bm25;
  final String why;
  final String stage;
  final String city;
  final int? foundedYear;
  final String description;
  final int localReviewCount;
  final double localReviewSentiment;

  const ParsedCompetitor({
    required this.name,
    required this.similarity,
    required this.rating,
    required this.category,
    this.bm25 = 0,
    this.why = '',
    this.stage = '',
    this.city = '',
    this.foundedYear,
    this.description = '',
    this.localReviewCount = 0,
    this.localReviewSentiment = 0,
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
