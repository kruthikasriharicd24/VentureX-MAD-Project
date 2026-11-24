import 'package:venturex/logic/sentiment.dart';

/// Human-readable aspects extracted from free-text reviews.
///
/// The original six aspects stay in [core] so the seeded demo evaluation is
/// byte-for-byte stable. [all] adds `features` and `performance` for the v2
/// analytics, review chips and pain-point clustering.
class AspectExtractor {
  AspectExtractor._();

  static const List<String> core = [
    'price', 'ux', 'support', 'reliability', 'delivery', 'trust'
  ];

  static const List<String> all = [...core, 'features', 'performance'];

  static const Map<String, List<String>> _dictionary = {
    'price': [
      'price', 'pricing', 'cost', 'costs', 'expensive', 'overpriced', 'cheap',
      'affordable', 'value', 'subscription', 'fee', 'fees', 'payment', 'billing',
      'budget', 'worth', 'money', 'free', 'premium', 'charges', 'discount'
    ],
    'ux': [
      'app', 'ui', 'ux', 'interface', 'design', 'usable', 'usability',
      'navigation', 'easy', 'clunky', 'bug', 'bugs', 'buggy', 'confusing',
      'intuitive', 'clean', 'screen', 'screens', 'search', 'flow', 'experience',
      'crash', 'crashes', 'slow'
    ],
    'support': [
      'support', 'service', 'help', 'helpful', 'unhelpful', 'response',
      'responsive', 'unresponsive', 'staff', 'agent', 'agents', 'team', 'chat',
      'rude', 'friendly', 'ignored', 'ticket', 'tickets', 'call', 'email',
      'contact'
    ],
    'reliability': [
      'reliable', 'unreliable', 'downtime', 'outage', 'stable', 'glitch',
      'glitches', 'crash', 'crashes', 'crashed', 'broken', 'failed', 'works',
      'working', 'lag', 'laggy', 'speed', 'uptime', 'consistent', 'error', 'errors'
    ],
    'delivery': [
      'delivery', 'deliver', 'delivered', 'shipping', 'ship', 'late', 'delayed',
      'arrive', 'arrived', 'courier', 'dispatch', 'order', 'orders', 'packaging',
      'tracking', 'pickup', 'shipment'
    ],
    'trust': [
      'trust', 'trusted', 'trustworthy', 'secure', 'security', 'privacy',
      'private', 'scam', 'fraud', 'legitimate', 'transparent', 'safe', 'unsafe',
      'insecure', 'data', 'reviews', 'refund', 'hidden', 'honest', 'reputation'
    ],
    'features': [
      'feature', 'features', 'integration', 'integrations', 'api', 'apis',
      'functionality', 'customization', 'customise', 'customize', 'template',
      'templates', 'export', 'import', 'filter', 'filters', 'dashboard',
      'report', 'reports', 'automation', 'sync', 'missing', 'limited'
    ],
    'performance': [
      'performance', 'speed', 'fast', 'slow', 'lag', 'laggy', 'freeze',
      'frozen', 'loading', 'load', 'responsive', 'performance', 'optimised',
      'optimized', 'efficient', 'memory', 'battery', 'hang', 'hangs', 'crash'
    ],
  };

  /// Extra normalised stems so plural/inflected mentions still match.
  static const Map<String, List<String>> _stems = {
    'price': ['pri', 'pric', 'expens', 'afford', 'charg', 'subscr'],
    'ux': ['design', 'navigat', 'confus', 'crash', 'bug', 'interfac'],
    'support': ['support', 'respons', 'ignor', 'servic', 'ticket'],
    'reliability': ['reliabl', 'downtim', 'outag', 'crash', 'error', 'fail'],
    'delivery': ['deliver', 'ship', 'track', 'courier', 'arriv'],
    'trust': ['trust', 'secur', 'privat', 'transparent', 'refund', 'honest'],
    'features': ['featur', 'feature', 'integrat', 'custom', 'templat', 'template', 'report', 'sync'],
    'performance': ['perform', 'speed', 'load', 'lag', 'freez', 'respons'],
  };

  static const Map<String, String> _phrases = {
    'price': 'high pricing expensive subscription fees cost affordability',
    'ux': 'confusing interface bad app design usability navigation bugs',
    'support': 'poor customer support slow response unhelpful service agents',
    'reliability': 'unreliable downtime outages crashes errors slow service',
    'delivery': 'late delivery delayed shipping courier tracking orders',
    'trust': 'lack of trust privacy security scam fraud hidden charges data',
    'features': 'missing features limited integrations no export filters reporting',
    'performance': 'slow performance laggy loading freeze crashes battery drain',
  };

  static const Map<String, String> _labels = {
    'price': 'Pricing',
    'ux': 'UX',
    'support': 'Support',
    'reliability': 'Reliability',
    'delivery': 'Delivery',
    'trust': 'Trust',
    'features': 'Features',
    'performance': 'Performance',
  };

  static final Map<String, Set<String>> _index = {
    for (final entry in _dictionary.entries)
      entry.key: {
        ...entry.value.map(normalize),
        ...(_stems[entry.key] ?? const <String>[]),
      }
  };

  /// Light stemmer shared with the TF-IDF analyser (kept local to avoid a
  /// circular import between two logic modules).
  static String normalize(String word) {
    var value = word.toLowerCase().trim();
    if (value.length > 5 && value.endsWith('ings')) return value.substring(0, value.length - 4);
    if (value.length > 5 && value.endsWith('ing')) return value.substring(0, value.length - 3);
    if (value.length > 4 && value.endsWith('edly')) return value.substring(0, value.length - 4);
    if (value.length > 4 && value.endsWith('ed')) return value.substring(0, value.length - 2);
    if (value.length > 4 && value.endsWith('ies')) return '${value.substring(0, value.length - 3)}y';
    if (value.length > 4 && value.endsWith('es')) return value.substring(0, value.length - 2);
    if (value.length > 3 && value.endsWith('s')) return value.substring(0, value.length - 1);
    if (value.length > 4 && value.endsWith('ly')) return value.substring(0, value.length - 2);
    return value;
  }

  static bool matchesToken(String aspect, String token) =>
      _index[aspect]?.contains(normalize(token)) ?? false;

  static List<String> keywordsFor(String aspect) => _dictionary[aspect] ?? const [];

  static String phrase(String aspect) => _phrases[aspect] ?? aspect;

  static String label(String aspect) {
    final known = _labels[aspect];
    if (known != null) return known;
    if (aspect.isEmpty) return aspect;
    return aspect[0].toUpperCase() + aspect.substring(1);
  }

  static List<String> extract(String text, {bool coreOnly = false}) {
    final tokens = SentimentScorer.tokens(text).map(normalize).toSet();
    final aspects = coreOnly ? core : all;
    return aspects.where((aspect) {
      final words = _index[aspect] ?? const <String>{};
      return tokens.any(words.contains);
    }).toList();
  }

  /// The exact six-aspect extractor used by the original scoring engine.
  static List<String> extractCore(String text) => extract(text, coreOnly: true);

  /// Per-sentence aspect sentiment used by the v2 explainability cards.
  static Map<String, double> sentenceSentiment(String text, {bool extended = true}) {
    final aspects = extended ? all : core;
    final result = <String, double>{};
    for (final aspect in aspects) {
      var total = 0.0;
      var hits = 0;
      for (final sentence in SentimentScorer.splitSentences(text)) {
        final value = SentimentScorer.aspectSentiment(sentence, aspect);
        if (value == 0) continue;
        total += value;
        hits++;
      }
      if (hits > 0) result[aspect] = total / hits;
    }
    return result;
  }
}
