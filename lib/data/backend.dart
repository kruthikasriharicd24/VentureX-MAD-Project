import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:storage_client/storage_client.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

import 'package:venturex/core/config.dart';
import 'package:venturex/core/settings_store.dart';
import 'package:venturex/core/supabase_service.dart';
import 'package:venturex/data/cloud_models.dart';
import 'package:venturex/data/repository.dart';
import 'package:venturex/logic/sentiment.dart';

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
    var request =
        client.from('startup_ideas').select().eq('status', 'published');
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
    var request = supabase.client!.from('reviews').select();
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
      );
    } catch (e) {
      throw BackendException(_cloudError(e, 'Could not publish your idea.'));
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
