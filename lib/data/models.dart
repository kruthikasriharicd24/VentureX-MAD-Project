import 'package:venturex/logic/types.dart';

/// SQLite-backed user row.
class UserEntity {
  final int id;
  final String email;
  final String passwordHash;
  final String salt;
  final String displayName;
  final int createdAt;

  /// Synthetic reviewers only exist to carry seeded feedback. They have no
  /// usable password and are never offered as a sign-in option.
  final bool isSynthetic;

  const UserEntity({
    this.id = 0,
    required this.email,
    required this.passwordHash,
    required this.salt,
    required this.displayName,
    required this.createdAt,
    this.isSynthetic = false,
  });

  factory UserEntity.fromMap(Map<String, Object?> map) => UserEntity(
        id: (map['id'] as num?)?.toInt() ?? 0,
        email: map['email'] as String? ?? '',
        passwordHash: map['password_hash'] as String? ?? '',
        salt: map['salt'] as String? ?? '',
        displayName: map['display_name'] as String? ?? '',
        createdAt: (map['created_at'] as num?)?.toInt() ?? 0,
        isSynthetic: ((map['is_synthetic'] as num?)?.toInt() ?? 0) == 1,
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'email': email,
        'password_hash': passwordHash,
        'salt': salt,
        'display_name': displayName,
        'created_at': createdAt,
        'is_synthetic': isSynthetic ? 1 : 0,
      };

  UserEntity copyWith({
    int? id,
    String? email,
    String? passwordHash,
    String? salt,
    String? displayName,
    int? createdAt,
    bool? isSynthetic,
  }) =>
      UserEntity(
        id: id ?? this.id,
        email: email ?? this.email,
        passwordHash: passwordHash ?? this.passwordHash,
        salt: salt ?? this.salt,
        displayName: displayName ?? this.displayName,
        createdAt: createdAt ?? this.createdAt,
        isSynthetic: isSynthetic ?? this.isSynthetic,
      );
}

/// SQLite-backed company row.
class CompanyEntity {
  final int id;
  final String name;
  final String normalizedName;
  final String category;
  final String description;
  final String website;
  final int? createdBy;
  final int createdAt;

  const CompanyEntity({
    this.id = 0,
    required this.name,
    required this.normalizedName,
    required this.category,
    required this.description,
    required this.website,
    this.createdBy,
    required this.createdAt,
  });

  factory CompanyEntity.fromMap(Map<String, Object?> map) => CompanyEntity(
        id: (map['id'] as num?)?.toInt() ?? 0,
        name: map['name'] as String? ?? '',
        normalizedName: map['normalized_name'] as String? ?? '',
        category: map['category'] as String? ?? '',
        description: map['description'] as String? ?? '',
        website: map['website'] as String? ?? '',
        createdBy: (map['created_by'] as num?)?.toInt(),
        createdAt: (map['created_at'] as num?)?.toInt() ?? 0,
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'normalized_name': normalizedName,
        'category': category,
        'description': description,
        'website': website,
        'created_by': createdBy,
        'created_at': createdAt,
      };
}

/// SQLite-backed review row.
class ReviewEntity {
  final int id;
  final int companyId;
  final int userId;
  final int rating;
  final String title;
  final String text;
  final String aspects;
  final double sentimentScore;
  final int createdAt;
  final int updatedAt;
  final int helpfulCount;

  /// True for seeded demonstration feedback. The UI labels these rows so a
  /// synthetic review is never presented as a real customer quote.
  final bool isSynthetic;

  const ReviewEntity({
    this.id = 0,
    required this.companyId,
    required this.userId,
    required this.rating,
    required this.title,
    required this.text,
    required this.aspects,
    required this.sentimentScore,
    required this.createdAt,
    required this.updatedAt,
    this.helpfulCount = 0,
    this.isSynthetic = false,
  });

  List<String> get aspectList => aspects
      .split(',')
      .map((a) => a.trim())
      .where((a) => a.isNotEmpty)
      .toList();

  factory ReviewEntity.fromMap(Map<String, Object?> map) => ReviewEntity(
        id: (map['id'] as num?)?.toInt() ?? 0,
        companyId: (map['company_id'] as num?)?.toInt() ?? 0,
        userId: (map['user_id'] as num?)?.toInt() ?? 0,
        rating: (map['rating'] as num?)?.toInt() ?? 0,
        title: map['title'] as String? ?? '',
        text: map['text'] as String? ?? '',
        aspects: map['aspects'] as String? ?? '',
        sentimentScore: (map['sentiment_score'] as num?)?.toDouble() ?? 0.0,
        createdAt: (map['created_at'] as num?)?.toInt() ?? 0,
        updatedAt: (map['updated_at'] as num?)?.toInt() ?? 0,
        helpfulCount: (map['helpful_count'] as num?)?.toInt() ?? 0,
        isSynthetic: ((map['is_synthetic'] as num?)?.toInt() ?? 0) == 1,
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'company_id': companyId,
        'user_id': userId,
        'rating': rating,
        'title': title,
        'text': text,
        'aspects': aspects,
        'sentiment_score': sentimentScore,
        'created_at': createdAt,
        'updated_at': updatedAt,
        'helpful_count': helpfulCount,
        'is_synthetic': isSynthetic ? 1 : 0,
      };
}

/// SQLite-backed idea evaluation row.
///
/// v3 columns carry the Monte Carlo interval, stability rating, sensitivity
/// table and k-means pain themes computed by the v2 analytics engine.
class EvaluationEntity {
  final int id;
  final int userId;
  final String ideaName;
  final String category;
  final String problemStatement;
  final String targetAudience;
  final String revenueModel;
  final double budget;
  final int teamSize;
  final String selectedCity;
  final double marketDemand;
  final double painPointGap;
  final double competitionSaturation;
  final double feasibility;
  final double areaFit;
  final double founderReadiness;
  final double viabilityScore;
  final String verdict;
  final String recommendations;
  final String competitors;
  final String painPoints;
  final int createdAt;
  final double confidenceLow;
  final double confidenceHigh;
  final String stability;
  final String sensitivity;
  final String themes;
  final String? cloudId;
  final int categoryReviewCount;
  final int negativeReviewCount;
  final String factorReasons;
  final String confidenceLevel;
  final String bestFitCities;
  final String validationData;

  const EvaluationEntity({
    this.id = 0,
    required this.userId,
    required this.ideaName,
    required this.category,
    required this.problemStatement,
    required this.targetAudience,
    required this.revenueModel,
    required this.budget,
    required this.teamSize,
    this.selectedCity = '',
    required this.marketDemand,
    required this.painPointGap,
    required this.competitionSaturation,
    required this.feasibility,
    this.areaFit = 0,
    this.founderReadiness = 0,
    required this.viabilityScore,
    required this.verdict,
    required this.recommendations,
    required this.competitors,
    required this.painPoints,
    required this.createdAt,
    this.confidenceLow = 0,
    this.confidenceHigh = 100,
    this.stability = 'Medium',
    this.sensitivity = '',
    this.themes = '',
    this.cloudId,
    this.categoryReviewCount = 0,
    this.negativeReviewCount = 0,
    this.factorReasons = '',
    this.confidenceLevel = 'Low',
    this.bestFitCities = '',
    this.validationData = '{}',
  });

  EvaluationEntity copyWith({
    int? id,
    int? userId,
    String? ideaName,
    String? category,
    String? problemStatement,
    String? targetAudience,
    String? revenueModel,
    double? budget,
    int? teamSize,
    String? selectedCity,
    double? marketDemand,
    double? painPointGap,
    double? competitionSaturation,
    double? feasibility,
    double? areaFit,
    double? founderReadiness,
    double? viabilityScore,
    String? verdict,
    String? recommendations,
    String? competitors,
    String? painPoints,
    int? createdAt,
    double? confidenceLow,
    double? confidenceHigh,
    String? stability,
    String? sensitivity,
    String? themes,
    String? cloudId,
    int? categoryReviewCount,
    int? negativeReviewCount,
    String? factorReasons,
    String? confidenceLevel,
    String? bestFitCities,
    String? validationData,
  }) =>
      EvaluationEntity(
        id: id ?? this.id,
        userId: userId ?? this.userId,
        ideaName: ideaName ?? this.ideaName,
        category: category ?? this.category,
        problemStatement: problemStatement ?? this.problemStatement,
        targetAudience: targetAudience ?? this.targetAudience,
        revenueModel: revenueModel ?? this.revenueModel,
        budget: budget ?? this.budget,
        teamSize: teamSize ?? this.teamSize,
        selectedCity: selectedCity ?? this.selectedCity,
        marketDemand: marketDemand ?? this.marketDemand,
        painPointGap: painPointGap ?? this.painPointGap,
        competitionSaturation:
            competitionSaturation ?? this.competitionSaturation,
        feasibility: feasibility ?? this.feasibility,
        areaFit: areaFit ?? this.areaFit,
        founderReadiness: founderReadiness ?? this.founderReadiness,
        viabilityScore: viabilityScore ?? this.viabilityScore,
        verdict: verdict ?? this.verdict,
        recommendations: recommendations ?? this.recommendations,
        competitors: competitors ?? this.competitors,
        painPoints: painPoints ?? this.painPoints,
        createdAt: createdAt ?? this.createdAt,
        confidenceLow: confidenceLow ?? this.confidenceLow,
        confidenceHigh: confidenceHigh ?? this.confidenceHigh,
        stability: stability ?? this.stability,
        sensitivity: sensitivity ?? this.sensitivity,
        themes: themes ?? this.themes,
        cloudId: cloudId ?? this.cloudId,
        categoryReviewCount: categoryReviewCount ?? this.categoryReviewCount,
        negativeReviewCount: negativeReviewCount ?? this.negativeReviewCount,
        factorReasons: factorReasons ?? this.factorReasons,
        confidenceLevel: confidenceLevel ?? this.confidenceLevel,
        bestFitCities: bestFitCities ?? this.bestFitCities,
        validationData: validationData ?? this.validationData,
      );

  factory EvaluationEntity.fromMap(Map<String, Object?> map) =>
      EvaluationEntity(
        id: (map['id'] as num?)?.toInt() ?? 0,
        userId: (map['user_id'] as num?)?.toInt() ?? 0,
        ideaName: map['idea_name'] as String? ?? '',
        category: map['category'] as String? ?? '',
        problemStatement: map['problem_statement'] as String? ?? '',
        targetAudience: map['target_audience'] as String? ?? '',
        revenueModel: map['revenue_model'] as String? ?? '',
        budget: (map['budget'] as num?)?.toDouble() ?? 0.0,
        teamSize: (map['team_size'] as num?)?.toInt() ?? 0,
        selectedCity: map['selected_city'] as String? ?? '',
        marketDemand: (map['market_demand'] as num?)?.toDouble() ?? 0.0,
        painPointGap: (map['pain_point_gap'] as num?)?.toDouble() ?? 0.0,
        competitionSaturation:
            (map['competition_saturation'] as num?)?.toDouble() ?? 0.0,
        feasibility: (map['feasibility'] as num?)?.toDouble() ?? 0.0,
        areaFit: (map['area_fit'] as num?)?.toDouble() ?? 0.0,
        founderReadiness: (map['founder_readiness'] as num?)?.toDouble() ?? 0.0,
        viabilityScore: (map['viability_score'] as num?)?.toDouble() ?? 0.0,
        verdict: map['verdict'] as String? ?? '',
        recommendations: map['recommendations'] as String? ?? '',
        competitors: map['competitors'] as String? ?? '',
        painPoints: map['painPoints'] as String? ?? '',
        createdAt: (map['created_at'] as num?)?.toInt() ?? 0,
        confidenceLow: (map['confidence_low'] as num?)?.toDouble() ?? 0,
        confidenceHigh: (map['confidence_high'] as num?)?.toDouble() ?? 100,
        stability: map['stability'] as String? ?? 'Medium',
        sensitivity: map['sensitivity'] as String? ?? '',
        themes: map['themes'] as String? ?? '',
        cloudId: map['cloud_id'] as String?,
        categoryReviewCount:
            (map['category_review_count'] as num?)?.toInt() ?? -1,
        negativeReviewCount:
            (map['negative_review_count'] as num?)?.toInt() ?? -1,
        factorReasons: map['factor_reasons'] as String? ?? '',
        confidenceLevel: map['confidence_level'] as String? ?? 'Low',
        bestFitCities: map['best_fit_cities'] as String? ?? '',
        validationData: map['validation_data'] as String? ?? '{}',
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'user_id': userId,
        'idea_name': ideaName,
        'category': category,
        'problem_statement': problemStatement,
        'target_audience': targetAudience,
        'revenue_model': revenueModel,
        'budget': budget,
        'team_size': teamSize,
        'selected_city': selectedCity,
        'market_demand': marketDemand,
        'pain_point_gap': painPointGap,
        'competition_saturation': competitionSaturation,
        'feasibility': feasibility,
        'area_fit': areaFit,
        'founder_readiness': founderReadiness,
        'viability_score': viabilityScore,
        'verdict': verdict,
        'recommendations': recommendations,
        'competitors': competitors,
        'painPoints': painPoints,
        'created_at': createdAt,
        'confidence_low': confidenceLow,
        'confidence_high': confidenceHigh,
        'stability': stability,
        'sensitivity': sensitivity,
        'themes': themes,
        'cloud_id': cloudId,
        'category_review_count': categoryReviewCount,
        'negative_review_count': negativeReviewCount,
        'factor_reasons': factorReasons,
        'confidence_level': confidenceLevel,
        'best_fit_cities': bestFitCities,
        'validation_data': validationData,
      };
}

/// Aggregated company view shown in the directory.
class CompanySummary {
  final CompanyEntity company;
  final double averageRating;
  final int reviewCount;
  final double sentiment;
  final List<String> positiveAspects;
  final List<String> negativeAspects;

  const CompanySummary({
    required this.company,
    this.averageRating = 0,
    this.reviewCount = 0,
    this.sentiment = 0,
    this.positiveAspects = const [],
    this.negativeAspects = const [],
  });
}

/// Dashboard chart row.
class CategoryTrend {
  final String category;
  final double averageSentiment;
  final int reviewCount;

  const CategoryTrend({
    required this.category,
    required this.averageSentiment,
    required this.reviewCount,
  });
}

/// All dashboard aggregates in one immutable snapshot.
class DashboardData {
  final List<CategoryTrend> trends;
  final List<ReviewEntity> recentReviews;
  final int totalCompanies;
  final int totalReviews;
  final int evaluationCount;
  final double averageViability;
  final List<MonthlySentiment> monthlySentiment;
  final double sentimentMomentum;

  const DashboardData({
    this.trends = const [],
    this.recentReviews = const [],
    this.totalCompanies = 0,
    this.totalReviews = 0,
    this.evaluationCount = 0,
    this.averageViability = 0,
    this.monthlySentiment = const [],
    this.sentimentMomentum = 0,
  });
}

/// Idea evaluator form state.
class IdeaFormState {
  final String ideaName;
  final String category;
  final String problemStatement;
  final String targetAudience;
  final String revenueModel;
  final String budget;
  final String teamSize;
  final String selectedCity;

  const IdeaFormState({
    this.ideaName = '',
    this.category = '',
    this.problemStatement = '',
    this.targetAudience = '',
    this.revenueModel = '',
    this.budget = '',
    this.teamSize = '',
    this.selectedCity = '',
  });

  IdeaFormState copyWith({
    String? ideaName,
    String? category,
    String? problemStatement,
    String? targetAudience,
    String? revenueModel,
    String? budget,
    String? teamSize,
    String? selectedCity,
  }) =>
      IdeaFormState(
        ideaName: ideaName ?? this.ideaName,
        category: category ?? this.category,
        problemStatement: problemStatement ?? this.problemStatement,
        targetAudience: targetAudience ?? this.targetAudience,
        revenueModel: revenueModel ?? this.revenueModel,
        budget: budget ?? this.budget,
        teamSize: teamSize ?? this.teamSize,
        selectedCity: selectedCity ?? this.selectedCity,
      );

  static const demo = IdeaFormState(
    ideaName: 'StudyLoop',
    category: 'EdTech',
    problemStatement:
        'Students struggle with expensive courses and confusing interfaces when they need affordable, reliable exam preparation that fits a busy schedule.',
    targetAudience: 'College students preparing for competitive exams',
    revenueModel: 'Freemium subscription with a low-cost student tier',
    budget: '85000',
    teamSize: '3',
  );
}

enum CompanySort { rating, sentiment, reviews, name }
