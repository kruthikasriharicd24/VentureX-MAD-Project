import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:venturex/core/config.dart';
import 'package:venturex/data/backend.dart';
import 'package:venturex/data/cloud_models.dart';

/// Provider-owned state for the online discovery, review and creator flows.
/// All reads/writes go through [Backend]. Supabase is authoritative: a missing
/// connection is shown as an actionable error instead of simulated success.
class DiscoveryState extends ChangeNotifier {
  DiscoveryState(this._backend) {
    _subscribeRealtime();
  }

  final Backend _backend;
  RealtimeChannel? _channel;
  StreamSubscription<AuthState>? _authSubscription;

  List<StartupIdea> ideas = const [];
  List<StartupIdea> areaIdeas = const [];
  List<StartupReview> reviews = const [];
  List<AppNotification> notifications = const [];
  List<StartupIdea> ownedIdeas = const [];
  CreatorAnalytics analytics = const CreatorAnalytics();
  List<StartupReview> myReviews = const [];

  bool loading = false;
  bool areaLoading = false;
  bool busy = false;
  String? error;
  String? areaError;
  String query = '';
  String category = 'All';
  String sort = 'recent';
  String? openIdeaId;

  bool get isCloud => _backend.isCloud;
  String get workspaceLabel => _backend.label;

  bool get isConfigured => VxConfig.isCloudConfigured;

  List<StartupIdea> get featured => [
        ...ideas.where((idea) => idea.averageRating >= 4),
        ...ideas.where((idea) => idea.averageRating < 4),
      ].take(4).toList();

  List<StartupIdea> get trending {
    final sorted = [...ideas]
      ..sort((a, b) => b.reviewCount.compareTo(a.reviewCount));
    return sorted.take(6).toList();
  }

  List<StartupIdea> get recent => ideas.take(8).toList();

  List<String> get categories {
    final values = {'All', ...ideas.map((idea) => idea.category)};
    return values.toList()..sort();
  }

  StartupIdea? get openIdea {
    if (openIdeaId == null) return null;
    for (final idea in ideas) {
      if (idea.id == openIdeaId) return idea;
    }
    return null;
  }

  Future<void> load() async {
    loading = true;
    error = null;
    ideas = const [];
    notifyListeners();
    if (!isCloud) {
      error = VxConfig.configErrorMessage;
      loading = false;
      notifyListeners();
      return;
    }
    try {
      ideas =
          await _backend.ideas(query: query, category: category, sort: sort);
    } catch (e) {
      error = e.toString();
      ideas = const [];
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> setQuery(String value) async {
    query = value;
    await load();
  }

  Future<void> setCategory(String value) async {
    category = value;
    await load();
  }

  Future<void> setSort(String value) async {
    sort = value;
    await load();
  }

  Future<void> loadAreaEvidence() async {
    areaLoading = true;
    areaError = null;
    notifyListeners();
    if (!isCloud) {
      areaError = VxConfig.configErrorMessage;
      areaLoading = false;
      notifyListeners();
      return;
    }
    try {
      areaIdeas =
          await _backend.ideas(category: 'All', query: '', sort: 'recent');
    } catch (e) {
      areaError = e.toString();
      areaIdeas = const [];
    } finally {
      areaLoading = false;
      notifyListeners();
    }
  }

  Future<void> open(String id) async {
    openIdeaId = id;
    error = null;
    reviews = const [];
    loading = true;
    notifyListeners();
    if (!isCloud) {
      error = VxConfig.configErrorMessage;
      loading = false;
      notifyListeners();
      return;
    }
    try {
      final idea = await _backend.idea(id);
      reviews = idea == null ? const [] : await _backend.reviewsFor(id);
    } catch (e) {
      error = e.toString();
      reviews = const [];
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<bool> toggleSave(String id) async {
    try {
      await _backend.toggleSave(id);
      ideas = [
        for (final idea in ideas)
          if (idea.id == id) idea.copyWith(isSaved: !idea.isSaved) else idea,
      ];
      areaIdeas = [
        for (final idea in areaIdeas)
          if (idea.id == id) idea.copyWith(isSaved: !idea.isSaved) else idea,
      ];
      notifyListeners();
      return true;
    } catch (e) {
      error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> publish({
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
    busy = true;
    error = null;
    notifyListeners();
    try {
      final created = await _backend.publishIdea(
        title: title,
        tagline: tagline,
        description: description,
        category: category,
        problem: problem,
        solution: solution,
        targetAudience: targetAudience,
        features: features,
        imageUrl: imageUrl,
        country: country,
        stateRegion: stateRegion,
        city: city,
      );
      await load();
      openIdeaId = created.id;
      return true;
    } catch (e) {
      error = e.toString();
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> loadOwnedIdeas() async {
    if (!isCloud) return;
    try {
      ownedIdeas = await _backend.ownedIdeas();
      notifyListeners();
    } catch (e) {
      error = e.toString();
      notifyListeners();
    }
  }

  Future<bool> saveIdea({
    String? ideaId,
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
    busy = true;
    error = null;
    notifyListeners();
    try {
      final saved = await _backend.saveIdea(
        ideaId: ideaId,
        title: title,
        tagline: tagline,
        description: description,
        category: category,
        problem: problem,
        solution: solution,
        targetAudience: targetAudience,
        features: features,
        imageUrl: imageUrl,
        country: country,
        stateRegion: stateRegion,
        city: city,
        published: published,
      );
      await loadOwnedIdeas();
      if (published) await load();
      openIdeaId = saved.id;
      return true;
    } catch (e) {
      error = e.toString();
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<bool> review({
    required String ideaId,
    required int rating,
    required String title,
    required String body,
    List<String> strengths = const [],
    List<String> weaknesses = const [],
    String suggestion = '',
  }) async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      await _backend.submitReview(
        ideaId: ideaId,
        rating: rating,
        title: title,
        body: body,
        strengths: strengths,
        weaknesses: weaknesses,
        suggestion: suggestion,
      );
      await open(ideaId);
      await load();
      return true;
    } catch (e) {
      error = e.toString();
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<bool> deleteIdea(String id) async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      await _backend.deleteIdea(id);
      ideas = [
        for (final idea in ideas)
          if (idea.id != id) idea
      ];
      return true;
    } catch (e) {
      error = e.toString();
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> loadNotifications() async {
    error = null;
    try {
      notifications = await _backend.notifications();
      notifyListeners();
    } catch (e) {
      error = e.toString();
      notifyListeners();
    }
  }

  Future<void> readNotification(String id) async {
    await _backend.markNotificationRead(id);
    notifications = [
      for (final item in notifications)
        if (item.id == id) item.copyWith(isRead: true) else item,
    ];
    notifyListeners();
  }

  Future<void> loadAnalytics(String ownerId) async {
    try {
      analytics = await _backend.creatorAnalytics(ownerId);
      notifyListeners();
    } catch (e) {
      error = e.toString();
      notifyListeners();
    }
  }

  Future<void> loadMyReviews() async {
    if (!isCloud) {
      error = VxConfig.configErrorMessage;
      myReviews = const [];
      notifyListeners();
      return;
    }
    try {
      myReviews = await _backend.myReviews();
      notifyListeners();
    } catch (e) {
      error = e.toString();
      myReviews = const [];
      notifyListeners();
    }
  }

  void _subscribeRealtime() {
    if (!_backend.isCloud) return;
    final client = _backend.supabase.client;
    if (client == null) return;

    // The channel's RLS identity is fixed at subscribe time. Re-subscribe when
    // the signed-in user changes so private rows follow the new identity.
    _authSubscription ??= client.auth.onAuthStateChange.listen((authState) {
      if (authState.event != AuthChangeEvent.signedIn &&
          authState.event != AuthChangeEvent.signedOut) {
        return;
      }
      _channel?.unsubscribe();
      _channel = null;
      if (authState.event == AuthChangeEvent.signedIn) _subscribeRealtime();
      unawaited(load());
      unawaited(loadNotifications());
    });
    if (client.auth.currentUser == null || _channel != null) return;

    _channel = client.channel('venturex-workspace');
    for (final table in const [
      'startup_ideas',
      'reviews',
      'saved_ideas',
      'notifications',
    ]) {
      _channel!.onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: table,
        callback: (_) {
          if (table == 'notifications') {
            loadNotifications();
            return;
          }
          load();
          loadAreaEvidence();
          final id = openIdeaId;
          if (id != null) open(id);
        },
      );
    }
    _channel!.subscribe();
  }

  @override
  void dispose() {
    _channel?.unsubscribe();
    _authSubscription?.cancel();
    super.dispose();
  }
}
