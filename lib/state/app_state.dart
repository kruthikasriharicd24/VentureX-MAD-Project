import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:venturex/core/settings_store.dart';
import 'package:venturex/core/supabase_service.dart';
import 'package:venturex/core/validator.dart';
import 'package:venturex/data/cloud_models.dart';
import 'package:venturex/data/market_data.dart';
import 'package:venturex/data/models.dart';
import 'package:venturex/data/repository.dart';
import 'package:venturex/data/backend.dart';
import 'package:venturex/data/seed.dart';
import 'package:venturex/logic/aspects.dart';
import 'package:venturex/logic/sentiment.dart';
import 'package:venturex/logic/trends.dart';
import 'package:venturex/logic/types.dart';
import 'package:venturex/logic/viability_engine.dart';
import 'package:venturex/logic/validation_tools.dart';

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
    Backend? backend,
  })  : _settings = settings,
        _supabase = supabase,
        _backend = backend;

  final AppRepository repository;
  final SettingsStore? _settings;
  final SupabaseService? _supabase;
  final Backend? _backend;

  bool initialized = false;
  String? initializationError;
  UserEntity? user;
  CloudProfile? cloudProfile;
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
  List<EvaluationEntity> _cloudEvaluations = const [];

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
        // Supabase is the only authentication authority. SQLite may still hold
        // cached analytics/evaluator rows, but it never restores a session.
        user = null;
        cloudProfile = null;
        accountCreatedAt = null;
        profileUpdatedAt = null;
        passwordRecovery = false;
      }
      demoMode = _settings?.demoMode.value ?? false;
      initialized = true;
    } catch (error, stack) {
      debugPrint('Workspace initialization failed: $error\n$stack');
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

  /// Role from the Supabase profile row. Defaults to entrepreneur for legacy
  /// evaluator tests and for accounts whose profile row has not loaded yet;
  /// writes are still authorized by RLS, so this is only a UI/state hint.
  String get currentRole =>
      (cloudProfile?.role ?? 'entrepreneur').toLowerCase();

  bool get isEntrepreneur => currentRole == 'entrepreneur';
  bool get isReviewer => currentRole == 'reviewer';

  /// Keeps the app-level session in step with Supabase: token refresh, sign-out
  /// from another screen, profile metadata updates and recovery links.
  void _listenToAuthChanges() {
    final client = _supabase?.client;
    if (client == null) return;
    _authSubscription ??= client.auth.onAuthStateChange.listen((state) {
      final event = state.event;
      if (event == AuthChangeEvent.signedOut) {
        user = null;
        _cloudEvaluations = const [];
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
      cloudProfile = null;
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
    cloudProfile = profile;
    user = _fromAuthUser(authUser, profile);
    await repository.cacheCloudUser(user!);
    await _syncCloudEvaluations();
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
    final displayName = candidate.isNotEmpty
        ? candidate
        : (fallback.isEmpty ? 'Founder' : fallback);
    return UserEntity(
      id: authUser.id.hashCode,
      email: email,
      passwordHash: 'supabase-auth',
      salt: '',
      displayName: displayName,
      createdAt:
          DateTime.tryParse(authUser.createdAt)?.millisecondsSinceEpoch ??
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

  Future<void> _syncCloudEvaluations() async {
    final backend = _backend;
    if (backend == null || !backend.isCloud || !isCloudSignedIn) {
      _cloudEvaluations = const [];
      notifyListeners();
      return;
    }
    try {
      final current = user;
      if (current == null) return;
      final remoteItems = await backend.evaluations();
      final cachedItems = <EvaluationEntity>[];
      for (final item in remoteItems) {
        cachedItems.add(
          await repository.cacheCloudEvaluation(current, item),
        );
      }
      await repository.refresh();
      _cloudEvaluations = cachedItems;
      notifyListeners();
    } catch (_) {
      _cloudEvaluations = repository.evaluationsListenable.value;
      notifyListeners();
    }
  }

  List<CompanyEntity> get companies => repository.companies.value;

  List<ReviewEntity> get reviews => repository.reviews.value;

  LocalReviewEvidence reviewEvidenceFor(String category) {
    final companyIds = {
      for (final company in companies)
        if (MarketData.canonicalCategory(company.category) ==
            MarketData.canonicalCategory(category))
          company.id,
    };
    final categoryReviews = reviews
        .where((review) =>
            !review.isSynthetic && companyIds.contains(review.companyId))
        .toList();
    final sentiment = categoryReviews.isEmpty
        ? 0.0
        : categoryReviews
                .map((review) => review.sentimentScore)
                .reduce((first, second) => first + second) /
            categoryReviews.length;
    final companiesById = {
      for (final company in companies) company.id: company,
    };
    final competitorReviews = <String, List<ReviewEntity>>{};
    for (final review in categoryReviews) {
      final companyName = companiesById[review.companyId]?.name;
      if (companyName == null) continue;
      final normalized =
          companyName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
      for (final competitor in MarketData.competitors) {
        if (competitor.name
                .toLowerCase()
                .replaceAll(RegExp(r'[^a-z0-9]'), '') ==
            normalized) {
          competitorReviews
              .putIfAbsent(competitor.name.toLowerCase(), () => [])
              .add(review);
        }
      }
    }
    return LocalReviewEvidence(
      count: categoryReviews.length,
      averageSentiment: sentiment,
      complaintTexts: [
        for (final review in categoryReviews)
          if (review.rating <= 2 || review.sentimentScore < -0.15) review.text,
      ],
      competitors: {
        for (final entry in competitorReviews.entries)
          entry.key: LocalCompanyFeedback(
            reviewCount: entry.value.length,
            averageSentiment: entry.value
                    .map((review) => review.sentimentScore)
                    .reduce((first, second) => first + second) /
                entry.value.length,
          ),
      },
    );
  }

  List<EvaluationEntity> get evaluations => isCloudSignedIn
      ? _cloudEvaluations
      : repository.evaluationsListenable.value;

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
    final items = companies
        .where((company) {
          final matchesCategory = category == 'All' ||
              company.category.toLowerCase() == category.toLowerCase();
          final matchesQuery = needle.isEmpty ||
              company.name.toLowerCase().contains(needle) ||
              company.description.toLowerCase().contains(needle) ||
              company.category.toLowerCase().contains(needle);
          return matchesCategory && matchesQuery;
        })
        .map((company) => _summarize(company, reviewsFor(company.id)))
        .toList();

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
        items.sort((a, b) => a.company.name
            .toLowerCase()
            .compareTo(b.company.name.toLowerCase()));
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
      final categoryReviews =
          reviews.where((r) => ids.contains(r.companyId)).toList();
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
    final recent =
        reviews.isEmpty ? const <ReviewEntity>[] : reviews.take(5).toList();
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

  CompanySummary _summarize(
      CompanyEntity company, List<ReviewEntity> companyReviews) {
    if (companyReviews.isEmpty) {
      return CompanySummary(company: company);
    }
    final rating =
        companyReviews.fold<double>(0, (sum, review) => sum + review.rating) /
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
        final localSentiment =
            SentimentScorer.aspectSentiment(review.text, aspect);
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
    final cleanEmail = Validator.sanitize(email).toLowerCase();
    final emailError = Validator.email(cleanEmail);
    if (emailError != null) return AuthAttempt.failure(emailError);
    if (password.isEmpty) {
      return const AuthAttempt.failure('Password is required.');
    }

    final cloud = _supabase;
    if (cloud == null || !cloud.isReady) {
      return const AuthAttempt.failure(
        'Supabase is not configured. Add SUPABASE_URL and SUPABASE_ANON_KEY, then restart the app.',
      );
    }
    try {
      final response = await cloud.client!.auth.signInWithPassword(
        email: cleanEmail,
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
        'Could not connect to Supabase. Check your internet connection and try again.',
      );
    }
  }

  Future<AuthAttempt> register({
    required String name,
    required String email,
    required String password,
    required String confirmPassword,
    required String role,
    required String country,
    required String stateRegion,
    required String city,
    required String phone,
  }) async {
    final cleanName = Validator.sanitize(name);
    final cleanEmail = Validator.sanitize(email).toLowerCase();
    final cleanCountry = Validator.sanitize(country);
    final cleanState = Validator.sanitize(stateRegion);
    final cleanCity = Validator.sanitize(city);
    final cleanPhone = Validator.sanitize(phone);
    final cleanRole = role.trim().toLowerCase();

    final nameError = Validator.displayName(cleanName);
    if (nameError != null) return AuthAttempt.failure(nameError);
    final emailError = Validator.email(cleanEmail);
    if (emailError != null) return AuthAttempt.failure(emailError);
    final roleError = Validator.role(cleanRole);
    if (roleError != null) return AuthAttempt.failure(roleError);
    final countryError = Validator.locationField(cleanCountry, 'Country');
    if (countryError != null) return AuthAttempt.failure(countryError);
    final stateError = Validator.locationField(cleanState, 'State/Region');
    if (stateError != null) return AuthAttempt.failure(stateError);
    final cityError = Validator.locationField(cleanCity, 'City');
    if (cityError != null) return AuthAttempt.failure(cityError);
    final phoneError = Validator.phone(cleanPhone);
    if (phoneError != null) return AuthAttempt.failure(phoneError);
    final passwordError = Validator.password(password);
    if (passwordError != null) return AuthAttempt.failure(passwordError);
    final confirmError = Validator.confirmPassword(password, confirmPassword);
    if (confirmError != null) return AuthAttempt.failure(confirmError);

    final cloud = _supabase;
    if (cloud == null || !cloud.isReady) {
      return const AuthAttempt.failure(
        'Supabase is not configured. Add SUPABASE_URL and SUPABASE_ANON_KEY, then restart the app.',
      );
    }
    try {
      final response = await cloud.signUp(
        email: cleanEmail,
        password: password,
        displayName: cleanName,
        role: cleanRole,
        country: cleanCountry,
        stateRegion: cleanState,
        city: cleanCity,
        phone: cleanPhone,
      );
      if (response.session == null) {
        return const AuthAttempt.notice(
          'Account created. Confirm your email, then sign in with your password.',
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
        'Could not connect to Supabase. Check your internet connection and try again.',
      );
    }
  }

  /// Sends a Supabase recovery email.
  Future<AuthAttempt> requestPasswordReset(String email) async {
    final cleanEmail = Validator.sanitize(email).toLowerCase();
    final error = Validator.email(cleanEmail);
    if (error != null) return AuthAttempt.failure(error);

    final cloud = _supabase;
    if (cloud == null || !cloud.isReady) {
      return const AuthAttempt.failure(
        'Supabase is not configured. Password reset needs a configured Supabase project.',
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
        'Could not connect to Supabase. Check your internet connection and try again.',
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
        'Supabase is not configured. Password update needs a configured Supabase project.',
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
        'Could not connect to Supabase. Check your internet connection and try again.',
      );
    }
  }

  /// Updates the signed-in profile in Supabase (name + location/contact fields).
  Future<AuthAttempt> updateProfileDetails({
    required String name,
    String? country,
    String? stateRegion,
    String? city,
    String? phone,
    String? bio,
  }) async {
    final current = user;
    if (current == null) {
      return const AuthAttempt.failure('Please sign in again');
    }
    final clean = Validator.sanitize(name);
    final error = Validator.displayName(clean);
    if (error != null) return AuthAttempt.failure(error);
    final cleanCountry = country?.trim() ?? cloudProfile?.country ?? '';
    final cleanState = stateRegion?.trim() ?? cloudProfile?.stateRegion ?? '';
    final cleanCity = city?.trim() ?? cloudProfile?.city ?? '';
    final cleanPhone = phone?.trim() ?? cloudProfile?.phone ?? '';
    final countryError = Validator.locationField(cleanCountry, 'Country');
    if (countryError != null) return AuthAttempt.failure(countryError);
    final stateError = Validator.locationField(cleanState, 'State/Region');
    if (stateError != null) return AuthAttempt.failure(stateError);
    final cityError = Validator.locationField(cleanCity, 'City');
    if (cityError != null) return AuthAttempt.failure(cityError);
    final phoneError = Validator.phone(cleanPhone);
    if (phoneError != null) return AuthAttempt.failure(phoneError);

    final cloud = _supabase;
    final authUser = cloud?.client?.auth.currentUser;
    if (cloud == null || !cloud.isReady || authUser == null) {
      return const AuthAttempt.failure(
          'No active Supabase session. Sign in again.');
    }
    try {
      await cloud.updateProfile(
        userId: authUser.id,
        displayName: clean,
        bio: bio,
        country: cleanCountry,
        stateRegion: cleanState,
        city: cleanCity,
        phone: cleanPhone,
      );
      await _applyAuthUser(authUser);
      return const AuthAttempt.success();
    } on AuthException catch (e) {
      return AuthAttempt.failure(
        e.message.isEmpty ? 'Could not update your profile.' : e.message,
      );
    } catch (_) {
      return const AuthAttempt.failure(
        'Could not connect to Supabase. Check your internet connection and try again.',
      );
    }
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
    String selectedCity = '',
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
      selectedCity: selectedCity,
    );
    final reviewEvidence = reviewEvidenceFor(input.category);
    final backend = _backend;
    final result = ViabilityEngine.evaluate(
      input,
      reviewEvidence: reviewEvidence,
    );
    final id = await repository.saveEvaluation(current, input, result);
    if (backend != null && backend.isCloud && isCloudSignedIn) {
      final cloudId =
          await backend.saveEvaluation(input: input, result: result);
      await repository.attachCloudEvaluationId(current, id, cloudId);
      await _syncCloudEvaluations();
    }
    notifyListeners();
    return id;
  }

  Future<void> saveValidationTools(
    int evaluationId,
    ValidationToolsData data,
  ) async {
    final current = user;
    if (current == null) {
      throw StateError('Sign in before saving report assumptions.');
    }
    final existing = evaluation(evaluationId);
    if (existing == null) {
      throw StateError('Evaluation is no longer available.');
    }
    final input = EvaluationInput(
      ideaName: existing.ideaName,
      category: existing.category,
      problemStatement: existing.problemStatement,
      targetAudience: existing.targetAudience,
      revenueModel: existing.revenueModel,
      budget: existing.budget,
      teamSize: existing.teamSize,
      selectedCity: existing.selectedCity,
      customerValidationYesCount: data.customerValidationYesCount,
    );
    final result = ViabilityEngine.evaluate(
      input,
      reviewEvidence: reviewEvidenceFor(existing.category),
    );
    final updated = existing.copyWith(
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
          .map((competitor) =>
              '${competitor.name}|${competitor.similarity}|${competitor.rating}|${competitor.category}|${competitor.bm25}|${competitor.whyTerms.join(',')}|${competitor.stage}|${competitor.city}|${competitor.foundedYear ?? ''}|${competitor.description}|${competitor.localReviewCount}|${competitor.localReviewSentiment}')
          .join('\n'),
      painPoints: result.painPoints
          .map((point) => '${point.aspect}|${point.mentions}|${point.share}')
          .join('\n'),
      confidenceLow: result.confidenceLow,
      confidenceHigh: result.confidenceHigh,
      stability: result.stability,
      sensitivity: jsonEncode(result.sensitivity
          .map((factor) => {
                'name': factor.name,
                'low': factor.low,
                'high': factor.high,
                'delta': factor.delta,
                'detail': factor.detail,
              })
          .toList()),
      themes: jsonEncode(result.themes
          .map((theme) => {
                'label': theme.label,
                'mentions': theme.mentions,
                'share': theme.share,
                'representative': theme.representative,
                'keywords': theme.keywords,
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
      validationData: data.toJson(),
    );
    final backend = _backend;
    if (backend != null &&
        backend.isCloud &&
        isCloudSignedIn &&
        existing.cloudId != null) {
      await backend.updateEvaluation(updated);
    }
    await repository.updateEvaluation(current, updated);
    if (backend != null && backend.isCloud && isCloudSignedIn) {
      await _syncCloudEvaluations();
    } else {
      notifyListeners();
    }
  }

  Future<void> deleteEvaluation(int id) async {
    final current = user;
    if (current == null) return;
    EvaluationEntity? cloudItem;
    for (final item in _cloudEvaluations) {
      if (item.id == id) {
        cloudItem = item;
        break;
      }
    }
    final backend = _backend;
    if (backend != null && backend.isCloud && cloudItem?.cloudId != null) {
      await backend.deleteEvaluation(cloudItem!.cloudId!);
    }
    await repository.deleteEvaluation(current, id);
    await _syncCloudEvaluations();
    notifyListeners();
  }

  Future<void> restoreEvaluation(EvaluationEntity item) async {
    final current = user;
    if (current == null) return;
    await repository.restoreEvaluation(current, item);
    final backend = _backend;
    if (backend != null &&
        backend.isCloud &&
        isCloudSignedIn &&
        item.cloudId != null) {
      final restoredCloudId = await backend.restoreEvaluation(item);
      await repository.attachCloudEvaluationId(
        current,
        item.id,
        restoredCloudId,
      );
    }
    await _syncCloudEvaluations();
    notifyListeners();
  }
}
