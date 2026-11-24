import 'package:venturex/logic/aspects.dart';
import 'package:venturex/logic/tfidf.dart';
import 'package:venturex/logic/types.dart';

/// Deterministic k-means over negative review sentences.
///
/// The seeds are chosen furthest-first, centroids are TF-IDF vectors, and ties
/// always resolve to the earlier document. That makes the themes stable across
/// runs and process death — important for an offline, explainable app.
class NegativeClusterer {
  NegativeClusterer._();

  static List<PainTheme> cluster(List<String> sentences, {int k = 3}) {
    final nonEmpty = sentences.where((s) => s.trim().isNotEmpty).toList();
    if (nonEmpty.isEmpty) return const [];

    final unique = <String>[];
    for (final sentence in nonEmpty) {
      if (!unique.contains(sentence)) unique.add(sentence);
    }
    final tfidf = TfidfSimilarity(unique);
    final vectors = [for (final sentence in unique) tfidf.vector(sentence)];
    final clusterCount = k < 1 ? 1 : (k > unique.length ? unique.length : k);

    final seeds = <int>[0];
    while (seeds.length < clusterCount) {
      var bestIndex = 0;
      var bestScore = 2.0;
      for (var i = 0; i < unique.length; i++) {
        if (seeds.contains(i)) continue;
        var worstSimilarity = 1.0;
        for (final seed in seeds) {
          final similarity = tfidf.similarityVectors(vectors[i], vectors[seed]);
          if (similarity < worstSimilarity) worstSimilarity = similarity;
        }
        if (worstSimilarity < bestScore) {
          bestScore = worstSimilarity;
          bestIndex = i;
        }
      }
      seeds.add(bestIndex);
    }

    var centroids = [for (final seed in seeds) Map<String, double>.from(vectors[seed])];
    var assignments = List<int>.filled(unique.length, 0);

    for (var iteration = 0; iteration < 12; iteration++) {
      assignments = [
        for (var i = 0; i < unique.length; i++)
          _closest(vectors[i], centroids),
      ];
      final next = <Map<String, double>>[];
      for (var c = 0; c < clusterCount; c++) {
        final members = [
          for (var i = 0; i < unique.length; i++)
            if (assignments[i] == c) vectors[i],
        ];
        if (members.isEmpty) {
          next.add(centroids[c]);
          continue;
        }
        final merged = <String, double>{};
        for (final member in members) {
          for (final entry in member.entries) {
            merged[entry.key] = (merged[entry.key] ?? 0) + entry.value;
          }
        }
        next.add(merged.map(
            (key, value) => MapEntry(key, value / members.length)));
      }
      centroids = next;
    }

    final counts = List<int>.filled(clusterCount, 0);
    for (final sentence in nonEmpty) {
      final index = unique.indexOf(sentence);
      counts[assignments[index < 0 ? 0 : index]]++;
    }

    final themes = <PainTheme>[];
    for (var c = 0; c < clusterCount; c++) {
      final indices = [
        for (var i = 0; i < unique.length; i++)
          if (assignments[i] == c) i,
      ];
      if (indices.isEmpty) continue;
      final keywords = _keywords(centroids[c]);
      var representativeIndex = indices.first;
      var bestSimilarity = -1.0;
      for (final index in indices) {
        final similarity =
            tfidf.similarityVectors(vectors[index], centroids[c]);
        if (similarity > bestSimilarity) {
          bestSimilarity = similarity;
          representativeIndex = index;
        }
      }
      themes.add(PainTheme(
        label: _label(keywords, unique[representativeIndex]),
        mentions: counts[c],
        share: counts[c] / nonEmpty.length,
        representative: unique[representativeIndex],
        keywords: keywords,
      ));
    }
    themes.sort((a, b) {
      final byCount = b.mentions.compareTo(a.mentions);
      return byCount != 0 ? byCount : a.label.compareTo(b.label);
    });
    return themes;
  }

  static int _closest(Map<String, double> vector, List<Map<String, double>> centroids) {
    var best = 0;
    var bestScore = -1.0;
    for (var i = 0; i < centroids.length; i++) {
      final score = _dot(vector, centroids[i]);
      if (score > bestScore) {
        bestScore = score;
        best = i;
      }
    }
    return best;
  }

  static double _dot(Map<String, double> a, Map<String, double> b) {
    if (a.isEmpty || b.isEmpty) return 0.0;
    var dot = 0.0;
    for (final entry in a.entries) {
      dot += entry.value * (b[entry.key] ?? 0.0);
    }
    return dot.clamp(0.0, 1.0).toDouble();
  }

  static List<String> _keywords(Map<String, double> centroid) {
    final entries = centroid.entries.toList()
      ..sort((a, b) {
        final byWeight = b.value.compareTo(a.value);
        return byWeight != 0 ? byWeight : a.key.compareTo(b.key);
      });
    return entries.take(4).map((entry) => entry.key).toList();
  }

  static String _label(List<String> keywords, String representative) {
    if (keywords.isEmpty) {
      final words = TfidfSimilarity.tokenize(representative);
      if (words.isEmpty) return 'General feedback';
      return _title(words.first);
    }
    final known = keywords
        .map((word) {
          for (final aspect in AspectExtractor.all) {
            if (AspectExtractor.matchesToken(aspect, word)) {
              return AspectExtractor.label(aspect);
            }
          }
          return null;
        })
        .whereType<String>()
        .toList();
    if (known.isNotEmpty) return known.first;
    return keywords.take(2).map(_title).join(' + ');
  }

  static String _title(String word) =>
      word.isEmpty ? word : word[0].toUpperCase() + word.substring(1);
}
