import 'dart:io';
import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:storage_client/storage_client.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

import 'package:venturex/core/config.dart';
import 'package:venturex/core/settings_store.dart';
import 'package:venturex/core/supabase_service.dart';
import 'package:venturex/data/cloud_models.dart';
import 'package:venturex/data/models.dart';
import 'package:venturex/data/repository.dart';
import 'package:venturex/logic/sentiment.dart';
import 'package:venturex/logic/types.dart';
import 'package:venturex/logic/validation_tools.dart';

class BackendException implements Exception {
  const BackendException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// The single Supabase gateway for discovery, publishing, reviews, saves,
/// analytics and notifications.
///
/// Supabase is authoritative. When credentials or a session are missing this
/// gateway throws a professional, actionable error; it never writes to SQLite
/// and then reports success as though the write reached the cloud. Local SQLite
/// remains available only as an evaluator/analytics cache.
class Backend {
  Backend({
    required this.repository,
    required this.supabase,
    required this.settings,
  });

  /// Retained for the preserved evaluator workspace and cache compatibility.
  final AppRepository repository;
  final SupabaseService supabase;

  /// Retained for settings compatibility; discovery no longer depends on it.
  final SettingsStore settings;

  bool get isCloud => supabase.isReady;

  String get label =>
      isCloud ? 'Supabase connected' : 'Supabase setup required';

  // ---------- ideas ----------

  Future<List<StartupIdea>> ideas({
    String query = '',
    String category = 'All',
    String sort = 'recent',
  }) async {
    final client = _requireClient();
    var request = client
        .from('startup_ideas')
        .select()
        .eq('status', 'published')
        .eq('is_synthetic', false);
    if (category != 'All') request = request.eq('category', category);
    final needle = _filterTerm(query);
    if (needle.isNotEmpty) {
      request = request.or(
        'title.ilike.%$needle%,tagline.ilike.%$needle%,description.ilike.%$needle%',
      );
    }
    try {
      final rows = await request.order('created_at', ascending: false);
      final reviews = await _reviewRows();
      final saved = (await savedIds()).toList();
      final profiles = await _profileNames();
      final items = rows.map((row) {
        final id = str(row['id']);
        final own = reviews.where((r) => str(r['idea_id']) == id).toList();
        final rating = own.isEmpty
            ? 0.0
            : own.fold<int>(0, (sum, r) => sum + intOf(r['rating'])) /
                own.length;
        final sentiment = own.isEmpty
            ? 0.0
            : own.fold<double>(0, (sum, r) => sum + dbl(r['sentiment_score'])) /
                own.length;
        final ownerId = str(row['owner_id']);
        return StartupIdea(
          id: id,
          title: str(row['title']),
          tagline: str(row['tagline']),
          description: str(row['description']),
          category: str(row['category']),
          problem: str(row['problem']),
          solution: str(row['solution']),
          targetAudience: str(row['target_audience']),
          features: listOf(row['features']),
          imageUrl: nullableStr(row['image_url']),
          ownerId: ownerId,
          ownerName: profiles[ownerId] ?? 'Founder',
          averageRating: rating,
          reviewCount: own.length,
          sentiment: sentiment,
          publishedAt: dateOf(row['published_at'] ?? row['created_at']),
          isSaved: saved.contains(id),
          country: str(row['country']),
          stateRegion: str(row['state_region']),
          city: str(row['city']),
          status: str(row['status'], fallback: 'published'),
          isSynthetic: row['is_synthetic'] == true,
        );
      }).toList();
      return _sortIdeas(items, sort);
    } catch (e) {
      throw BackendException(_cloudError(e, 'Could not load ideas.'));
    }
  }

  Future<StartupIdea?> idea(String id) async {
    final all = await ideas();
    for (final item in all) {
      if (item.id == id) return item;
    }
    return null;
  }

  List<StartupIdea> _sortIdeas(List<StartupIdea> items, String sort) {
    final sorted = [...items];
    switch (sort) {
      case 'rating':
        sorted.sort((a, b) => b.averageRating.compareTo(a.averageRating));
      case 'discussed':
        sorted.sort((a, b) => b.reviewCount.compareTo(a.reviewCount));
      case 'title':
        sorted.sort(
            (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
      default:
        sorted.sort((a, b) => b.publishedAt.compareTo(a.publishedAt));
    }
    return sorted;
  }

  Future<List<Map<String, dynamic>>> _reviewRows({String? ideaId}) async {
    var request =
        supabase.client!.from('reviews').select().eq('is_synthetic', false);
    if (ideaId != null) request = request.eq('idea_id', ideaId);
    final rows = await request.order('created_at');
    return rows.map((r) => Map<String, dynamic>.from(r)).toList();
  }

  Future<Map<String, String>> _profileNames() async {
    final rows =
        await supabase.client!.from('profiles').select('id,display_name');
    return {
      for (final row in rows)
        str(row['id']): str(row['display_name'], fallback: 'Founder'),
    };
  }

  // ---------- roles ----------

  Future<String> currentRole() async {
    final client = _requireClient();
    final user = client.auth.currentUser;
    if (user == null) throw const BackendException('Sign in to continue.');
    final profile = await supabase.fetchProfile(user.id);
    return (profile?.role ?? 'entrepreneur').toLowerCase();
  }

  /// Reviewer-authored actions are limited to the reviewer role in both the
  /// client and the database RLS policies.
  Future<void> _requireReviewer() async {
    final role = await currentRole();
    if (role != 'reviewer') {
      throw const BackendException(
        'Reviewing is reserved for Reviewer accounts.',
      );
    }
  }

  /// Publishing and founder analytics are limited to the entrepreneur role in
  /// both the client and the database RLS policies.
  Future<void> _requireEntrepreneur() async {
    final role = await currentRole();
    if (role != 'entrepreneur') {
      throw const BackendException(
        'Publishing is reserved for Entrepreneur accounts.',
      );
    }
  }

  // ---------- reviews ----------

  Future<List<StartupReview>> reviewsFor(String ideaId) async {
    _requireClient();
    try {
      final rows = await _reviewRows(ideaId: ideaId);
      final names = await _profileNames();
      return rows
          .map((r) => StartupReview(
                id: str(r['id']),
                ideaId: ideaId,
                authorId: str(r['reviewer_id']),
                authorName: names[str(r['reviewer_id'])] ?? 'Reviewer',
                rating: intOf(r['rating']),
                title: str(r['title']),
                body: str(r['body']),
                strengths: listOf(r['strengths']),
                weaknesses: listOf(r['weaknesses']),
                suggestion: str(r['suggestion']),
                sentiment: dbl(r['sentiment_score']),
                createdAt: dateOf(r['created_at']),
                isSynthetic: r['is_synthetic'] == true,
              ))
          .toList();
    } catch (e) {
      throw BackendException(_cloudError(e, 'Could not load reviews.'));
    }
  }

  /// Reviews authored by the signed-in reviewer, newest first. This powers the
  /// reviewer dashboard without exposing another reviewer's private workspace.
  Future<List<StartupReview>> myReviews() async {
    final client = _requireClient();
    await _requireReviewer();
    final user = client.auth.currentUser;
    if (user == null) return const [];
    try {
      final rows = await client
          .from('reviews')
          .select()
          .eq('reviewer_id', user.id)
          .eq('is_synthetic', false)
          .order('created_at', ascending: false);
      final names = await _profileNames();
      return rows
          .map((r) => StartupReview(
                id: str(r['id']),
                ideaId: str(r['idea_id']),
                authorId: user.id,
                authorName: names[user.id] ?? 'Reviewer',
                rating: intOf(r['rating']),
                title: str(r['title']),
                body: str(r['body']),
                strengths: listOf(r['strengths']),
                weaknesses: listOf(r['weaknesses']),
                suggestion: str(r['suggestion']),
                sentiment: dbl(r['sentiment_score']),
                createdAt: dateOf(r['created_at']),
                isSynthetic: r['is_synthetic'] == true,
              ))
          .toList();
    } catch (e) {
      throw BackendException(_cloudError(e, 'Could not load your reviews.'));
    }
  }

  Future<void> submitReview({
    required String ideaId,
    required int rating,
    required String title,
    required String body,
    List<String> strengths = const [],
    List<String> weaknesses = const [],
    String suggestion = '',
  }) async {
    final client = _requireClient();
    await _requireReviewer();
    final user = client.auth.currentUser;
    if (user == null) {
      throw const BackendException('Sign in to review an idea.');
    }
    final text = StringBuffer(body);
    if (strengths.isNotEmpty) {
      text.write('\n\nStrengths: ${strengths.join(', ')}');
    }
    if (weaknesses.isNotEmpty) {
      text.write('\n\nWeaknesses: ${weaknesses.join(', ')}');
    }
    if (suggestion.trim().isNotEmpty) {
      text.write('\n\nSuggestion: ${suggestion.trim()}');
    }
    try {
      await client.from('reviews').insert({
        'idea_id': ideaId,
        'reviewer_id': user.id,
        'rating': rating,
        'title': title,
        'body': body,
        'strengths': strengths,
        'weaknesses': weaknesses,
        'suggestion': suggestion,
        'sentiment_score': SentimentScorer.score(text.toString()),
      });
    } catch (e) {
      throw BackendException(_cloudError(e, 'Could not publish your review.'));
    }
  }

  // ---------- publishing ----------

  /// Uploads an image into the authenticated user's Storage folder and returns
  /// its public URL. A missing cloud connection is an error, never a fake URL.
  Future<String> uploadIdeaImage(File file) async {
    final client = _requireClient();
    final user = client.auth.currentUser;
    if (user == null) {
      throw const BackendException('Sign in to upload an image.');
    }
    try {
      final name =
          '${DateTime.now().microsecondsSinceEpoch}${p.extension(file.path)}';
      final path = '${user.id}/$name';
      await client.storage
          .from('idea-images')
          .upload(path, file, fileOptions: const FileOptions(upsert: false));
      return client.storage.from('idea-images').getPublicUrl(path);
    } catch (e) {
      throw BackendException(_cloudError(e, 'Could not upload this image.'));
    }
  }

  Future<StartupIdea> publishIdea({
    required String title,
    required String tagline,
    required String description,
    required String category,
    String problem = '',
    String solution = '',
    String targetAudience = '',
    List<String> features = const [],
    String? imageUrl,
    String country = '',
    String stateRegion = '',
    String city = '',
  }) async {
    final client = _requireClient();
    await _requireEntrepreneur();
    final user = client.auth.currentUser;
    if (user == null) {
      throw const BackendException('Sign in to publish an idea.');
    }
    try {
      final rows = await client.from('startup_ideas').insert({
        'owner_id': user.id,
        'category': category,
        'title': title,
        'tagline': tagline,
        'description': description,
        'problem': problem,
        'solution': solution,
        'target_audience': targetAudience,
        'features': features,
        'image_url': imageUrl,
        'country': country,
        'state_region': stateRegion,
        'city': city,
        'status': 'published',
        'published_at': DateTime.now().toUtc().toIso8601String(),
      }).select();
      final row = rows.first;
      return StartupIdea(
        id: str(row['id']),
        title: str(row['title']),
        tagline: str(row['tagline']),
        description: str(row['description']),
        category: str(row['category']),
        problem: str(row['problem']),
        solution: str(row['solution']),
        targetAudience: str(row['target_audience']),
        features: listOf(row['features']),
        imageUrl: nullableStr(row['image_url']),
        ownerId: str(row['owner_id']),
        ownerName: 'You',
        publishedAt: dateOf(row['published_at'] ?? row['created_at']),
        country: str(row['country']),
        stateRegion: str(row['state_region']),
        city: str(row['city']),
        status: 'published',
      );
    } catch (e) {
      throw BackendException(_cloudError(e, 'Could not publish your idea.'));
    }
  }

  Future<StartupIdea> saveIdea({
    required String? ideaId,
    required String title,
    required String tagline,
    required String description,
    required String category,
    String problem = '',
    String solution = '',
    String targetAudience = '',
    List<String> features = const [],
    String? imageUrl,
    String country = '',
    String stateRegion = '',
    String city = '',
    bool published = false,
  }) async {
    final client = _requireClient();
    await _requireEntrepreneur();
    final user = client.auth.currentUser;
    if (user == null) {
      throw const BackendException('Sign in to save an idea.');
    }
    final payload = <String, Object?>{
      'owner_id': user.id,
      'category': category,
      'title': title,
      'tagline': tagline,
      'description': description,
      'problem': problem,
      'solution': solution,
      'target_audience': targetAudience,
      'features': features,
      'image_url': imageUrl,
      'country': country,
      'state_region': stateRegion,
      'city': city,
      'status': published ? 'published' : 'draft',
      if (published) 'published_at': DateTime.now().toUtc().toIso8601String(),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
    try {
      final rows = ideaId == null
          ? await client.from('startup_ideas').insert(payload).select()
          : await client
              .from('startup_ideas')
              .update(payload)
              .eq('id', ideaId)
              .eq('owner_id', user.id)
              .select();
      if (rows.isEmpty) {
        throw const BackendException('This idea could not be found.');
      }
      final row = rows.first;
      return StartupIdea(
        id: str(row['id']),
        title: str(row['title']),
        tagline: str(row['tagline']),
        description: str(row['description']),
        category: str(row['category']),
        problem: str(row['problem']),
        solution: str(row['solution']),
        targetAudience: str(row['target_audience']),
        features: listOf(row['features']),
        imageUrl: nullableStr(row['image_url']),
        ownerId: str(row['owner_id']),
        ownerName: 'You',
        publishedAt: dateOf(row['published_at'] ?? row['created_at']),
        country: str(row['country']),
        stateRegion: str(row['state_region']),
        city: str(row['city']),
        status: str(row['status'], fallback: 'published'),
      );
    } catch (e) {
      throw BackendException(_cloudError(
        e,
        published
            ? 'Could not publish this idea.'
            : 'Could not save this draft.',
      ));
    }
  }

  Future<List<StartupIdea>> ownedIdeas() async {
    final client = _requireClient();
    await _requireEntrepreneur();
    final user = client.auth.currentUser;
    if (user == null) return const [];
    try {
      final rows = await client
          .from('startup_ideas')
          .select()
          .eq('owner_id', user.id)
          .order('updated_at', ascending: false);
      final profiles = await _profileNames();
      final saved = (await savedIds()).toList();
      final reviews = await _reviewRows();
      return rows.map((row) {
        final id = str(row['id']);
        final ideaReviews =
            reviews.where((review) => str(review['idea_id']) == id).toList();
        final rating = ideaReviews.isEmpty
            ? 0.0
            : ideaReviews.fold<int>(
                    0, (sum, review) => sum + intOf(review['rating'])) /
                ideaReviews.length;
        final ownerId = str(row['owner_id']);
        return StartupIdea(
          id: id,
          title: str(row['title']),
          tagline: str(row['tagline']),
          description: str(row['description']),
          category: str(row['category']),
          problem: str(row['problem']),
          solution: str(row['solution']),
          targetAudience: str(row['target_audience']),
          features: listOf(row['features']),
          imageUrl: nullableStr(row['image_url']),
          ownerId: ownerId,
          ownerName: profiles[ownerId] ?? 'You',
          averageRating: rating,
          reviewCount: ideaReviews.length,
          publishedAt: dateOf(row['published_at'] ?? row['created_at']),
          isSaved: saved.contains(id),
          country: str(row['country']),
          stateRegion: str(row['state_region']),
          city: str(row['city']),
        );
      }).toList();
    } catch (e) {
      throw BackendException(_cloudError(e, 'Could not load your ideas.'));
    }
  }

  Future<void> deleteIdea(String id) async {
    final client = _requireClient();
    await _requireEntrepreneur();
    try {
      await client.from('startup_ideas').delete().eq('id', id);
    } catch (e) {
      throw BackendException(_cloudError(e, 'Could not delete this idea.'));
    }
  }

  // ---------- evaluation history ----------

  Future<String> saveEvaluation({
    required EvaluationInput input,
    required EvaluationResult result,
  }) async {
    final client = _requireClient();
    await _requireEntrepreneur();
    final user = client.auth.currentUser;
    if (user == null) {
      throw const BackendException('Sign in to save an evaluation.');
    }
    try {
      final rows = await client.from('idea_evaluations').insert({
        'user_id': user.id,
        'idea_name': input.ideaName,
        'category': input.category,
        'inputs': {
          'problem_statement': input.problemStatement,
          'target_audience': input.targetAudience,
          'revenue_model': input.revenueModel,
          'budget': input.budget,
          'team_size': input.teamSize,
          'selected_city': input.selectedCity,
          'validation_tools': const ValidationToolsData().toMap(),
        },
        'scores': {
          'market_demand': result.breakdown.marketDemand,
          'pain_point_gap': result.breakdown.painPointGap,
          'competition_saturation': result.breakdown.competitionSaturation,
          'feasibility': result.breakdown.feasibility,
          'area_fit': result.breakdown.areaFit,
          'founder_readiness': result.breakdown.founderReadiness,
          'viability': result.breakdown.viability,
          'category_review_count': result.categoryReviewCount,
          'negative_review_count': result.negativeReviewCount,
          'factor_reasons': result.factors
              .map((factor) => {
                    'name': factor.name,
                    'score': factor.score,
                    'weight': factor.weight,
                    'reason': factor.reason,
                    'evidence': factor.evidence,
                  })
              .toList(),
          'confidence_level': result.confidenceLevel,
          'best_fit_cities': result.bestFitCities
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
              .toList(),
        },
        'verdict': result.verdict,
        'viability_score': result.breakdown.viability.round(),
        'confidence_low': result.confidenceLow.round(),
        'confidence_high': result.confidenceHigh.round(),
        'stability': result.stability,
        'sensitivity': result.sensitivity
            .map((item) => {
                  'name': item.name,
                  'low': item.low,
                  'high': item.high,
                  'delta': item.delta,
                  'detail': item.detail,
                })
            .toList(),
        'themes': result.themes
            .map((item) => {
                  'label': item.label,
                  'mentions': item.mentions,
                  'share': item.share,
                  'representative': item.representative,
                  'keywords': item.keywords,
                })
            .toList(),
        'recommendations': result.recommendations,
        'competitors': result.competitors
            .map((item) => {
                  'name': item.name,
                  'similarity': item.similarity,
                  'rating': item.rating,
                  'category': item.category,
                  'bm25': item.bm25,
                  'why_terms': item.whyTerms,
                  'description': item.description,
                  'city': item.city,
                  'founded_year': item.foundedYear,
                  'stage': item.stage,
                  'local_review_count': item.localReviewCount,
                  'local_review_sentiment': item.localReviewSentiment,
                })
            .toList(),
        'pain_points': result.painPoints
            .map((item) => {
                  'aspect': item.aspect,
                  'mentions': item.mentions,
                  'share': item.share,
                })
            .toList(),
        'formula': result.formula,
      }).select('id');
      if (rows.isEmpty) {
        throw const BackendException('Could not save the evaluation.');
      }
      return str(rows.first['id']);
    } catch (e) {
      if (e is BackendException) rethrow;
      throw BackendException(_cloudError(e, 'Could not save the evaluation.'));
    }
  }

  Future<List<EvaluationEntity>> evaluations() async {
    final client = _requireClient();
    await _requireEntrepreneur();
    final user = client.auth.currentUser;
    if (user == null) return const [];
    try {
      final rows = await client
          .from('idea_evaluations')
          .select()
          .eq('user_id', user.id)
          .order('created_at', ascending: false);
      return rows.map((row) => _evaluationEntity(row)).toList();
    } catch (e) {
      throw BackendException(
        _cloudError(e, 'Could not load evaluation history.'),
      );
    }
  }

  Future<void> deleteEvaluation(String id) async {
    final client = _requireClient();
    await _requireEntrepreneur();
    final user = client.auth.currentUser;
    if (user == null) return;
    try {
      await client
          .from('idea_evaluations')
          .delete()
          .eq('id', id)
          .eq('user_id', user.id);
    } catch (e) {
      throw BackendException(
        _cloudError(e, 'Could not delete the evaluation.'),
      );
    }
  }

  Future<void> updateEvaluation(EvaluationEntity item) async {
    final client = _requireClient();
    await _requireEntrepreneur();
    final user = client.auth.currentUser;
    final cloudId = item.cloudId;
    if (user == null || cloudId == null || cloudId.isEmpty) {
      throw const BackendException('Sign in to update this evaluation.');
    }
    try {
      final rows = await client
          .from('idea_evaluations')
          .update({
            'inputs': {
              'problem_statement': item.problemStatement,
              'target_audience': item.targetAudience,
              'revenue_model': item.revenueModel,
              'budget': item.budget,
              'team_size': item.teamSize,
              'selected_city': item.selectedCity,
              'validation_tools': _decodeMap(item.validationData),
            },
            'scores': _evaluationScores(item),
            'verdict': item.verdict,
            'viability_score': item.viabilityScore.round(),
            'confidence_low': item.confidenceLow.round(),
            'confidence_high': item.confidenceHigh.round(),
            'stability': item.stability,
            'sensitivity': _decodeList(item.sensitivity),
            'themes': _decodeList(item.themes),
            'recommendations': item.recommendations
                .split('\n')
                .where((line) => line.trim().isNotEmpty)
                .toList(),
            'competitors': _parseCompetitors(item.competitors),
            'pain_points': _parsePainPoints(item.painPoints),
          })
          .eq('id', cloudId)
          .eq('user_id', user.id)
          .select('id');
      if (rows.isEmpty) {
        throw const BackendException('Could not update this evaluation.');
      }
    } catch (e) {
      if (e is BackendException) rethrow;
      throw BackendException(
        _cloudError(e, 'Could not update this evaluation.'),
      );
    }
  }

  Future<String> restoreEvaluation(EvaluationEntity item) async {
    final client = _requireClient();
    await _requireEntrepreneur();
    final user = client.auth.currentUser;
    if (user == null) {
      throw const BackendException('Sign in to restore an evaluation.');
    }
    try {
      final rows = await client.from('idea_evaluations').insert({
        'user_id': user.id,
        'idea_name': item.ideaName,
        'category': item.category,
        'inputs': {
          'problem_statement': item.problemStatement,
          'target_audience': item.targetAudience,
          'revenue_model': item.revenueModel,
          'budget': item.budget,
          'team_size': item.teamSize,
          'selected_city': item.selectedCity,
          'validation_tools': _decodeMap(item.validationData),
        },
        'scores': _evaluationScores(item),
        'verdict': item.verdict,
        'viability_score': item.viabilityScore.round(),
        'confidence_low': item.confidenceLow.round(),
        'confidence_high': item.confidenceHigh.round(),
        'stability': item.stability,
        'sensitivity': _decodeList(item.sensitivity),
        'themes': _decodeList(item.themes),
        'recommendations': item.recommendations
            .split('\n')
            .where((line) => line.trim().isNotEmpty)
            .toList(),
        'competitors': _parseCompetitors(item.competitors),
        'pain_points': _parsePainPoints(item.painPoints),
      }).select('id');
      if (rows.isEmpty) {
        throw const BackendException('Could not restore the evaluation.');
      }
      return str(rows.first['id']);
    } catch (e) {
      if (e is BackendException) rethrow;
      throw BackendException(
        _cloudError(e, 'Could not restore the evaluation.'),
      );
    }
  }

  List<Map<String, dynamic>> _decodeList(String value) {
    if (value.isEmpty) return const [];
    final decoded = jsonDecode(value);
    if (decoded is! List) return const [];
    return decoded.whereType<Map>().map(Map<String, dynamic>.from).toList();
  }

  Map<String, dynamic> _decodeMap(String value) {
    if (value.trim().isEmpty) return const {};
    final decoded = jsonDecode(value);
    if (decoded is! Map) {
      throw const FormatException('Expected validation data to be an object.');
    }
    return Map<String, dynamic>.from(decoded);
  }

  Map<String, dynamic> _evaluationScores(EvaluationEntity item) => {
        'market_demand': item.marketDemand,
        'pain_point_gap': item.painPointGap,
        'competition_saturation': item.competitionSaturation,
        'feasibility': item.feasibility,
        'area_fit': item.areaFit,
        'founder_readiness': item.founderReadiness,
        'viability': item.viabilityScore,
        'category_review_count': item.categoryReviewCount,
        'negative_review_count': item.negativeReviewCount,
        'factor_reasons': _decodeList(item.factorReasons),
        'confidence_level': item.confidenceLevel,
        'best_fit_cities': _decodeList(item.bestFitCities),
      };

  List<Map<String, dynamic>> _parseCompetitors(String value) =>
      value.split('\n').where((line) => line.trim().isNotEmpty).map((line) {
        final parts = line.split('|');
        return {
          'name': parts.isNotEmpty ? parts[0] : '',
          'similarity': parts.length > 1 ? double.tryParse(parts[1]) ?? 0 : 0,
          'rating': parts.length > 2 ? double.tryParse(parts[2]) ?? 0 : 0,
          'category': parts.length > 3 ? parts[3] : '',
          'bm25': parts.length > 4 ? double.tryParse(parts[4]) ?? 0 : 0,
          'why_terms': parts.length > 5 && parts[5].isNotEmpty
              ? parts[5].split(',')
              : <String>[],
          'stage': parts.length > 6 ? parts[6] : '',
          'city': parts.length > 7 ? parts[7] : '',
          'founded_year': parts.length > 8 ? int.tryParse(parts[8]) : null,
          'description': parts.length > 9 ? parts[9] : '',
          'local_review_count':
              parts.length > 10 ? int.tryParse(parts[10]) ?? 0 : 0,
          'local_review_sentiment':
              parts.length > 11 ? double.tryParse(parts[11]) ?? 0 : 0,
        };
      }).toList();

  List<Map<String, dynamic>> _parsePainPoints(String value) =>
      value.split('\n').where((line) => line.trim().isNotEmpty).map((line) {
        final parts = line.split('|');
        return {
          'aspect': parts.isNotEmpty ? parts[0] : '',
          'mentions': parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0,
          'share': parts.length > 2 ? double.tryParse(parts[2]) ?? 0 : 0,
        };
      }).toList();

  EvaluationEntity _evaluationEntity(Map<String, dynamic> row) {
    final inputs = row['inputs'] is Map
        ? Map<String, dynamic>.from(row['inputs'] as Map)
        : const <String, dynamic>{};
    final scores = row['scores'] is Map
        ? Map<String, dynamic>.from(row['scores'] as Map)
        : const <String, dynamic>{};
    final created = dateOf(row['created_at']);
    final id = str(row['id']).hashCode & 0x7fffffff;
    final competitorRows = row['competitors'] is List
        ? (row['competitors'] as List).whereType<Map>().toList()
        : const <Map>[];
    final painRows = row['pain_points'] is List
        ? (row['pain_points'] as List).whereType<Map>().toList()
        : const <Map>[];
    return EvaluationEntity(
      id: id,
      userId: 0,
      cloudId: str(row['id']),
      ideaName: str(row['idea_name']),
      category: str(row['category']),
      problemStatement: str(inputs['problem_statement']),
      targetAudience: str(inputs['target_audience']),
      revenueModel: str(inputs['revenue_model']),
      budget: dbl(inputs['budget']),
      teamSize: intOf(inputs['team_size']),
      selectedCity: str(inputs['selected_city']),
      marketDemand: dbl(scores['market_demand']),
      painPointGap: dbl(scores['pain_point_gap']),
      competitionSaturation: dbl(scores['competition_saturation']),
      feasibility: dbl(scores['feasibility']),
      areaFit: dbl(scores['area_fit']),
      founderReadiness: dbl(scores['founder_readiness']),
      viabilityScore: dbl(row['viability_score']),
      verdict: str(row['verdict']),
      recommendations: listOf(row['recommendations']).join('\n'),
      competitors: competitorRows
          .map((item) => [
                str(item['name']),
                dbl(item['similarity']).toString(),
                dbl(item['rating']).toString(),
                str(item['category']),
                dbl(item['bm25']).toString(),
                (item['why_terms'] is List
                        ? (item['why_terms'] as List)
                            .whereType<String>()
                            .join(',')
                        : str(item['why']))
                    .toString(),
                str(item['stage']),
                str(item['city']),
                item['founded_year'] == null
                    ? ''
                    : intOf(item['founded_year']).toString(),
                str(item['description']),
                intOf(item['local_review_count']).toString(),
                dbl(item['local_review_sentiment']).toString(),
              ].join('|'))
          .join('\n'),
      painPoints: painRows
          .map((item) =>
              '${str(item['aspect'])}|${intOf(item['mentions'])}|${dbl(item['share'])}')
          .join('\n'),
      createdAt: created.millisecondsSinceEpoch,
      confidenceLow: dbl(row['confidence_low']),
      confidenceHigh: dbl(row['confidence_high']),
      stability: str(row['stability'], fallback: 'Medium'),
      sensitivity:
          jsonEncode(row['sensitivity'] is List ? row['sensitivity'] : []),
      themes: jsonEncode(row['themes'] is List ? row['themes'] : []),
      categoryReviewCount: scores['category_review_count'] == null
          ? -1
          : intOf(scores['category_review_count']),
      negativeReviewCount: scores['negative_review_count'] == null
          ? -1
          : intOf(scores['negative_review_count']),
      factorReasons: jsonEncode(scores['factor_reasons'] is List
          ? scores['factor_reasons']
          : const []),
      confidenceLevel: str(scores['confidence_level'], fallback: 'Low'),
      bestFitCities: jsonEncode(scores['best_fit_cities'] is List
          ? scores['best_fit_cities']
          : const []),
      validationData: jsonEncode(inputs['validation_tools'] is Map
          ? inputs['validation_tools']
          : const {}),
    );
  }

  // ---------- saved ideas ----------

  Future<Set<String>> savedIds() async {
    final client = _requireClient();
    final user = client.auth.currentUser;
    if (user == null) return <String>{};
    try {
      final rows = await client
          .from('saved_ideas')
          .select('idea_id')
          .eq('user_id', user.id);
      return rows.map((r) => str(r['idea_id'])).toSet();
    } catch (e) {
      throw BackendException(_cloudError(e, 'Could not load saved ideas.'));
    }
  }

  Future<void> toggleSave(String ideaId) async {
    final client = _requireClient();
    final user = client.auth.currentUser;
    if (user == null) throw const BackendException('Sign in to save an idea.');
    try {
      final removed = await client
          .from('saved_ideas')
          .delete()
          .eq('user_id', user.id)
          .eq('idea_id', ideaId)
          .select();
      if (removed.isEmpty) {
        await client.from('saved_ideas').insert({
          'user_id': user.id,
          'idea_id': ideaId,
        });
      }
    } catch (e) {
      throw BackendException(
          _cloudError(e, 'Could not update your saved ideas.'));
    }
  }

  // ---------- notifications ----------

  Future<List<AppNotification>> notifications() async {
    final client = _requireClient();
    final user = client.auth.currentUser;
    if (user == null) return const [];
    try {
      final rows = await client
          .from('notifications')
          .select()
          .eq('user_id', user.id)
          .order('created_at', ascending: false);
      return rows
          .map((r) => AppNotification(
                id: str(r['id']),
                title: str(r['title']),
                body: str(r['body']),
                type: str(r['type'], fallback: 'info'),
                isRead: r['is_read'] == true,
                createdAt: dateOf(r['created_at']),
                ideaId: nullableStr(r['idea_id']),
              ))
          .toList();
    } catch (e) {
      throw BackendException(
          _cloudError(e, 'Could not load your notifications.'));
    }
  }

  Future<void> markNotificationRead(String id) async {
    final client = _requireClient();
    try {
      await client.from('notifications').update({'is_read': true}).eq('id', id);
    } catch (e) {
      throw BackendException(
          _cloudError(e, 'Could not mark the notification as read.'));
    }
  }

  // ---------- creator analytics ----------

  Future<CreatorAnalytics> creatorAnalytics(String ownerId) async {
    await _requireEntrepreneur();
    final all = await ideas();
    final owned = all.where((i) => i.ownerId == ownerId).toList();
    if (owned.isEmpty) return const CreatorAnalytics();
    final ids = owned.map((i) => i.id).toSet();
    final reviews = <StartupReview>[];
    for (final id in ids) {
      reviews.addAll(await reviewsFor(id));
    }
    final aspects = <String, int>{};
    for (final review in reviews) {
      for (final aspect in review.strengths) {
        aspects[aspect] = (aspects[aspect] ?? 0) + 1;
      }
      for (final aspect in review.weaknesses) {
        aspects[aspect] = (aspects[aspect] ?? 0) + 1;
      }
    }
    return CreatorAnalytics(
      reviewCount: reviews.length,
      averageRating: reviews.isEmpty
          ? 0
          : reviews.fold<int>(0, (sum, r) => sum + r.rating) / reviews.length,
      averageSentiment: reviews.isEmpty
          ? 0
          : reviews.fold<double>(0, (sum, r) => sum + r.sentiment) /
              reviews.length,
      aspects: aspects,
      savedCount: owned.where((i) => i.isSaved).length,
      publishedCount: owned.length,
    );
  }

  // ---------- helpers ----------

  SupabaseClient _requireClient() {
    final client = supabase.client;
    if (client == null) {
      throw BackendException(VxConfig.configErrorMessage);
    }
    return client;
  }

  /// PostgREST filters are parsed, not SQL, but punctuation in free text can
  /// still break an `or` expression. Keep the term to letters, digits and
  /// spaces before building the filter.
  String _filterTerm(String value) => value
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
      .trim()
      .split(RegExp(r'\s+'))
      .join(' ');

  String _cloudError(Object error, String fallback) {
    final message = error.toString();
    if (message.length < 240) return '$fallback $message';
    return fallback;
  }

  static String str(Object? value, {String fallback = ''}) =>
      value is String ? value : fallback;
  static String? nullableStr(Object? value) => value is String ? value : null;
  static int intOf(Object? value) => (value as num?)?.toInt() ?? 0;
  static double dbl(Object? value) => (value as num?)?.toDouble() ?? 0;
  static List<String> listOf(Object? value) =>
      value is List ? value.whereType<String>().toList() : const [];
  static DateTime dateOf(Object? value) {
    if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
    if (value is num) return DateTime.fromMillisecondsSinceEpoch(value.toInt());
    return DateTime.now();
  }
}
