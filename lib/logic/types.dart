/// Inputs collected by the Idea Evaluator form.
class EvaluationInput {
  final String ideaName;
  final String category;
  final String problemStatement;
  final String targetAudience;
  final String revenueModel;
  final double budget;
  final int teamSize;

  const EvaluationInput({
    required this.ideaName,
    required this.category,
    required this.problemStatement,
    required this.targetAudience,
    required this.revenueModel,
    required this.budget,
    required this.teamSize,
  });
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

  const CompetitorMatch({
    required this.name,
    required this.similarity,
    required this.rating,
    required this.category,
  });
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
  });
}

class ParsedCompetitor {
  final String name;
  final double similarity;
  final double rating;
  final String category;

  const ParsedCompetitor({
    required this.name,
    required this.similarity,
    required this.rating,
    required this.category,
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
