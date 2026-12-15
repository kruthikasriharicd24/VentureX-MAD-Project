import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:venturex/core/settings_store.dart';
import 'package:venturex/core/supabase_service.dart';
import 'package:venturex/core/validator.dart';
import 'package:venturex/data/cloud_models.dart';
import 'package:venturex/data/models.dart';
import 'package:venturex/data/repository.dart';
import 'package:venturex/data/seed.dart';
import 'package:venturex/logic/aspects.dart';
import 'package:venturex/logic/sentiment.dart';
import 'package:venturex/logic/trends.dart';
import 'package:venturex/logic/types.dart';
import 'package:venturex/logic/viability_v2.dart';

/// Result of a sign-in, registration or recovery action.
///
/// `error` means nothing changed and the form should stay open. `notice` means
/// the action succeeded but still needs the user (for example confirming the
/// email before the first sign-in).
class AuthAttempt {
  const AuthAttempt.success()
      : error = null,
        notice = null;
  const AuthAttempt.failure(this.error) : notice = null;
  const AuthAttempt.notice(this.notice) : error = null;

  final String? error;
  final String? notice;
  bool get isSuccess => error == null;
}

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

  /// Set by Supabase's `passwordRecovery` event so the router can hold the
  /// person on the "choose a new password" screen.
  bool passwordRecovery = false;

  DateTime? accountCreatedAt;
  DateTime? profileUpdatedAt;

  StreamSubscription<AuthState>? _authSubscription;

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
        _listenToAuthChanges();
        await _applyAuthUser(cloud.client?.auth.currentUser);
        // The launch link may have been exchanged before the auth listener
        // existed; the service records it independently.
        if (cloud.recoveryPending) passwordRecovery = true;
      } else {
        final restored = await repository.currentUser;
        user = restored;
        if (restored != null && SeedData.isSeedEmail(restored.email)) {
          // Never reopen the app as a bundled showcase account. The demo login
          // remains available for one session, then the next launch asks for
          // the person's own name, email and password.
          await repository.logout();
          user = null;
        }
        accountCreatedAt = restored == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(restored.createdAt);
        profileUpdatedAt = null;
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

  /// Stable account identifier shown on the profile screen. Cloud accounts use
  /// the Supabase `auth.users` UUID; local accounts fall back to the SQLite id.
  String get accountId =>
      _supabase?.client?.auth.currentUser?.id ??
      (user == null ? '' : user!.id.toString());

  /// True only when a cloud session is actually active, not merely configured.
  bool get isCloudSignedIn => _supabase?.client?.auth.currentUser != null;

  /// Keeps the app-level session in step with Supabase: token refresh, sign-out
  /// from another screen, profile metadata updates and recovery links.
  void _listenToAuthChanges() {
    final client = _supabase?.client;
    if (client == null) return;
    _authSubscription ??= client.auth.onAuthStateChange.listen((state) {
      final event = state.event;
      if (event == AuthChangeEvent.signedOut) {
        user = null;
        accountCreatedAt = null;
        profileUpdatedAt = null;
        passwordRecovery = false;
        notifyListeners();
        return;
      }
      if (event == AuthChangeEvent.passwordRecovery) {
        passwordRecovery = true;
        final authUser = state.session?.user ?? client.auth.currentUser;
        if (authUser != null) {
          // Set the identity synchronously so the router can open the reset
          // screen without a one-frame bounce through the login page.
          user = _fromAuthUser(authUser, null);
          unawaited(_applyAuthUser(authUser));
        }
        notifyListeners();
        return;
      }
      if (event == AuthChangeEvent.initialSession ||
          event == AuthChangeEvent.signedIn ||
          event == AuthChangeEvent.tokenRefreshed ||
          event == AuthChangeEvent.userUpdated) {
        final authUser = state.session?.user ?? client.auth.currentUser;
        if (authUser != null) {
          unawaited(_applyAuthUser(authUser));
        }
      }
    });
  }

  /// Loads the public profile row and projects it into the UI model. Falling
  /// back to auth metadata keeps sign-in usable if the profile query is briefly
  /// unavailable, but the row remains the source of truth.
  Future<void> _applyAuthUser(User? authUser) async {
    if (authUser == null) {
      user = null;
      accountCreatedAt = null;
      profileUpdatedAt = null;
      notifyListeners();
      return;
    }
    CloudProfile? profile;
    try {
      profile = await _supabase?.fetchProfile(authUser.id);
    } catch (_) {
      profile = null;
    }
    user = _fromAuthUser(authUser, profile);
    accountCreatedAt =
        profile?.createdAt ?? DateTime.tryParse(authUser.createdAt);
    profileUpdatedAt = profile?.updatedAt;
    notifyListeners();
  }

  UserEntity _fromAuthUser(User authUser, CloudProfile? profile) {
    final email = authUser.email ?? '';
    final metadataName = authUser.userMetadata?['display_name'] as String?;
    final candidate = (profile?.displayName ?? metadataName ?? '').trim();
    final fallback = email.split('@').first.trim();
    final displayName =
        candidate.isNotEmpty ? candidate : (fallback.isEmpty ? 'Founder' : fallback);
    return UserEntity(
      id: authUser.id.hashCode,
      email: email,
      passwordHash: 'supabase-auth',
      salt: '',
      displayName: displayName,
      createdAt: DateTime.tryParse(authUser.createdAt)?.millisecondsSinceEpoch ??
          DateTime.now().millisecondsSinceEpoch,
    );
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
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

  Future<AuthAttempt> login(String email, String password) async {
    final cloud = _supabase;
    if (cloud != null && cloud.isReady) {
      try {
        final response = await cloud.client!.auth.signInWithPassword(
          email: email.trim(),
          password: password,
        );
        final authUser = response.user;
        if (authUser == null) {
          return const AuthAttempt.failure('Sign in failed. Check your details.');
        }
        await _applyAuthUser(authUser);
        return const AuthAttempt.success();
      } on AuthException catch (e) {
        return AuthAttempt.failure(
          e.message.isEmpty ? 'Could not sign in right now.' : e.message,
        );
      } catch (_) {
        return const AuthAttempt.failure(
          'Could not reach the cloud workspace. Check your connection.',
        );
      }
    }
    final result = await repository.login(email, password);
    if (result.isOk) {
      user = result.value;
      accountCreatedAt = DateTime.fromMillisecondsSinceEpoch(
        result.value!.createdAt,
      );
      notifyListeners();
      return const AuthAttempt.success();
    }
    return AuthAttempt.failure(result.error);
  }

  Future<AuthAttempt> register(
    String name,
    String email,
    String password,
  ) async {
    final cleanName = Validator.sanitize(name);
    final cleanEmail = Validator.sanitize(email).toLowerCase();
    final nameError = Validator.displayName(cleanName);
    if (nameError != null) return AuthAttempt.failure(nameError);
    final emailError = Validator.email(cleanEmail);
    if (emailError != null) return AuthAttempt.failure(emailError);
    final passwordError = Validator.password(password);
    if (passwordError != null) return AuthAttempt.failure(passwordError);

    final cloud = _supabase;
    if (cloud != null && cloud.isReady) {
      try {
        final response = await cloud.client!.auth.signUp(
          email: cleanEmail,
          password: password,
          data: {'display_name': cleanName},
        );
        if (response.session == null) {
          return const AuthAttempt.notice(
            'Account created. Check your email to confirm, then sign in.',
          );
        }
        final authUser = response.user;
        if (authUser == null) {
          return const AuthAttempt.failure('Could not create your account.');
        }
        await _applyAuthUser(authUser);
        return const AuthAttempt.success();
      } on AuthException catch (e) {
        return AuthAttempt.failure(
          e.message.isEmpty ? 'Could not create your account.' : e.message,
        );
      } catch (_) {
        return const AuthAttempt.failure(
          'Could not reach the cloud workspace. Check your connection.',
        );
      }
    }
    final result = await repository.register(name, email, password);
    if (result.isOk) {
      user = result.value;
      accountCreatedAt = DateTime.fromMillisecondsSinceEpoch(
        result.value!.createdAt,
      );
      notifyListeners();
      return const AuthAttempt.success();
    }
    return AuthAttempt.failure(result.error);
  }

  /// Sends a Supabase recovery email. Local accounts have no mailbox, so the
  /// offline workspace explains the limitation instead of pretending to send.
  Future<AuthAttempt> requestPasswordReset(String email) async {
    final cleanEmail = Validator.sanitize(email).toLowerCase();
    final error = Validator.email(cleanEmail);
    if (error != null) return AuthAttempt.failure(error);

    final cloud = _supabase;
    if (cloud == null || !cloud.isReady) {
      return const AuthAttempt.notice(
        'Password reset links need the cloud workspace. Sign in with the '
        'password you chose, or use the demo account on this device.',
      );
    }
    try {
      await cloud.requestPasswordReset(cleanEmail);
      return const AuthAttempt.notice(
        'Reset link sent. Open it on this device to choose a new password.',
      );
    } on AuthException catch (e) {
      return AuthAttempt.failure(
        e.message.isEmpty ? 'Could not send the reset email.' : e.message,
      );
    } catch (_) {
      return const AuthAttempt.failure(
        'Could not send the reset email. Check your connection.',
      );
    }
  }

  /// Applies a new password to the recovery session opened by the email link.
  Future<AuthAttempt> updatePassword(String password) async {
    final error = Validator.password(password);
    if (error != null) return AuthAttempt.failure(error);
    final cloud = _supabase;
    if (cloud == null || !cloud.isReady) {
      return const AuthAttempt.failure(
        'Changing a password needs the cloud workspace.',
      );
    }
    try {
      await cloud.updatePassword(password);
      passwordRecovery = false;
      notifyListeners();
      return const AuthAttempt.success();
    } on AuthException catch (e) {
      return AuthAttempt.failure(
        e.message.isEmpty ? 'Could not update the password.' : e.message,
      );
    } catch (_) {
      return const AuthAttempt.failure(
        'Could not update the password. Check your connection.',
      );
    }
  }

  /// Renames the signed-in founder. In cloud mode the public profile row is
  /// updated first, then auth metadata, so other screens see the new name.
  Future<AuthAttempt> updateProfileName(String name) async {
    final current = user;
    if (current == null) return const AuthAttempt.failure('Please sign in again');
    final clean = Validator.sanitize(name);
    final error = Validator.displayName(clean);
    if (error != null) return AuthAttempt.failure(error);

    final cloud = _supabase;
    final authUser = cloud?.client?.auth.currentUser;
    if (cloud != null && cloud.isReady && authUser != null) {
      try {
        await cloud.updateDisplayName(authUser.id, clean);
        CloudProfile? profile;
        try {
          profile = await cloud.fetchProfile(authUser.id);
        } catch (_) {
          profile = null;
        }
        final saved = profile?.displayName ?? '';
        user = current.copyWith(displayName: saved.isEmpty ? clean : saved);
        profileUpdatedAt = profile?.updatedAt ?? DateTime.now();
        notifyListeners();
        return const AuthAttempt.success();
      } on AuthException catch (e) {
        return AuthAttempt.failure(
          e.message.isEmpty ? 'Could not update your profile.' : e.message,
        );
      } catch (_) {
        return const AuthAttempt.failure(
          'Could not update your profile. Check your connection.',
        );
      }
    }

    final result = await repository.updateDisplayName(current.id, clean);
    if (!result.isOk) return AuthAttempt.failure(result.error);
    user = result.value;
    profileUpdatedAt = DateTime.now();
    notifyListeners();
    return const AuthAttempt.success();
  }

  Future<void> logout() async {
    final cloud = _supabase;
    if (cloud != null && cloud.isReady) await cloud.signOut();
    await repository.logout();
    user = null;
    accountCreatedAt = null;
    profileUpdatedAt = null;
    passwordRecovery = false;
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
