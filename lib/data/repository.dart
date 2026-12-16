import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:venturex/core/hash.dart';
import 'package:venturex/core/secure_session.dart';
import 'package:venturex/core/validator.dart';
import 'package:venturex/data/database.dart';
import 'package:venturex/data/market_data.dart';
import 'package:venturex/data/city_market_data.dart';
import 'package:venturex/data/models.dart';
import 'package:venturex/data/seed.dart';
import 'package:venturex/logic/sentiment.dart';
import 'package:venturex/logic/types.dart';

/// Small Result type matching Kotlin's `Result<T>` without extra dependencies.
class RepoResult<T> {
  final T? value;
  final String? error;

  const RepoResult._({this.value, this.error});

  factory RepoResult.ok(T value) => RepoResult._(value: value);
  factory RepoResult.fail(String error) => RepoResult._(error: error);

  bool get isOk => error == null;
}

/// Single gateway for all reads and writes, with repository-level re-validation.
class AppRepository {
  AppRepository(this._db, {SecureSession? session})
      : _session = session ?? SecureSession();

  final AppDatabase _db;
  final SecureSession _session;

  AppDatabase get database => _db;

  final ValueNotifier<List<CompanyEntity>> companies = ValueNotifier([]);
  final ValueNotifier<List<ReviewEntity>> reviews = ValueNotifier([]);
  final ValueNotifier<int?> currentUserId = ValueNotifier(null);
  final ValueNotifier<List<EvaluationEntity>> _evaluations = ValueNotifier([]);

  ValueListenable<List<CompanyEntity>> get companiesListenable => companies;
  ValueListenable<List<ReviewEntity>> get reviewsListenable => reviews;
  ValueListenable<List<EvaluationEntity>> get evaluationsListenable =>
      _evaluations;
  ValueListenable<int?> get sessionListenable => currentUserId;

  Future<void> initialize() async {
    await _db.open();
    await SeedData.seed(_db);
    await _db.setMetadata('market_data_version', MarketData.version);
    await _db.setMetadata(
        'city_market_data_version', CityMarketDataSet.version);
    // Keystore reads can block on a locked device; never let a background
    // security handshake keep the branded splash on screen indefinitely.
    currentUserId.value = await _session.readUserId().timeout(
          const Duration(seconds: 5),
          onTimeout: () => null,
        );
    await refresh();
  }

  Future<void> refresh() async {
    companies.value = await _db.allCompanies();
    reviews.value = await _db.allReviews();
    final owner = currentUserId.value;
    if (owner == null) {
      _evaluations.value = [];
      return;
    }
    _evaluations.value = await _db.evaluationsForUser(owner);
  }

  Future<UserEntity?> get currentUser async {
    final id = currentUserId.value;
    return id == null ? null : _db.findUserById(id);
  }

  Future<void> _signIn(int userId) async {
    currentUserId.value = userId;
    await _session.saveUserId(userId);
    await refresh();
  }

  Future<void> cacheCloudUser(UserEntity user) async {
    await _db.cacheAuthUser(user);
    currentUserId.value = user.id;
    await refresh();
  }

  Future<void> logout() async {
    currentUserId.value = null;
    await _session.clear();
    _evaluations.value = [];
  }

  // ---------- auth ----------

  Future<RepoResult<UserEntity>> register(
    String name,
    String email,
    String password,
  ) async {
    final cleanName = Validator.sanitize(name);
    final cleanEmail = Validator.sanitize(email).toLowerCase();
    final nameError = Validator.displayName(cleanName);
    if (nameError != null) return RepoResult.fail(nameError);
    final emailError = Validator.email(cleanEmail);
    if (emailError != null) return RepoResult.fail(emailError);
    final passwordError = Validator.password(password);
    if (passwordError != null) return RepoResult.fail(passwordError);
    if (await _db.countUsersByEmail(cleanEmail) > 0) {
      return RepoResult.fail('Email already registered');
    }
    try {
      final salt = Hash.salt();
      final id = await _db.insertUser(UserEntity(
        email: cleanEmail,
        displayName: cleanName,
        salt: salt,
        passwordHash: Hash.hashPassword(password, salt),
        createdAt: DateTime.now().millisecondsSinceEpoch,
      ));
      final user = await _db.findUserById(id);
      if (user == null) return RepoResult.fail('Could not create account');
      await _signIn(id);
      return RepoResult.ok(user);
    } catch (_) {
      return RepoResult.fail('Could not create account');
    }
  }

  Future<RepoResult<UserEntity>> login(String email, String password) async {
    final cleanEmail = Validator.sanitize(email).toLowerCase();
    final emailError = Validator.email(cleanEmail);
    if (emailError != null) return RepoResult.fail(emailError);
    final user = await _db.findUserByEmail(cleanEmail);
    if (user == null) return RepoResult.fail('No account for this email');
    if (!Hash.verify(password, user.salt, user.passwordHash)) {
      return RepoResult.fail('Incorrect password');
    }
    if (Hash.isLegacy(user.passwordHash)) {
      await _db.upgradeUserHash(
        user.id,
        user.salt,
        Hash.hashPassword(password, user.salt),
      );
    }
    await _signIn(user.id);
    return RepoResult.ok(user);
  }

  /// Local-only profile rename. Cloud profiles are updated through Supabase so
  /// the community row and auth metadata stay in sync.
  Future<RepoResult<UserEntity>> updateDisplayName(
      int userId, String name) async {
    final clean = Validator.sanitize(name);
    final error = Validator.displayName(clean);
    if (error != null) return RepoResult.fail(error);
    try {
      await _db.updateUserName(userId, clean);
      final user = await _db.findUserById(userId);
      if (user == null) return RepoResult.fail('Account not found');
      return RepoResult.ok(user);
    } catch (_) {
      return RepoResult.fail('Could not update your profile');
    }
  }

  // ---------- companies ----------

  Future<RepoResult<CompanyEntity>> addCompany(
    UserEntity user,
    String name,
    String category,
    String description,
    String website,
  ) async {
    final cleanName = Validator.sanitize(name);
    final cleanDescription = Validator.sanitize(description);
    final cleanWebsite = Validator.sanitize(website);
    final nameError = Validator.companyName(cleanName);
    if (nameError != null) return RepoResult.fail(nameError);
    final descriptionError = Validator.description(cleanDescription);
    if (descriptionError != null) return RepoResult.fail(descriptionError);
    final websiteError = Validator.website(cleanWebsite);
    if (websiteError != null) return RepoResult.fail(websiteError);
    if (await _db.companyByNormalizedName(cleanName.toLowerCase()) != null) {
      return RepoResult.fail('A company with this name already exists');
    }
    final normalizedWebsite = cleanWebsite.isEmpty
        ? ''
        : cleanWebsite.startsWith('http')
            ? cleanWebsite
            : 'https://$cleanWebsite';
    try {
      final id = await _db.insertCompany(CompanyEntity(
        name: cleanName,
        normalizedName: cleanName.toLowerCase(),
        category: category,
        description: cleanDescription,
        website: normalizedWebsite,
        createdBy: user.id,
        createdAt: DateTime.now().millisecondsSinceEpoch,
      ));
      await refresh();
      final created = await _db.companyById(id);
      if (created == null) return RepoResult.fail('Could not add company');
      return RepoResult.ok(created);
    } catch (_) {
      return RepoResult.fail('Could not add company');
    }
  }

  Future<CompanyEntity?> company(int id) => _db.companyById(id);

  Future<List<CompanyEntity>> pagedCompanies({
    required int limit,
    required int offset,
    String category = 'All',
    String query = '',
  }) =>
      _db.pagedCompanies(
          limit: limit, offset: offset, category: category, query: query);

  Future<List<CompanyEntity>> searchCompanies(String query) =>
      _db.searchCompanies(query);

  // ---------- reviews ----------

  Future<RepoResult<ReviewEntity>> saveReview(
    UserEntity user,
    int reviewId,
    int companyId,
    int rating,
    String title,
    String text,
    List<String> aspects,
  ) async {
    final ratingError = Validator.rating(rating);
    if (ratingError != null) return RepoResult.fail(ratingError);
    final cleanTitle = Validator.sanitize(title);
    final cleanText = Validator.sanitize(text);
    final titleError = Validator.reviewTitle(cleanTitle);
    if (titleError != null) return RepoResult.fail(titleError);
    final textError = Validator.reviewText(cleanText);
    if (textError != null) return RepoResult.fail(textError);
    if (await _db.companyById(companyId) == null) {
      return RepoResult.fail('Company no longer exists');
    }
    if (await _db.countForUserAtCompany(companyId, user.id,
            exceptId: reviewId) >
        0) {
      return RepoResult.fail('You already reviewed this company');
    }
    final existing = reviewId != 0 ? await _db.reviewById(reviewId) : null;
    if (existing != null && existing.userId != user.id) {
      return RepoResult.fail('You can only edit your own reviews');
    }
    try {
      final now = DateTime.now().millisecondsSinceEpoch;
      final entity = ReviewEntity(
        id: reviewId,
        companyId: companyId,
        userId: user.id,
        rating: rating,
        title: cleanTitle,
        text: cleanText,
        aspects: aspects.toSet().join(','),
        sentimentScore: SentimentScorer.score(cleanText),
        createdAt: existing?.createdAt ?? now,
        updatedAt: now,
        helpfulCount: existing?.helpfulCount ?? 0,
      );
      if (existing != null) {
        await _db.updateReview(entity);
      } else {
        final id = await _db.insertReview(entity);
        await refresh();
        final saved = await _db.reviewById(id);
        if (saved == null) return RepoResult.fail('Could not save review');
        return RepoResult.ok(saved);
      }
      await refresh();
      return RepoResult.ok(entity);
    } catch (_) {
      return RepoResult.fail('Could not save review');
    }
  }

  Future<void> deleteReview(UserEntity user, int reviewId) async {
    await _db.deleteReview(reviewId, user.id);
    await refresh();
  }

  Future<ReviewEntity?> review(int reviewId) => _db.reviewById(reviewId);

  Future<List<ReviewEntity>> pagedReviews({
    required int limit,
    required int offset,
    int? companyId,
    String query = '',
  }) =>
      _db.pagedReviews(
          limit: limit, offset: offset, companyId: companyId, query: query);

  Future<List<ReviewEntity>> searchReviews(String query) =>
      _db.searchReviews(query);

  Future<bool> toggleHelpfulVote(int reviewId) async {
    final user = await currentUser;
    if (user == null) return false;
    final voted = await _db.toggleHelpfulVote(reviewId, user.id);
    await refresh();
    return voted;
  }

  Future<bool> hasHelpfulVote(int reviewId) async {
    final user = await currentUser;
    if (user == null) return false;
    return _db.hasHelpfulVote(reviewId, user.id);
  }

  // ---------- evaluations ----------

  Future<int> saveEvaluation(
    UserEntity user,
    EvaluationInput input,
    EvaluationResult result,
  ) async {
    final entity = EvaluationEntity(
      userId: user.id,
      ideaName: Validator.sanitize(input.ideaName),
      category: input.category,
      problemStatement: Validator.sanitize(input.problemStatement),
      targetAudience: Validator.sanitize(input.targetAudience),
      revenueModel: Validator.sanitize(input.revenueModel),
      budget: input.budget,
      teamSize: input.teamSize,
      selectedCity: input.selectedCity,
      marketDemand: result.breakdown.marketDemand,
      painPointGap: result.breakdown.painPointGap,
      competitionSaturation: result.breakdown.competitionSaturation,
      feasibility: result.breakdown.feasibility,
      areaFit: result.breakdown.areaFit,
      founderReadiness: result.breakdown.founderReadiness,
      viabilityScore: result.breakdown.viability,
      verdict: result.verdict,
      recommendations: result.recommendations.join('\n'),
      competitors: result.competitors
          .map((c) =>
              '${c.name}|${c.similarity}|${c.rating}|${c.category}|${c.bm25}|${c.whyTerms.join(',')}|${c.stage}|${c.city}|${c.foundedYear ?? ''}|${c.description}|${c.localReviewCount}|${c.localReviewSentiment}')
          .join('\n'),
      painPoints: result.painPoints
          .map((p) => '${p.aspect}|${p.mentions}|${p.share}')
          .join('\n'),
      createdAt: DateTime.now().millisecondsSinceEpoch,
      confidenceLow: result.confidenceLow,
      confidenceHigh: result.confidenceHigh,
      stability: result.stability,
      sensitivity: jsonEncode(result.sensitivity
          .map((f) => {
                'name': f.name,
                'low': f.low,
                'high': f.high,
                'delta': f.delta,
                'detail': f.detail,
              })
          .toList()),
      themes: jsonEncode(result.themes
          .map((t) => {
                'label': t.label,
                'mentions': t.mentions,
                'share': t.share,
                'representative': t.representative,
                'keywords': t.keywords,
              })
          .toList()),
      categoryReviewCount: result.categoryReviewCount,
      negativeReviewCount: result.negativeReviewCount,
      factorReasons: jsonEncode(result.factors
          .map((factor) => {
                'name': factor.name,
                'score': factor.score,
                'weight': factor.weight,
                'reason': factor.reason,
                'evidence': factor.evidence,
              })
          .toList()),
      confidenceLevel: result.confidenceLevel,
      bestFitCities: jsonEncode(result.bestFitCities
          .map((city) => {
                'city': city.city,
                'state': city.state,
                'score': city.score,
                'demand': city.demand,
                'competitor_count': city.competitorCount,
                'ecosystem': city.ecosystem,
                'audience_fit': city.audienceFit,
                'talent': city.talent,
                'reason': city.reason,
              })
          .toList()),
    );
    final id = await _db.transaction((tx) => tx.insert(
          'idea_evaluations',
          entity.toMap()..remove('id'),
        ));
    await refresh();
    return id;
  }

  Future<EvaluationEntity> cacheCloudEvaluation(
    UserEntity user,
    EvaluationEntity evaluation,
  ) async {
    final cloudId = evaluation.cloudId;
    if (cloudId == null || cloudId.isEmpty) {
      throw ArgumentError.value(cloudId, 'evaluation.cloudId');
    }
    await _db.cacheCloudEvaluation(evaluation.copyWith(userId: user.id));
    final cached = await _db.evaluationByCloudId(cloudId);
    if (cached == null) {
      throw StateError('Cloud evaluation cache write did not persist.');
    }
    return cached;
  }

  Future<void> attachCloudEvaluationId(
    UserEntity user,
    int evaluationId,
    String cloudId,
  ) async {
    await _db.attachCloudId(evaluationId, user.id, cloudId);
    await refresh();
  }

  Future<EvaluationEntity?> evaluation(int id) => _db.evaluationById(id);

  Future<void> updateEvaluation(
    UserEntity user,
    EvaluationEntity evaluation,
  ) async {
    if (evaluation.userId != user.id) {
      throw StateError('Evaluation does not belong to the current user.');
    }
    await _db.updateEvaluation(evaluation, user.id);
    await refresh();
  }

  /// Restores a deleted evaluation for its owner. Used by swipe-to-delete undo
  /// so the write goes through the repository instead of touching the database
  /// directly from the UI.
  Future<void> restoreEvaluation(UserEntity user, EvaluationEntity item) async {
    if (item.userId != user.id) return;
    await _db.restoreEvaluation(item);
    await refresh();
  }

  Future<void> deleteEvaluation(UserEntity user, int id) async {
    await _db.deleteEvaluation(id, user.id);
    await refresh();
  }

  // ---------- cache ----------

  Future<Map<String, Object?>?> cachedAnalytics(String key) =>
      _db.readCache(key);
}
