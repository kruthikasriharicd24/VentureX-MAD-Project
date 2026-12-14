import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:venturex/core/settings_store.dart';
import 'package:venturex/core/supabase_service.dart';
import 'package:venturex/data/models.dart';
import 'package:venturex/data/repository.dart';
import 'package:venturex/data/seed.dart';
import 'package:venturex/logic/aspects.dart';
import 'package:venturex/logic/sentiment.dart';
import 'package:venturex/logic/trends.dart';
import 'package:venturex/logic/types.dart';
import 'package:venturex/logic/viability_v2.dart';

/// Application-wide controller. Owns the repository, session and all derived
/// read models used by the screens.
class AppState extends ChangeNotifier {
  AppState(
    this.repository, {
    SettingsStore? settings,
    SupabaseService? supabase,
  })  : _settings = settings,
        _supabase = supabase;

  final AppRepository repository;
  final SettingsStore? _settings;
  final SupabaseService? _supabase;

  bool initialized = false;
  String? initializationError;
  UserEntity? user;
  bool demoMode = false;

  DashboardData? _dashboardCache;
  List<CompanyEntity>? _cachedCompanies;
  List<ReviewEntity>? _cachedReviews;
  List<EvaluationEntity>? _cachedEvaluations;

  Future<void>? _initializing;

  /// Safe to call more than once: concurrent retries share the same future so
  /// the splash screen can never open the local database twice.
  Future<void> initialize() {
    final pending = _initializing;
    if (pending != null) return pending;
    final future = _initialize();
    _initializing = future;
    return future.whenComplete(() {
      _initializing = null;
      notifyListeners();
    });
  }

  Future<void> _initialize() async {
    initializationError = null;
    try {
      await repository.initialize();
      final cloud = _supabase;
      if (cloud != null && cloud.isReady) {
        // Local SQLite stays available as a cache, but the signed-in identity
        // comes from Supabase Auth whenever the cloud workspace is configured.
        final authUser = cloud.client?.auth.currentUser;
        user = authUser == null ? null : _fromAuthUser(authUser);
      } else {
        user = await repository.currentUser;
      }
      demoMode = _settings?.demoMode.value ?? false;
      initialized = true;
    } catch (_) {
      initialized = false;
      initializationError =
          'Could not open your workspace. Check your connection and try again.';
    }
  }

  bool get isSignedIn => user != null;

  bool get isCloudSignedIn => _supabase?.isReady ?? false;

  UserEntity _fromAuthUser(User authUser) {
    final email = authUser.email ?? '';
    final displayName = authUser.userMetadata?['display_name'] as String?;
    return UserEntity(
      id: authUser.id.hashCode,
      email: email,
      passwordHash: 'supabase-auth',
      salt: '',
      displayName: (displayName ?? email.split('@').first).trim().isEmpty
          ? 'Founder'
          : (displayName ?? email.split('@').first).trim(),
      createdAt: DateTime.tryParse(authUser.createdAt)?.millisecondsSinceEpoch ??
          DateTime.now().millisecondsSinceEpoch,
    );
  }

  Future<void> setDemoMode(bool value) async {
    demoMode = value;
    await _settings?.setDemoMode(value);
    notifyListeners();
  }

  // ---------- reads ----------

  List<CompanyEntity> get companies => repository.companies.value;

  List<ReviewEntity> get reviews => repository.reviews.value;

  List<EvaluationEntity> get evaluations => repository.evaluationsListenable.value;

  EvaluationEntity? evaluation(int id) {
    for (final item in evaluations) {
      if (item.id == id) return item;
    }
    return null;
  }

  List<ReviewEntity> reviewsFor(int companyId) =>
      reviews.where((r) => r.companyId == companyId).toList();

  CompanySummary? summaryFor(int companyId) {
    final company = companies.where((c) => c.id == companyId).toList();
    if (company.isEmpty) return null;
    return _summarize(company.first, reviewsFor(companyId));
  }

  List<CompanySummary> directory({
    String query = '',
    String category = 'All',
    CompanySort sort = CompanySort.rating,
  }) {
    final needle = query.trim().toLowerCase();
    final items = companies.where((company) {
      final matchesCategory =
          category == 'All' || company.category.toLowerCase() == category.toLowerCase();
      final matchesQuery = needle.isEmpty ||
          company.name.toLowerCase().contains(needle) ||
          company.description.toLowerCase().contains(needle) ||
          company.category.toLowerCase().contains(needle);
      return matchesCategory && matchesQuery;
    }).map((company) => _summarize(company, reviewsFor(company.id))).toList();

    switch (sort) {
      case CompanySort.rating:
        items.sort((a, b) => b.averageRating.compareTo(a.averageRating));
        break;
      case CompanySort.sentiment:
        items.sort((a, b) => b.sentiment.compareTo(a.sentiment));
        break;
      case CompanySort.reviews:
        items.sort((a, b) => b.reviewCount.compareTo(a.reviewCount));
        break;
      case CompanySort.name:
        items.sort((a, b) => a.company.name.toLowerCase().compareTo(b.company.name.toLowerCase()));
        break;
    }
    return items;
  }

  /// Cached derived read model. The repository swaps list instances whenever
  /// data changes, so identity checks are enough to invalidate the cache and
  /// selectors can skip rebuilds for unrelated notifications (demo mode, user,
  /// form state).
  DashboardData dashboard() {
    final currentCompanies = companies;
    final currentReviews = reviews;
    final currentEvaluations = evaluations;
    final cache = _dashboardCache;
    if (cache != null &&
        identical(currentCompanies, _cachedCompanies) &&
        identical(currentReviews, _cachedReviews) &&
        identical(currentEvaluations, _cachedEvaluations)) {
      return cache;
    }
    final data = _buildDashboard(
      currentCompanies,
      currentReviews,
      currentEvaluations,
    );
    _dashboardCache = data;
    _cachedCompanies = currentCompanies;
    _cachedReviews = currentReviews;
    _cachedEvaluations = currentEvaluations;
    return data;
  }

  DashboardData _buildDashboard(
    List<CompanyEntity> companies,
    List<ReviewEntity> reviews,
    List<EvaluationEntity> evaluations,
  ) {
    final trends = <CategoryTrend>[];
    for (final category in SeedData.categories) {
      final ids = companies
          .where((c) => c.category.toLowerCase() == category.toLowerCase())
          .map((c) => c.id)
          .toSet();
      final categoryReviews = reviews.where((r) => ids.contains(r.companyId)).toList();
      if (categoryReviews.isEmpty) continue;
      final average = categoryReviews.fold<double>(
          0, (sum, review) => sum + review.sentimentScore) /
          categoryReviews.length;
      trends.add(CategoryTrend(
        category: category,
        averageSentiment: average,
        reviewCount: categoryReviews.length,
      ));
    }
    final recent = reviews.isEmpty
        ? const <ReviewEntity>[]
        : reviews.take(5).toList();
    final viability = evaluations.isEmpty
        ? 0.0
        : evaluations.fold<double>(0, (sum, e) => sum + e.viabilityScore) /
            evaluations.length;
    final monthly = MonthlyTrendAnalyzer.analyze(reviews);
    return DashboardData(
      trends: trends,
      recentReviews: recent,
      totalCompanies: companies.length,
      totalReviews: reviews.length,
      evaluationCount: evaluations.length,
      averageViability: viability,
      monthlySentiment: monthly,
      sentimentMomentum: MonthlyTrendAnalyzer.momentum(monthly),
    );
  }

  CompanySummary _summarize(CompanyEntity company, List<ReviewEntity> companyReviews) {
    if (companyReviews.isEmpty) {
      return CompanySummary(company: company);
    }
    final rating = companyReviews.fold<double>(
        0, (sum, review) => sum + review.rating) /
        companyReviews.length;
    final sentiment = companyReviews.fold<double>(
        0, (sum, review) => sum + review.sentimentScore) /
        companyReviews.length;
    final positive = <String>{};
    final negative = <String>{};
    for (final review in companyReviews) {
      final mentioned = review.aspectList.isEmpty
          ? AspectExtractor.extract(review.text)
          : review.aspectList;
      for (final aspect in mentioned) {
        final localSentiment = SentimentScorer.aspectSentiment(review.text, aspect);
        if (localSentiment > 0.12) {
          positive.add(aspect);
        } else if (localSentiment < -0.12) {
          negative.add(aspect);
        }
      }
    }
    return CompanySummary(
      company: company,
      averageRating: rating,
      reviewCount: companyReviews.length,
      sentiment: sentiment,
      positiveAspects: positive.toList()..sort(),
      negativeAspects: negative.toList()..sort(),
    );
  }

  // ---------- writes ----------

  /// Returns null on success, otherwise the inline error to show the user.
  Future<String?> login(String email, String password) async {
    final cloud = _supabase;
    if (cloud != null && cloud.isReady) {
      try {
        final response = await cloud.client!.auth.signInWithPassword(
          email: email.trim(),
          password: password,
        );
        final authUser = response.user;
        if (authUser == null) return 'Sign in failed. Check your details.';
        user = _fromAuthUser(authUser);
        notifyListeners();
        return null;
      } on AuthException catch (e) {
        return e.message.isEmpty ? 'Could not sign in right now.' : e.message;
      } catch (_) {
        return 'Could not reach the cloud workspace. Check your connection.';
      }
    }
    final result = await repository.login(email, password);
    if (result.isOk) {
      user = result.value;
      notifyListeners();
      return null;
    }
    return result.error;
  }

  Future<String?> register(String name, String email, String password) async {
    final cloud = _supabase;
    if (cloud != null && cloud.isReady) {
      try {
        final response = await cloud.client!.auth.signUp(
          email: email.trim(),
          password: password,
          data: {'display_name': name.trim()},
        );
        if (response.session == null) {
          return 'Account created. Check your email to confirm, then sign in.';
        }
        final authUser = response.user;
        if (authUser == null) return 'Could not create your account.';
        user = _fromAuthUser(authUser);
        notifyListeners();
        return null;
      } on AuthException catch (e) {
        return e.message.isEmpty ? 'Could not create your account.' : e.message;
      } catch (_) {
        return 'Could not reach the cloud workspace. Check your connection.';
      }
    }
    final result = await repository.register(name, email, password);
    if (result.isOk) {
      user = result.value;
      notifyListeners();
      return null;
    }
    return result.error;
  }

  Future<void> logout() async {
    final cloud = _supabase;
    if (cloud != null && cloud.isReady) await cloud.signOut();
    await repository.logout();
    user = null;
    notifyListeners();
  }

  Future<String?> addCompany({
    required String name,
    required String category,
    required String description,
    required String website,
  }) async {
    final current = user;
    if (current == null) return 'Please sign in again';
    final result = await repository.addCompany(
        current, name, category, description, website);
    if (result.isOk) {
      notifyListeners();
      return null;
    }
    return result.error;
  }

  Future<String?> saveReview({
    required int reviewId,
    required int companyId,
    required int rating,
    required String title,
    required String text,
    required List<String> aspects,
  }) async {
    final current = user;
    if (current == null) return 'Please sign in again';
    final result = await repository.saveReview(
      current,
      reviewId,
      companyId,
      rating,
      title,
      text,
      aspects,
    );
    if (result.isOk) {
      notifyListeners();
      return null;
    }
    return result.error;
  }

  Future<void> deleteReview(int reviewId) async {
    final current = user;
    if (current == null) return;
    await repository.deleteReview(current, reviewId);
    notifyListeners();
  }

  Future<int?> evaluate({
    required String ideaName,
    required String category,
    required String problemStatement,
    required String targetAudience,
    required String revenueModel,
    required double budget,
    required int teamSize,
  }) async {
    final current = user;
    if (current == null) return null;
    final input = EvaluationInput(
      ideaName: ideaName,
      category: category,
      problemStatement: problemStatement,
      targetAudience: targetAudience,
      revenueModel: revenueModel,
      budget: budget,
      teamSize: teamSize,
    );
    final result = ViabilityV2.evaluate(input, companies, reviews);
    return repository.saveEvaluation(current, input, result);
  }

  Future<void> deleteEvaluation(int id) async {
    final current = user;
    if (current == null) return;
    await repository.deleteEvaluation(current, id);
    notifyListeners();
  }

  Future<void> restoreEvaluation(EvaluationEntity item) async {
    final current = user;
    if (current == null) return;
    await repository.restoreEvaluation(current, item);
    notifyListeners();
  }
}
