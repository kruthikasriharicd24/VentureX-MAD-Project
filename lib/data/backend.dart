import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:storage_client/storage_client.dart';

import 'package:venturex/core/settings_store.dart';
import 'package:venturex/core/supabase_service.dart';
import 'package:venturex/data/cloud_models.dart';
import 'package:venturex/data/repository.dart';
import 'package:venturex/logic/sentiment.dart';

enum BackendMode { cloud, demo }

class BackendException implements Exception {
  const BackendException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// One gateway for discovery, publishing, reviews, saved ideas and analytics.
///
/// With credentials it reads and writes Supabase. Without credentials it uses
/// the preserved local workspace and labels itself `demo` everywhere so no
/// local write is ever presented as a successful cloud write.
class Backend {
  Backend({
    required this.repository,
    required this.supabase,
    required this.settings,
  });

  final AppRepository repository;
  final SupabaseService supabase;
  final SettingsStore settings;

  BackendMode get mode =>
      supabase.isReady ? BackendMode.cloud : BackendMode.demo;
  bool get isCloud => mode == BackendMode.cloud;

  String get label =>
      isCloud ? 'Supabase cloud workspace' : 'Local demo workspace';

  // ---------- ideas ----------

  Future<List<StartupIdea>> ideas({
    String query = '',
    String category = 'All',
    String sort = 'recent',
  }) async {
    if (isCloud) return _cloudIdeas(query: query, category: category, sort: sort);
    return _demoIdeas(query: query, category: category, sort: sort);
  }

  Future<StartupIdea?> idea(String id) async {
    final all = await ideas();
    for (final item in all) {
      if (item.id == id) return item;
    }
    return null;
  }

  Future<List<StartupIdea>> _demoIdeas({
    required String query,
    required String category,
    required String sort,
  }) async {
    final needle = query.trim().toLowerCase();
    final reviews = repository.reviews.value;
    final saved = settings.watchlist.value.toSet();
    final items = <StartupIdea>[];
    for (final c in repository.companies.value) {
      if (category != 'All' &&
          c.category.toLowerCase() != category.toLowerCase()) {
        continue;
      }
      if (needle.isNotEmpty &&
          !c.name.toLowerCase().contains(needle) &&
          !c.description.toLowerCase().contains(needle) &&
          !c.category.toLowerCase().contains(needle)) {
        continue;
      }
      final ownReviews = reviews.where((r) => r.companyId == c.id).toList();
      final rating = ownReviews.isEmpty
          ? 0.0
          : ownReviews.fold<int>(0, (sum, r) => sum + r.rating) /
              ownReviews.length;
      final sentiment = ownReviews.isEmpty
          ? 0.0
          : ownReviews.fold<double>(0, (sum, r) => sum + r.sentimentScore) /
              ownReviews.length;
      items.add(StartupIdea(
        id: 'demo-${c.id}',
        title: c.name,
        tagline: c.description.length > 90
            ? '${c.description.substring(0, 90).trimRight()}…'
            : c.description,
        description: c.description,
        category: c.category,
        problem: _section(c.description, 'Problem'),
        solution: _section(c.description, 'Solution'),
        targetAudience: _section(c.description, 'Audience'),
        features: _features(c.description),
        imageUrl: null,
        ownerId: 'demo-${c.createdBy ?? 1}',
        ownerName: _ownerName(c.createdBy),
        averageRating: rating,
        reviewCount: ownReviews.length,
        sentiment: sentiment,
        publishedAt: DateTime.fromMillisecondsSinceEpoch(c.createdAt),
        isSaved: saved.contains(c.id),
      ));
    }
    return _sortIdeas(items, sort);
  }

  List<StartupIdea> _sortIdeas(List<StartupIdea> items, String sort) {
    final sorted = [...items];
    switch (sort) {
      case 'rating':
        sorted.sort((a, b) => b.averageRating.compareTo(a.averageRating));
      case 'discussed':
        sorted.sort((a, b) => b.reviewCount.compareTo(a.reviewCount));
      case 'title':
        sorted.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
      default:
        sorted.sort((a, b) => b.publishedAt.compareTo(a.publishedAt));
    }
    return sorted;
  }

  String _section(String description, String label) {
    final marker = '$label:';
    final start = description.indexOf(marker);
    if (start < 0) return '';
    final rest = description.substring(start + marker.length);
    final end = rest.indexOf('\n');
    return (end < 0 ? rest : rest.substring(0, end)).trim();
  }

  List<String> _features(String description) => description
      .split(RegExp(r'\r?\n'))
      .where((line) => line.trim().startsWith('- '))
      .map((line) => line.trim().substring(2))
      .toList();

  String _ownerName(int? ownerId) =>
      ownerId == null ? 'VentureX community' : 'Founder #$ownerId';

  Future<List<StartupIdea>> _cloudIdeas({
    required String query,
    required String category,
    required String sort,
  }) async {
    final client = supabase.client!;
    var request = client
        .from('startup_ideas')
        .select()
        .eq('status', 'published');
    if (category != 'All') request = request.eq('category', category);
    final needle = _filterTerm(query);
    if (needle.isNotEmpty) {
      request = request.or(
        'title.ilike.%$needle%,tagline.ilike.%$needle%,description.ilike.%$needle%',
      );
    }
    final rows = await request.order('created_at', ascending: false);
    final reviews = await _cloudReviewRows();
    final saved = (await savedIds()).toList();
    final profiles = await _cloudProfileNames();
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
      );
    }).toList();
    return _sortIdeas(items, sort);
  }

  Future<List<Map<String, dynamic>>> _cloudReviewRows() async {
    final rows =
        await supabase.client!.from('reviews').select().order('created_at');
    return rows.map((r) => Map<String, dynamic>.from(r)).toList();
  }

  Future<Map<String, String>> _cloudProfileNames() async {
    final rows = await supabase.client!.from('profiles').select('id,display_name');
    return {
      for (final row in rows)
        str(row['id']): str(row['display_name'], fallback: 'Founder'),
    };
  }

  // ---------- reviews ----------

  Future<List<StartupReview>> reviewsFor(String ideaId) async {
    if (isCloud) {
      final rows = await _cloudReviewRows();
      final names = await _cloudProfileNames();
      return rows
          .where((r) => str(r['idea_id']) == ideaId)
          .map((r) => StartupReview(
                id: str(r['id']),
                ideaId: ideaId,
                authorId: str(r['reviewer_id']),
                authorName: names[str(r['reviewer_id'])] ?? 'Founder',
                rating: intOf(r['rating']),
                title: str(r['title']),
                body: str(r['body']),
                strengths: listOf(r['strengths']),
                weaknesses: listOf(r['weaknesses']),
                suggestion: str(r['suggestion']),
                sentiment: dbl(r['sentiment_score']),
                createdAt: dateOf(r['created_at']),
              ))
          .toList();
    }
    final numericId = int.tryParse(ideaId.replaceFirst('demo-', ''));
    if (numericId == null) return const [];
    final names = <int, String>{};
    for (final review in repository.reviews.value) {
      names[review.userId] = 'Member #${review.userId}';
    }
    return repository.reviews.value
        .where((r) => r.companyId == numericId)
        .map((r) => StartupReview(
              id: 'demo-${r.id}',
              ideaId: ideaId,
              authorId: 'demo-${r.userId}',
              authorName: names[r.userId] ?? 'Member',
              rating: r.rating,
              title: r.title,
              body: r.text,
              sentiment: r.sentimentScore,
              createdAt: DateTime.fromMillisecondsSinceEpoch(r.createdAt),
            ))
        .toList();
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
    final text = StringBuffer(body);
    if (strengths.isNotEmpty) text.write('\n\nStrengths: ${strengths.join(', ')}');
    if (weaknesses.isNotEmpty) {
      text.write('\n\nWeaknesses: ${weaknesses.join(', ')}');
    }
    if (suggestion.trim().isNotEmpty) {
      text.write('\n\nSuggestion: ${suggestion.trim()}');
    }
    if (isCloud) {
      final user = supabase.client!.auth.currentUser;
      if (user == null) throw const BackendException('Sign in to review an idea.');
      try {
        await supabase.client!.from('reviews').insert({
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
      return;
    }
    final user = await repository.currentUser;
    final numericId = int.tryParse(ideaId.replaceFirst('demo-', ''));
    final companyId = int.tryParse(ideaId.replaceFirst('demo-', ''));
    if (user == null || numericId == null || companyId == null) {
      throw const BackendException('Sign in to review an idea.');
    }
    final aspects = <String>{...strengths, ...weaknesses}.toList();
    final result = await repository.saveReview(
      user, 0, companyId, rating, title, text.toString(), aspects,
    );
    if (!result.isOk) throw BackendException(result.error ?? 'Could not save review');
  }

  // ---------- publishing ----------

  /// Uploads an image into the authenticated user's Storage folder and returns
  /// its public URL. Demo mode reports the limitation instead of faking a URL.
  Future<String> uploadIdeaImage(File file) async {
    if (!isCloud) {
      throw const BackendException(
        'Image upload requires a connected Supabase workspace.',
      );
    }
    final user = supabase.client!.auth.currentUser;
    if (user == null) throw const BackendException('Sign in to upload an image.');
    try {
      final name = '${DateTime.now().microsecondsSinceEpoch}${p.extension(file.path)}';
      final path = '${user.id}/$name';
      await supabase.client!.storage
          .from('idea-images')
          .upload(path, file, fileOptions: const FileOptions(upsert: false));
      return supabase.client!.storage.from('idea-images').getPublicUrl(path);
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
  }) async {
    if (isCloud) {
      final user = supabase.client!.auth.currentUser;
      if (user == null) throw const BackendException('Sign in to publish an idea.');
      try {
        final rows = await supabase.client!.from('startup_ideas').insert({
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
        );
      } catch (e) {
        throw BackendException(_cloudError(e, 'Could not publish your idea.'));
      }
    }
    final user = await repository.currentUser;
    if (user == null) throw const BackendException('Sign in to publish an idea.');
    final buffer = StringBuffer(description);
    if (problem.trim().isNotEmpty) buffer.write('\n\nProblem: ${problem.trim()}');
    if (solution.trim().isNotEmpty) buffer.write('\n\nSolution: ${solution.trim()}');
    if (targetAudience.trim().isNotEmpty) {
      buffer.write('\n\nAudience: ${targetAudience.trim()}');
    }
    for (final feature in features) {
      buffer.write('\n- $feature');
    }
    final result = await repository.addCompany(
      user, title, category, buffer.toString(), '',
    );
    if (!result.isOk) {
      throw BackendException(result.error ?? 'Could not publish your idea.');
    }
    return StartupIdea(
      id: 'demo-${result.value!.id}',
      title: result.value!.name,
      tagline: tagline,
      description: result.value!.description,
      category: result.value!.category,
      problem: problem,
      solution: solution,
      targetAudience: targetAudience,
      features: features,
      ownerId: 'demo-${user.id}',
      ownerName: user.displayName,
      publishedAt: DateTime.now(),
    );
  }

  Future<void> deleteIdea(String id) async {
    if (!isCloud) {
      throw const BackendException(
        'Ideas in the demo workspace cannot be deleted from the cloud.',
      );
    }
    try {
      await supabase.client!.from('startup_ideas').delete().eq('id', id);
    } catch (e) {
      throw BackendException(_cloudError(e, 'Could not delete this idea.'));
    }
  }

  // ---------- saved ideas ----------

  Future<Set<String>> savedIds() async {
    if (!isCloud) {
      return settings.watchlist.value.map((id) => 'demo-$id').toSet();
    }
    final user = supabase.client!.auth.currentUser;
    if (user == null) return <String>{};
    final rows = await supabase.client!
        .from('saved_ideas')
        .select('idea_id')
        .eq('user_id', user.id);
    return rows.map((r) => str(r['idea_id'])).toSet();
  }

  Future<void> toggleSave(String ideaId) async {
    if (!isCloud) {
      final id = int.tryParse(ideaId.replaceFirst('demo-', ''));
      if (id == null) throw const BackendException('Idea not found.');
      await settings.toggleWatchlist(id);
      return;
    }
    final user = supabase.client!.auth.currentUser;
    if (user == null) throw const BackendException('Sign in to save an idea.');
    final query = supabase.client!
        .from('saved_ideas')
        .delete()
        .eq('user_id', user.id)
        .eq('idea_id', ideaId);
    final removed = await query.select();
    if (removed.isEmpty) {
      await supabase.client!.from('saved_ideas').insert({
        'user_id': user.id,
        'idea_id': ideaId,
      });
    }
  }

  // ---------- notifications ----------

  Future<List<AppNotification>> notifications() async {
    if (!isCloud) {
      // The local demo workspace has no server to emit notifications.
      return const [];
    }
    final user = supabase.client!.auth.currentUser;
    if (user == null) return const [];
    final rows = await supabase.client!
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
  }

  Future<void> markNotificationRead(String id) async {
    if (!isCloud) return;
    await supabase.client!
        .from('notifications')
        .update({'is_read': true})
        .eq('id', id);
  }

  // ---------- creator analytics ----------

  Future<CreatorAnalytics> creatorAnalytics(String ownerId) async {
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
  static List<String> listOf(Object? value) => value is List
      ? value.whereType<String>().toList()
      : const [];
  static DateTime dateOf(Object? value) {
    if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
    if (value is num) return DateTime.fromMillisecondsSinceEpoch(value.toInt());
    return DateTime.now();
  }
}
