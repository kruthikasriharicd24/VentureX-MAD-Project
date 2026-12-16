import 'package:venturex/data/cloud_models.dart';

/// Normalized geographic area derived from published startup ideas.
///
/// The values are evidence from the current Supabase workspace, not invented
/// market statistics. Competition is the number of published startups in the
/// area; demand is represented by the review volume collected by those ideas.
/// A missing metric is stored as `null` so the UI can show "unavailable"
/// rather than a misleading zero.
class GeographicArea {
  GeographicArea({
    required this.key,
    required this.country,
    required this.stateRegion,
    required this.city,
    required this.ideaCount,
    required this.reviewCount,
    required this.savedCount,
    required this.averageRating,
    required this.averageSentiment,
    required this.categoryCounts,
  });

  final String key;
  final String country;
  final String stateRegion;
  final String city;
  final int ideaCount;
  final int reviewCount;
  final int savedCount;
  final double? averageRating;
  final double? averageSentiment;
  final Map<String, int> categoryCounts;

  bool get hasReviews => reviewCount > 0;
  bool get hasLocation => country.isNotEmpty || stateRegion.isNotEmpty;

  String get label {
    final parts = [
      city,
      stateRegion,
      country,
    ].where((part) => part.trim().isNotEmpty).toList();
    return parts.isEmpty ? 'Location not provided' : parts.join(', ');
  }

  String get shortLabel {
    if (city.isNotEmpty) return city;
    if (stateRegion.isNotEmpty) return stateRegion;
    if (country.isNotEmpty) return country;
    return 'Location not provided';
  }

  String? get topCategory {
    if (categoryCounts.isEmpty) return null;
    final sorted = categoryCounts.entries.toList()
      ..sort((a, b) {
        final byCount = b.value.compareTo(a.value);
        return byCount == 0 ? a.key.compareTo(b.key) : byCount;
      });
    return sorted.first.key;
  }

  /// Stable normalized key for spelling/capitalization variants.
  static String normalize(String value) => value
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'\s+'), ' ')
      .replaceAll(RegExp(r'[.,]'), '');

  static String display(String value) {
    final clean = value.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (clean.isEmpty) return '';
    return clean
        .split(' ')
        .map((word) => word.isEmpty
            ? word
            : '${word[0].toUpperCase()}${word.substring(1)}')
        .join(' ');
  }
}

class AreaAnalysis {
  const AreaAnalysis({required this.areas, required this.countries});

  final List<GeographicArea> areas;
  final List<String> countries;

  bool get isEmpty => areas.isEmpty;

  static AreaAnalysis fromIdeas(List<StartupIdea> ideas) {
    final buckets = <String, _AreaBucket>{};
    for (final idea in ideas) {
      final country = GeographicArea.normalize(idea.country);
      final state = GeographicArea.normalize(idea.stateRegion);
      final city = GeographicArea.normalize(idea.city);
      final key = [country, state, city].join('|');
      final bucket = buckets.putIfAbsent(
        key,
        () => _AreaBucket(
          country: GeographicArea.display(idea.country),
          stateRegion: GeographicArea.display(idea.stateRegion),
          city: GeographicArea.display(idea.city),
        ),
      );
      bucket.ideaCount += 1;
      bucket.reviewCount += idea.reviewCount;
      bucket.ratingWeighted += idea.averageRating * idea.reviewCount;
      bucket.sentimentWeighted += idea.sentiment * idea.reviewCount;
      if (idea.isSaved) bucket.savedCount += 1;
      bucket.categoryCounts.update(
        idea.category,
        (value) => value + 1,
        ifAbsent: () => 1,
      );
    }
    final areas = buckets.entries.map((entry) {
      final bucket = entry.value;
      return GeographicArea(
        key: entry.key,
        country: bucket.country,
        stateRegion: bucket.stateRegion,
        city: bucket.city,
        ideaCount: bucket.ideaCount,
        reviewCount: bucket.reviewCount,
        savedCount: bucket.savedCount,
        averageRating: bucket.reviewCount == 0
            ? null
            : bucket.ratingWeighted / bucket.reviewCount,
        averageSentiment: bucket.reviewCount == 0
            ? null
            : bucket.sentimentWeighted / bucket.reviewCount,
        categoryCounts: Map.unmodifiable(bucket.categoryCounts),
      );
    }).toList()
      ..sort((a, b) {
        final byIdeas = b.ideaCount.compareTo(a.ideaCount);
        return byIdeas == 0 ? a.label.compareTo(b.label) : byIdeas;
      });
    final countries = areas
        .map((area) => area.country)
        .where((country) => country.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
    return AreaAnalysis(areas: areas, countries: countries);
  }
}

class AreaComparison {
  const AreaComparison(this.first, this.second);

  final GeographicArea first;
  final GeographicArea second;

  int get ideaDifference => first.ideaCount - second.ideaCount;
  int get reviewDifference => first.reviewCount - second.reviewCount;

  double? get ratingDifference {
    final a = first.averageRating;
    final b = second.averageRating;
    if (a == null || b == null) return null;
    return a - b;
  }

  double? get sentimentDifference {
    final a = first.averageSentiment;
    final b = second.averageSentiment;
    if (a == null || b == null) return null;
    return a - b;
  }

  /// A transparent, evidence-based recommendation. It does not claim to
  /// measure real-world market size.
  String get evidenceNote {
    if (first.reviewCount == 0 && second.reviewCount == 0) {
      return 'Neither area has reviews yet, so demand and rating comparisons are unavailable.';
    }
    if (first.reviewCount == 0) {
      return '${second.shortLabel} has review evidence; ${first.shortLabel} does not.';
    }
    if (second.reviewCount == 0) {
      return '${first.shortLabel} has review evidence; ${second.shortLabel} does not.';
    }
    final leader = reviewDifference >= 0 ? first : second;
    return '${leader.shortLabel} has the larger review sample. Treat this as a demand proxy, not a market-size estimate.';
  }
}

class _AreaBucket {
  _AreaBucket({
    required this.country,
    required this.stateRegion,
    required this.city,
  });

  final String country;
  final String stateRegion;
  final String city;
  int ideaCount = 0;
  int reviewCount = 0;
  int savedCount = 0;
  double ratingWeighted = 0;
  double sentimentWeighted = 0;
  final Map<String, int> categoryCounts = {};
}
