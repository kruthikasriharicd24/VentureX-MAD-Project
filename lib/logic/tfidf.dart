import 'dart:math' as math;

/// A ranked document with both classical similarity signals and the terms that
/// explain why it matched. Used by the pivot recommender's "why this matched"
/// cards; no ML model or network call is involved.
class RankedDocument {
  const RankedDocument({
    required this.index,
    required this.document,
    required this.tfidf,
    required this.bm25,
    required this.hybrid,
    required this.matchedTerms,
  });

  final int index;
  final String document;
  final double tfidf;
  final double bm25;
  final double hybrid;
  final List<String> matchedTerms;

  String get why => matchedTerms.isEmpty
      ? 'no shared terms'
      : 'matched: ${matchedTerms.join(', ')}';
}

/// From-scratch TF-IDF + BM25 vector space with a light stemmer and cosine similarity.
class TfidfSimilarity {
  TfidfSimilarity(List<String> corpus) {
    final docs = corpus.map(tokenize).toList();
    _docTokens = docs;
    _documentCount = docs.length;
    _docLengths = docs.map((doc) => doc.length).toList();
    _avgDocLength = docs.isEmpty
        ? 0.0
        : _docLengths.reduce((a, b) => a + b) / docs.length;
    final df = <String, int>{};
    for (final doc in docs) {
      for (final term in doc.toSet()) {
        df[term] = (df[term] ?? 0) + 1;
      }
    }
    _idf = {
      for (final entry in df.entries)
        entry.key: math.log(1 + _documentCount / (1 + entry.value))
    };
    _bm25Idf = {
      for (final entry in df.entries)
        entry.key: math.log(
            1 + (_documentCount - entry.value + 0.5) / (entry.value + 0.5))
    };
    final defaultIdf = math.log(1 + _documentCount / 2.0);
    _defaultIdf = defaultIdf.isFinite ? defaultIdf : 1.0;
    final defaultBm25Idf =
        math.log(1 + (_documentCount + 0.5) / 0.5);
    _defaultBm25Idf = defaultBm25Idf.isFinite ? defaultBm25Idf : 1.0;
  }

  late final List<List<String>> _docTokens;
  late final List<int> _docLengths;
  late final double _avgDocLength;
  late final int _documentCount;
  late final Map<String, double> _idf;
  late final Map<String, double> _bm25Idf;
  late final double _defaultIdf;
  late final double _defaultBm25Idf;

  static const double k1 = 1.5;
  static const double b = 0.75;

  static final RegExp _tokenRegex = RegExp(r'[a-z]+');

  static const Set<String> stopWords = {
    'the', 'a', 'an', 'and', 'or', 'but', 'if', 'of', 'to', 'in', 'on', 'for',
    'with', 'at', 'by', 'from', 'is', 'are', 'was', 'were', 'be', 'been', 'it',
    'its', 'this', 'that', 'these', 'those', 'i', 'me', 'my', 'we', 'our', 'you',
    'your', 'they', 'their', 'he', 'she', 'his', 'her', 'as', 'so', 'than',
    'then', 'very', 'really', 'just', 'not', 'no', 'do', 'does', 'did', 'have',
    'has', 'had', 'can', 'could', 'would', 'should', 'will', 'about', 'into',
    'out', 'up', 'down', 'more', 'most', 'some', 'any', 'all', 'get', 'got',
    'one', 'two', 'also', 'when', 'what', 'which', 'who', 'how', 'there'
  };

  static List<String> tokenize(String text) => _tokenRegex
      .allMatches(text.toLowerCase())
      .map((m) => stem(m.group(0)!))
      .where((token) => token.length >= 2 && !stopWords.contains(token))
      .toList();

  static String stem(String word) {
    if (word.length > 5 && word.endsWith('ings')) return word.substring(0, word.length - 4);
    if (word.length > 5 && word.endsWith('ing')) return word.substring(0, word.length - 3);
    if (word.length > 4 && word.endsWith('edly')) return word.substring(0, word.length - 4);
    if (word.length > 4 && word.endsWith('ed')) return word.substring(0, word.length - 2);
    if (word.length > 4 && word.endsWith('ies')) return '${word.substring(0, word.length - 3)}y';
    if (word.length > 4 && word.endsWith('es')) return word.substring(0, word.length - 2);
    if (word.length > 3 && word.endsWith('s')) return word.substring(0, word.length - 1);
    if (word.length > 4 && word.endsWith('ly')) return word.substring(0, word.length - 2);
    return word;
  }

  Map<String, double> vector(String text) => _vectorFromTokens(tokenize(text));

  Map<String, double> _vectorFromTokens(List<String> tokens) {
    if (tokens.isEmpty) return {};
    final counts = <String, int>{};
    for (final token in tokens) {
      counts[token] = (counts[token] ?? 0) + 1;
    }
    final max = counts.values.reduce((a, b) => a > b ? a : b);
    final raw = <String, double>{};
    for (final entry in counts.entries) {
      raw[entry.key] = (entry.value / max) * (_idf[entry.key] ?? _defaultIdf);
    }
    var normSquared = 0.0;
    for (final value in raw.values) {
      normSquared += value * value;
    }
    if (normSquared == 0) return {};
    final norm = math.sqrt(normSquared);
    return raw.map((key, value) => MapEntry(key, value / norm));
  }

  double similarity(String a, String b) => similarityVectors(vector(a), vector(b));

  double similarityVectors(Map<String, double> a, Map<String, double> b) {
    if (a.isEmpty || b.isEmpty) return 0.0;
    var dot = 0.0;
    for (final entry in a.entries) {
      dot += entry.value * (b[entry.key] ?? 0.0);
    }
    return dot.clamp(0.0, 1.0).toDouble();
  }

  /// Okapi BM25 for a query against any document (usually one from the corpus).
  double bm25(String query, String document) =>
      _bm25Tokens(tokenize(query), tokenize(document));

  double _bm25Tokens(List<String> queryTokens, List<String> docTokens) {
    if (queryTokens.isEmpty || docTokens.isEmpty || _avgDocLength <= 0) return 0.0;
    final counts = <String, int>{};
    for (final token in docTokens) {
      counts[token] = (counts[token] ?? 0) + 1;
    }
    var score = 0.0;
    for (final token in queryTokens.toSet()) {
      final tf = counts[token] ?? 0;
      if (tf == 0) continue;
      final idf = _bm25Idf[token] ?? _defaultBm25Idf;
      final denominator =
          tf + k1 * (1 - b + b * docTokens.length / _avgDocLength);
      score += idf * (tf * (k1 + 1)) / denominator;
    }
    return score;
  }

  /// Deterministic hybrid ranking: cosine TF-IDF blended with max-normalised BM25.
  List<RankedDocument> rank(
    String query, {
    int limit = 5,
    double tfidfWeight = 0.5,
  }) {
    if (_documentCount == 0) return const [];
    final queryTokens = tokenize(query);
    if (queryTokens.isEmpty) return const [];
    final bm25Scores = [
      for (var i = 0; i < _documentCount; i++)
        _bm25Tokens(queryTokens, _docTokens[i]),
    ];
    final maxBm25 = bm25Scores.isEmpty
        ? 0.0
        : bm25Scores.reduce((a, b) => a > b ? a : b);
    final queryVector = _vectorFromTokens(queryTokens);
    final results = <RankedDocument>[];
    for (var i = 0; i < _documentCount; i++) {
      final docVector = _vectorFromTokens(_docTokens[i]);
      final cosine = similarityVectors(queryVector, docVector);
      final normalisedBm25 = maxBm25 <= 0 ? 0.0 : bm25Scores[i] / maxBm25;
      final hybrid = tfidfWeight * cosine + (1 - tfidfWeight) * normalisedBm25;
      results.add(RankedDocument(
        index: i,
        document: '',
        tfidf: cosine,
        bm25: bm25Scores[i],
        hybrid: hybrid,
        matchedTerms: _matchedTerms(queryTokens, _docTokens[i]),
      ));
    }
    results.sort((a, b) {
      final byScore = b.hybrid.compareTo(a.hybrid);
      return byScore != 0 ? byScore : a.index.compareTo(b.index);
    });
    return results.take(limit).toList();
  }

  List<String> _matchedTerms(List<String> queryTokens, List<String> docTokens) {
    final counts = <String, int>{};
    for (final token in docTokens) {
      counts[token] = (counts[token] ?? 0) + 1;
    }
    final shared = queryTokens.toSet().where(counts.containsKey).toList();
    shared.sort((a, b) {
      final aScore = (counts[a] ?? 0) * (_idf[a] ?? _defaultIdf);
      final bScore = (counts[b] ?? 0) * (_idf[b] ?? _defaultIdf);
      final byScore = bScore.compareTo(aScore);
      return byScore != 0 ? byScore : a.compareTo(b);
    });
    return shared.take(5).toList();
  }
}
