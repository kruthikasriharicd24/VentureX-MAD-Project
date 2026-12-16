/// Cloud-facing read models. They are intentionally independent of SQLite rows
/// so the same widgets can render Supabase data and the labelled synthetic
/// benchmark without conditional UI code.
class StartupIdea {
  final String id;
  final String title;
  final String tagline;
  final String description;
  final String category;
  final String problem;
  final String solution;
  final String targetAudience;
  final List<String> features;
  final String? imageUrl;
  final String ownerId;
  final String ownerName;
  final double averageRating;
  final int reviewCount;
  final double sentiment;
  final DateTime publishedAt;
  final bool isSaved;
  final String country;
  final String stateRegion;
  final String city;
  final String status;
  final bool isSynthetic;

  const StartupIdea({
    required this.id,
    required this.title,
    required this.tagline,
    required this.description,
    required this.category,
    required this.problem,
    required this.solution,
    required this.targetAudience,
    this.features = const [],
    this.imageUrl,
    required this.ownerId,
    required this.ownerName,
    this.averageRating = 0,
    this.reviewCount = 0,
    this.sentiment = 0,
    required this.publishedAt,
    this.isSaved = false,
    this.country = '',
    this.stateRegion = '',
    this.city = '',
    this.status = 'published',
    this.isSynthetic = false,
  });

  StartupIdea copyWith({
    bool? isSaved,
    double? averageRating,
    int? reviewCount,
    double? sentiment,
  }) =>
      StartupIdea(
        id: id,
        title: title,
        tagline: tagline,
        description: description,
        category: category,
        problem: problem,
        solution: solution,
        targetAudience: targetAudience,
        features: features,
        imageUrl: imageUrl,
        ownerId: ownerId,
        ownerName: ownerName,
        averageRating: averageRating ?? this.averageRating,
        reviewCount: reviewCount ?? this.reviewCount,
        sentiment: sentiment ?? this.sentiment,
        publishedAt: publishedAt,
        isSaved: isSaved ?? this.isSaved,
        country: country,
        stateRegion: stateRegion,
        city: city,
        status: status,
        isSynthetic: isSynthetic,
      );
}

class EvaluationEvidence {
  const EvaluationEvidence({
    required this.ideas,
    required this.reviews,
  });

  final List<StartupIdea> ideas;
  final List<StartupReview> reviews;
}

class StartupReview {
  final String id;
  final String ideaId;
  final String authorId;
  final String authorName;
  final int rating;
  final String title;
  final String body;
  final List<String> strengths;
  final List<String> weaknesses;
  final String suggestion;
  final double sentiment;
  final DateTime createdAt;

  /// Seeded demonstration feedback is labelled in the UI.
  final bool isSynthetic;

  const StartupReview({
    required this.id,
    required this.ideaId,
    required this.authorId,
    required this.authorName,
    required this.rating,
    required this.title,
    required this.body,
    this.strengths = const [],
    this.weaknesses = const [],
    this.suggestion = '',
    this.sentiment = 0,
    required this.createdAt,
    this.isSynthetic = false,
  });
}

class AppNotification {
  final String id;
  final String title;
  final String body;
  final String type;
  final bool isRead;
  final DateTime createdAt;
  final String? ideaId;

  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.isRead,
    required this.createdAt,
    this.ideaId,
  });

  AppNotification copyWith({bool? isRead}) => AppNotification(
        id: id,
        title: title,
        body: body,
        type: type,
        isRead: isRead ?? this.isRead,
        createdAt: createdAt,
        ideaId: ideaId,
      );
}

class CreatorAnalytics {
  final int reviewCount;
  final double averageRating;
  final double averageSentiment;
  final Map<String, int> aspects;
  final int savedCount;
  final int publishedCount;

  const CreatorAnalytics({
    this.reviewCount = 0,
    this.averageRating = 0,
    this.averageSentiment = 0,
    this.aspects = const {},
    this.savedCount = 0,
    this.publishedCount = 0,
  });
}

/// Public profile row from `public.profiles`.
///
/// The table is created by the `handle_new_user` trigger, so a row exists for
/// every Supabase account. The client only ever reads and updates its own row;
/// RLS enforces that on the server.
class CloudProfile {
  final String id;
  final String displayName;
  final String? avatarUrl;
  final String bio;
  final String role;
  final String country;
  final String stateRegion;
  final String city;
  final String phone;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const CloudProfile({
    required this.id,
    required this.displayName,
    this.avatarUrl,
    this.bio = '',
    this.role = 'entrepreneur',
    this.country = '',
    this.stateRegion = '',
    this.city = '',
    this.phone = '',
    this.createdAt,
    this.updatedAt,
  });

  bool get isEntrepreneur => role == 'entrepreneur';
  bool get isReviewer => role == 'reviewer';
  String get locationLabel =>
      [city, stateRegion, country].where((p) => p.trim().isNotEmpty).join(', ');
}
