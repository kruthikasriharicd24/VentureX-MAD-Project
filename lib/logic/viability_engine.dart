import 'dart:math' as math;

import 'package:venturex/data/market_data.dart';
import 'package:venturex/logic/area_fit.dart';
import 'package:venturex/logic/types.dart';
import 'package:venturex/logic/validation_tools.dart';

/// Offline startup scoring. Dataset values are directional, not forecasts.
class ViabilityEngine {
  ViabilityEngine._();

  static const Map<String, double> weights = {
    'Market demand': 0.25,
    'Problem match': 0.20,
    'Room to stand out': 0.20,
    'Area fit': 0.15,
    'Founder readiness': 0.20,
  };

  static bool categoriesMatch(String first, String second) =>
      MarketData.canonicalCategory(first) ==
      MarketData.canonicalCategory(second);

  static EvaluationResult evaluate(
    EvaluationInput input, {
    LocalReviewEvidence reviewEvidence = const LocalReviewEvidence(),
  }) {
    final category = MarketData.canonicalCategory(input.category);
    final profile = MarketData.category(category);
    final market = profile ?? MarketData.categories.first;
    final audience =
        input.segment.isEmpty ? input.targetAudience : input.segment;
    final rankedCities = AreaFitEngine.rankCities(
      category: category,
      targetAudience: audience,
      selectedCity: input.selectedCity,
    );
    final bestFitCities = rankedCities.take(3).toList();
    final selectedCity = AreaFitEngine.scoreCity(
      city: input.selectedCity,
      category: category,
      targetAudience: audience,
    );
    final area = selectedCity?.score ??
        (bestFitCities.isEmpty ? 50.0 : bestFitCities.first.score);
    final cityForDemand =
        selectedCity ?? (bestFitCities.isEmpty ? null : bestFitCities.first);
    final marketDemand = _marketDemand(
      market,
      cityForDemand?.demand ?? 50,
      reviewEvidence,
    );
    final problem = _problemMatch(input, market, reviewEvidence);
    final competitorData = _competitors(input, category, reviewEvidence);
    final roomToStandOut =
        _competitionRoom(competitorData.snapshots, competitorData.matches);
    final readiness = _founderReadiness(input, market);
    final scores = [
      marketDemand,
      problem.score,
      roomToStandOut,
      area,
      readiness.score,
    ];
    final overall = scores[0] * weights['Market demand']! +
        scores[1] * weights['Problem match']! +
        scores[2] * weights['Room to stand out']! +
        scores[3] * weights['Area fit']! +
        scores[4] * weights['Founder readiness']!;

    final evidence = [
      _marketEvidence(reviewEvidence),
      problem.evidence,
      _competitionEvidence(
        competitorData.snapshots.length,
        competitorData.matches,
      ),
      selectedCity == null || selectedCity.hasBundledEvidence ? 0.85 : 0.45,
      readiness.evidence,
    ];
    final confidence = evidence[0] * weights['Market demand']! +
        evidence[1] * weights['Problem match']! +
        evidence[2] * weights['Room to stand out']! +
        evidence[3] * weights['Area fit']! +
        evidence[4] * weights['Founder readiness']!;
    final confidenceLevel = confidence >= 0.80
        ? 'High'
        : confidence >= 0.60
            ? 'Medium'
            : 'Low';
    final margin = 8 + (1 - confidence) * 24;
    final low = (overall - margin).clamp(0, 100).toDouble();
    final high = (overall + margin).clamp(0, 100).toDouble();

    final factors = [
      EvaluationFactor(
        name: 'Market demand',
        score: marketDemand,
        weight: weights['Market demand']!,
        evidence: evidence[0],
        reason:
            _marketReason(market, cityForDemand?.city ?? 'the leading city'),
      ),
      EvaluationFactor(
        name: 'Problem match',
        score: problem.score,
        weight: weights['Problem match']!,
        evidence: evidence[1],
        reason: problem.reason,
      ),
      EvaluationFactor(
        name: 'Room to stand out',
        score: roomToStandOut,
        weight: weights['Room to stand out']!,
        evidence: evidence[2],
        reason: _competitionReason(
          competitorData.snapshots.length,
          competitorData.matches,
        ),
      ),
      EvaluationFactor(
        name: 'Area fit',
        score: area,
        weight: weights['Area fit']!,
        evidence: evidence[3],
        reason: _areaReason(selectedCity, bestFitCities),
      ),
      EvaluationFactor(
        name: 'Founder readiness',
        score: readiness.score,
        weight: weights['Founder readiness']!,
        evidence: evidence[4],
        reason: readiness.reason,
      ),
    ];

    final verdict = overall >= 75
        ? 'Go'
        : overall >= 50
            ? 'Tweak'
            : 'Reconsider';
    final recommendations = _recommendations(
      factors,
      problem.matchedKeywords,
      input,
      readiness,
      competitorData.matches,
      selectedCity,
      bestFitCities,
    );
    final competitionPressure = 100 - roomToStandOut;
    return EvaluationResult(
      breakdown: ScoreBreakdown(
        marketDemand: marketDemand,
        painPointGap: problem.score,
        competitionSaturation: competitionPressure,
        opportunity: roomToStandOut,
        feasibility: readiness.score,
        areaFit: area,
        founderReadiness: readiness.score,
        viability: overall,
      ),
      verdict: verdict,
      recommendations: recommendations,
      competitors: competitorData.matches,
      painPoints: const [],
      negativeReviewCount: reviewEvidence.complaintTexts.length,
      categoryReviewCount: reviewEvidence.count,
      formula:
          'Market demand 25% + problem match 20% + room to stand out 20% + area fit 15% + founder readiness 20%.',
      explanation:
          'A weighted summary of your idea details and bundled market and city estimates. It is not a probability of success.',
      confidenceLow: low,
      confidenceHigh: high,
      stability: confidenceLevel,
      factors: factors,
      confidenceLevel: confidenceLevel,
      bestFitCities: [
        for (final city in bestFitCities)
          CityRecommendation(
            city: city.city,
            state: city.state,
            score: city.score,
            demand: city.demand,
            competitorCount: city.competitorCount,
            ecosystem: city.ecosystem,
            audienceFit: city.audienceFit,
            talent: city.talent,
            reason: city.reason,
          ),
      ],
      sensitivity: _sensitivity(readiness, overall),
    );
  }

  static WhatIfProjection project(
    EvaluationInput input,
    ScoreBreakdown baseline, {
    LocalReviewEvidence reviewEvidence = const LocalReviewEvidence(),
  }) {
    final adjusted = evaluate(input, reviewEvidence: reviewEvidence);
    final delta = adjusted.breakdown.viability - baseline.viability;
    return WhatIfProjection(
      score: adjusted.breakdown.viability,
      delta: delta,
      combinedFeasibility: adjusted.breakdown.founderReadiness,
      note: delta >= 0
          ? 'These changes strengthen the current estimate.'
          : 'These changes lower the current estimate.',
    );
  }

  static double _marketDemand(
    MarketCategoryData category,
    int cityDemand,
    LocalReviewEvidence reviews,
  ) {
    final growth = switch (category.growth) {
      'rising' => 85.0,
      'stable' => 60.0,
      _ => 35.0,
    };
    final reviewBonus = reviews.count <= 0
        ? 0.0
        : math.min(
            5.0,
            math.min(5, reviews.count) * 0.4 +
                math.max(0, reviews.averageSentiment) * 2.0,
          );
    return (0.45 * category.marketSizeIndex +
            0.20 * growth +
            0.35 * cityDemand +
            reviewBonus)
        .clamp(0.0, 100.0)
        .toDouble();
  }

  static _ProblemMatch _problemMatch(
    EvaluationInput input,
    MarketCategoryData category,
    LocalReviewEvidence reviews,
  ) {
    final text = _tokens(
      '${input.ideaName} ${input.problemStatement} ${input.targetAudience}',
    );
    final keywords = category.painKeywords;
    final matched = keywords
        .where((keyword) => _tokens(keyword).any(text.contains))
        .toList();
    final overlap = matched.length / keywords.length;
    final clarity = math.min(1.0, text.length / 24);
    final complaintOverlap = reviews.complaintTexts
        .where((complaint) => _tokens(complaint).any((token) =>
            keywords.any((keyword) => _tokens(keyword).contains(token))))
        .length;
    final score =
        (90 * overlap + 10 * clarity + math.min(8, complaintOverlap * 2))
            .clamp(0.0, 100.0)
            .toDouble();
    final reason = matched.isEmpty
        ? 'Your description does not yet mention many common needs in this category.'
        : 'Your description mentions ${matched.length} common needs, including ${matched.take(3).join(', ')}.';
    final evidence = (0.25 +
            math.min(0.60, overlap * 1.2) +
            (reviews.complaintTexts.isEmpty ? 0 : 0.10))
        .clamp(0.0, 1.0)
        .toDouble();
    return _ProblemMatch(
      score: score,
      evidence: evidence,
      reason: reason,
      matchedKeywords: matched,
    );
  }

  static _CompetitorSet _competitors(
    EvaluationInput input,
    String category,
    LocalReviewEvidence reviewEvidence,
  ) {
    final categoryCompanies = MarketData.competitors
        .where((company) =>
            MarketData.canonicalCategory(company.category) == category)
        .toList();
    final ideaTokens = _tokens(
      '${input.ideaName} ${input.problemStatement} ${input.targetAudience} ${input.revenueModel}',
    );
    final matches = [
      for (final company in categoryCompanies)
        CompetitorMatch(
          name: company.name,
          similarity: _similarity(
            ideaTokens,
            _tokens('${company.name} ${company.description}'),
          ),
          rating: 0,
          category: company.category,
          whyTerms: _tokens('${company.name} ${company.description}')
              .where(ideaTokens.contains)
              .toSet()
              .take(4)
              .toList(),
          description: company.description,
          city: company.city,
          foundedYear: company.foundedYear,
          stage: company.stage,
          localReviewCount: reviewEvidence
                  .competitors[company.name.toLowerCase()]?.reviewCount ??
              0,
          localReviewSentiment: reviewEvidence
                  .competitors[company.name.toLowerCase()]?.averageSentiment ??
              0,
        ),
    ]..sort((a, b) {
        final bySimilarity = b.similarity.compareTo(a.similarity);
        return bySimilarity == 0 ? a.name.compareTo(b.name) : bySimilarity;
      });
    return _CompetitorSet(
      snapshots: categoryCompanies,
      matches: matches.take(5).toList(),
    );
  }

  static double _competitionRoom(
    List<CompetitorSnapshot> snapshots,
    List<CompetitorMatch> matches,
  ) {
    if (snapshots.isEmpty) return 50;
    final density = math.min(100, snapshots.length * 12);
    final maturity = snapshots
            .map((company) => switch (company.stage.toLowerCase()) {
                  'public' => 100.0,
                  'established' => 80.0,
                  'growth' => 65.0,
                  _ => 45.0,
                })
            .fold<double>(0, (total, score) => total + score) /
        snapshots.length;
    final closeSimilarity = matches
            .take(3)
            .map((match) => match.similarity * 100)
            .fold<double>(0, (total, score) => total + score) /
        math.max(1, math.min(3, matches.length));
    final localFeedbackPressure = matches.fold<double>(
      0,
      (total, match) =>
          total +
          math.min(
            2.0,
            match.localReviewCount *
                0.4 *
                ((match.localReviewSentiment + 1) / 2),
          ),
    );
    return (100 -
            density * 0.45 -
            maturity * 0.25 -
            closeSimilarity * 0.30 -
            math.min(10, localFeedbackPressure))
        .clamp(0.0, 100.0)
        .toDouble();
  }

  static _Readiness _founderReadiness(
    EvaluationInput input,
    MarketCategoryData category,
  ) {
    final budget = input.budget;
    final (minimum, target) = switch (category.fundingNeed) {
      'low' => (10000.0, 100000.0),
      'high' => (75000.0, 750000.0),
      _ => (30000.0, 300000.0),
    };
    final budgetScore = budget <= 0
        ? 0.0
        : (45 + (budget - minimum) / (target - minimum) * 55)
            .clamp(0.0, 100.0)
            .toDouble();
    final teamScore = switch (input.teamSize) {
      <= 0 => 0.0,
      1 => 45.0,
      2 => 65.0,
      <= 5 => 85.0,
      _ => 95.0,
    };
    final problemWords = _tokens(input.problemStatement);
    final clarityScore = math.min(100.0, problemWords.length * 5.0);
    final revenueTokens = _tokens(input.revenueModel);
    const earningSignals = {
      'subscription',
      'commission',
      'fee',
      'freemium',
      'license',
      'sale',
      'transaction',
      'advertising',
      'membership',
    };
    var monetizationScore = revenueTokens.any(earningSignals.contains)
        ? 90.0
        : revenueTokens.length >= 3
            ? 70.0
            : 45.0;
    if (input.pricePoint > 0) {
      final priceFit = _priceFit(input.pricePoint, category.monthlySpendBand);
      monetizationScore = monetizationScore * 0.40 + priceFit * 0.60;
    }
    if (input.segment.isNotEmpty) {
      final segmentTokens = _tokens(input.segment);
      final audienceTokens = _tokens(input.targetAudience);
      final segmentFit =
          segmentTokens.intersection(audienceTokens).isNotEmpty ? 90.0 : 65.0;
      monetizationScore = monetizationScore * 0.90 + segmentFit * 0.10;
    }
    final baseScore = 0.30 * budgetScore +
        0.20 * teamScore +
        0.25 * clarityScore +
        0.25 * monetizationScore;
    final validationBonus =
        ValidationToolsData.readinessBonusFor(input.customerValidationYesCount);
    final score = (baseScore + validationBonus).clamp(0, 100).toDouble();
    final weakest = [
      ('budget', budgetScore),
      ('team', teamScore),
      ('problem detail', clarityScore),
      ('money-making plan', monetizationScore),
    ]..sort((a, b) => a.$2.compareTo(b.$2));
    final readinessReason = weakest.first.$2 >= 75
        ? 'Your budget, team and money-making plan provide a good starting base.'
        : 'Your ${weakest.first.$1} is the main area to strengthen before launch.';
    final reason = input.customerValidationYesCount == 0
        ? readinessReason
        : '$readinessReason You report that ${input.customerValidationYesCount} people said yes; this is an early signal, not proof of demand.';
    final evidence = (0.35 +
            (input.budget > 0 ? 0.10 : 0) +
            (input.teamSize > 0 ? 0.10 : 0) +
            (problemWords.length >= 5 ? 0.10 : 0) +
            (revenueTokens.length >= 2 ? 0.10 : 0) +
            ValidationToolsData.evidenceBonusFor(
                input.customerValidationYesCount))
        .clamp(0.0, 1.0)
        .toDouble();
    return _Readiness(
      score: score,
      evidence: evidence,
      reason: reason,
      budgetScore: budgetScore,
      teamScore: teamScore,
    );
  }

  static double _marketEvidence(LocalReviewEvidence reviews) =>
      (0.80 + math.min(0.20, reviews.count * 0.02)).clamp(0.0, 1.0).toDouble();

  static double _competitionEvidence(
    int competitorCount,
    List<CompetitorMatch> matches,
  ) {
    final localReviews =
        matches.fold<int>(0, (total, match) => total + match.localReviewCount);
    return (0.45 +
            math.min(0.35, competitorCount * 0.07) +
            math.min(0.20, localReviews * 0.02))
        .clamp(0.0, 1.0)
        .toDouble();
  }

  static String _marketReason(MarketCategoryData category, String city) =>
      'The ${category.growth} category outlook and $city city estimates support demand.';

  static String _competitionReason(
    int count,
    List<CompetitorMatch> matches,
  ) {
    if (count == 0) {
      return 'No companies are listed in this category snapshot; that does not mean there are no competitors.';
    }
    final closest =
        matches.isEmpty ? '' : ' Closest listed: ${matches.first.name}.';
    final reviewCount =
        matches.fold<int>(0, (total, match) => total + match.localReviewCount);
    final reviews = reviewCount == 0
        ? ''
        : ' We also used $reviewCount matching local reviews.';
    return '$count listed companies help show how crowded this category may be.$closest$reviews';
  }

  static String _areaReason(
    CityFitSignal? selected,
    List<CityFitSignal> recommendations,
  ) {
    if (selected != null) {
      if (!selected.hasBundledEvidence) {
        return 'Your selected city is not in the bundled list, so this area score uses neutral starting estimates.';
      }
      return '${selected.label} scores ${selected.score.round()}/100 for the audience you described.';
    }
    final city = recommendations.isEmpty ? null : recommendations.first;
    if (city == null) return 'No city estimate is available for this category.';
    return '${city.label} is the strongest match for the target audience in the city estimates.';
  }

  static List<String> _recommendations(
    List<EvaluationFactor> factors,
    List<String> matched,
    EvaluationInput input,
    _Readiness readiness,
    List<CompetitorMatch> competitors,
    CityFitSignal? selectedCity,
    List<CityFitSignal> bestCities,
  ) {
    final ordered = [...factors]..sort((a, b) => a.score.compareTo(b.score));
    final suggestions = <String>[];
    if (matched.length < 3) {
      suggestions.add(
        'Talk with five people in your target audience and write down the problem they most want solved.',
      );
    }
    if (readiness.budgetScore < 60) {
      suggestions.add(
        'List the first costs you must cover and check whether your current budget can meet them.',
      );
    }
    if (readiness.teamScore < 70) {
      suggestions.add(
        'Identify the key skills needed for a small first version and who on your team can provide them.',
      );
    }
    if (competitors.isNotEmpty && competitors.first.similarity > 0.2) {
      suggestions.add(
        'Compare your offer with ${competitors.first.name} and make one customer benefit clearly different.',
      );
    }
    if (selectedCity == null && bestCities.isNotEmpty) {
      suggestions.add(
        'Test the idea with potential customers in ${bestCities.first.city} before choosing where to launch.',
      );
    }
    if (ordered.first.score < 55 &&
        ordered.first.name == 'Founder readiness' &&
        input.revenueModel.trim().length < 8) {
      suggestions.add(
        'Write down who will pay, what they pay for, and how often they pay.',
      );
    }
    if (suggestions.isEmpty) {
      suggestions.add(
        'Run a small customer test and update your assumptions with what people actually do.',
      );
    }
    return suggestions.take(4).toList();
  }

  static List<SensitivityFactor> _sensitivity(
    _Readiness readiness,
    double overall,
  ) {
    final budgetGain = 0.25 * 0.30 * (100 - readiness.budgetScore);
    final teamGain = 0.25 * 0.20 * (100 - readiness.teamScore);
    return [
      SensitivityFactor(
        name: 'Budget',
        low: overall,
        high: (overall + budgetGain).clamp(0.0, 100.0).toDouble(),
        delta: budgetGain,
        detail: 'The estimate if the budget better covers the first costs.',
      ),
      SensitivityFactor(
        name: 'Team',
        low: overall,
        high: (overall + teamGain).clamp(0.0, 100.0).toDouble(),
        delta: teamGain,
        detail: 'The estimate if the team has the skills needed to build.',
      ),
    ];
  }

  static double _similarity(Set<String> idea, Set<String> company) {
    if (idea.isEmpty || company.isEmpty) return 0;
    final shared = idea.intersection(company).length;
    final union = idea.union(company).length;
    return union == 0 ? 0 : shared / union;
  }

  static double _priceFit(double price, String spendBand) {
    final numbers = RegExp(r'\d[\d,]*')
        .allMatches(spendBand)
        .map((match) => double.tryParse(match.group(0)!.replaceAll(',', '')))
        .whereType<double>()
        .toList();
    if (numbers.length < 2) return 60;
    final low = numbers.first;
    final high = numbers.last;
    if (price >= low && price <= high) {
      final midpoint = (low + high) / 2;
      final halfRange = math.max(1.0, (high - low) / 2);
      return 90 - ((price - midpoint).abs() / halfRange) * 40;
    }
    final distance = price < low ? low - price : price - high;
    final range = math.max(1.0, high - low);
    return (50 - distance / range * 40).clamp(20.0, 50.0).toDouble();
  }

  static Set<String> _tokens(String text) {
    const stopWords = {
      'and',
      'are',
      'for',
      'from',
      'have',
      'into',
      'its',
      'our',
      'that',
      'the',
      'their',
      'this',
      'those',
      'with',
      'will',
      'your',
      'you',
    };
    return RegExp(r'[a-z0-9]+')
        .allMatches(text.toLowerCase())
        .map((match) => _stem(match.group(0)!))
        .where((token) => token.length > 2 && !stopWords.contains(token))
        .toSet();
  }

  static String _stem(String token) {
    if (token.length > 5 && token.endsWith('ing')) {
      return token.substring(0, token.length - 3);
    }
    if (token.length > 4 && token.endsWith('ed')) {
      return token.substring(0, token.length - 2);
    }
    if (token.length > 3 && token.endsWith('s')) {
      return token.substring(0, token.length - 1);
    }
    return token;
  }
}

class _ProblemMatch {
  const _ProblemMatch({
    required this.score,
    required this.evidence,
    required this.reason,
    required this.matchedKeywords,
  });

  final double score;
  final double evidence;
  final String reason;
  final List<String> matchedKeywords;
}

class _CompetitorSet {
  const _CompetitorSet({required this.snapshots, required this.matches});

  final List<CompetitorSnapshot> snapshots;
  final List<CompetitorMatch> matches;
}

class _Readiness {
  const _Readiness({
    required this.score,
    required this.evidence,
    required this.reason,
    required this.budgetScore,
    required this.teamScore,
  });

  final double score;
  final double evidence;
  final String reason;
  final double budgetScore;
  final double teamScore;
}
