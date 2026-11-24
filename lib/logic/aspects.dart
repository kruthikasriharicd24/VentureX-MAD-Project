import 'package:venturex/logic/sentiment.dart';

/// Six fixed, human-readable aspects extracted from free-text reviews.
class AspectExtractor {
  AspectExtractor._();

  static const List<String> all = [
    'price', 'ux', 'support', 'reliability', 'delivery', 'trust'
  ];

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
  };

  static const Map<String, String> _phrases = {
    'price': 'high pricing expensive subscription fees cost affordability',
    'ux': 'confusing interface bad app design usability navigation bugs',
    'support': 'poor customer support slow response unhelpful service agents',
    'reliability': 'unreliable downtime outages crashes errors slow service',
    'delivery': 'late delivery delayed shipping courier tracking orders',
    'trust': 'lack of trust privacy security scam fraud hidden charges data',
  };

  static const Map<String, String> _labels = {
    'price': 'Pricing',
    'ux': 'UX',
    'support': 'Support',
    'reliability': 'Reliability',
    'delivery': 'Delivery',
    'trust': 'Trust',
  };

  static List<String> keywordsFor(String aspect) => _dictionary[aspect] ?? const [];

  static String phrase(String aspect) => _phrases[aspect] ?? aspect;

  static String label(String aspect) {
    final known = _labels[aspect];
    if (known != null) return known;
    if (aspect.isEmpty) return aspect;
    return aspect[0].toUpperCase() + aspect.substring(1);
  }

  static List<String> extract(String text) {
    final tokens = SentimentScorer.tokens(text).toSet();
    return all.where((aspect) {
      final words = _dictionary[aspect] ?? const <String>[];
      return tokens.any(words.contains);
    }).toList();
  }
}
