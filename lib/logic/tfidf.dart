import 'dart:math' as math;

/// From-scratch TF-IDF vector space with a light stemmer and cosine similarity.
class TfidfSimilarity {
  TfidfSimilarity(List<String> corpus) {
    final docs = corpus.map(tokenize).toList();
    _documentCount = docs.length;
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
    final defaultIdf = math.log(1 + _documentCount / 2.0);
    _defaultIdf = defaultIdf.isFinite ? defaultIdf : 1.0;
  }

  late final int _documentCount;
  late final Map<String, double> _idf;
  late final double _defaultIdf;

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

  Map<String, double> vector(String text) {
    final tokens = tokenize(text);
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
}
