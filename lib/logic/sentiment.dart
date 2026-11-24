import 'dart:math' as math;

import 'package:venturex/logic/aspects.dart';

/// Deterministic lexicon sentiment scorer — no model, no network, fully explainable.
class SentimentScorer {
  SentimentScorer._();

  static final RegExp _tokenRegex = RegExp(r"[a-z']+");

  static double _tanh(double value) {
    final e = math.exp(2 * value);
    return (e - 1) / (e + 1);
  }

  static const Map<String, double> lexicon = {
    // Strong positive
    'excellent': 3, 'amazing': 3, 'outstanding': 3, 'fantastic': 3,
    'love': 3, 'loved': 3, 'perfect': 3, 'brilliant': 3,
    // Positive
    'great': 2.5, 'reliable': 2.5, 'recommend': 2.5, 'recommended': 2.5,
    'intuitive': 2.5, 'affordable': 2.5, 'impressed': 2.5, 'delight': 2.5,
    'good': 2, 'helpful': 2, 'friendly': 2, 'easy': 2, 'fast': 2, 'secure': 2,
    'safe': 2, 'smooth': 2, 'useful': 2, 'quality': 2, 'pleasant': 2,
    'responsive': 2, 'accurate': 2, 'transparent': 2, 'trust': 2, 'trusted': 2,
    'convenient': 2, 'supportive': 2,
    'cheap': 1.5, 'value': 1.5, 'clear': 1.5, 'clean': 1.5, 'works': 1.5,
    'worked': 1.5, 'saved': 1.5, 'saving': 1.5, 'generous': 1.5, 'flexible': 1.5,
    'polite': 1.5, 'quick': 1.5,
    // Strong negative
    'terrible': -3, 'awful': -3, 'worst': -3, 'horrible': -3, 'useless': -3,
    'scam': -3, 'fraud': -3, 'overpriced': -3,
    // Negative
    'broken': -2.5, 'expensive': -2.5, 'buggy': -2.5, 'crash': -2.5,
    'crashes': -2.5, 'crashed': -2.5, 'poor': -2.5, 'rude': -2.5,
    'unhelpful': -2.5, 'frustrating': -2.5, 'frustrated': -2.5,
    'disappointed': -2.5, 'disappointing': -2.5, 'unreliable': -2.5,
    'outage': -2.5, 'unsafe': -2.5, 'insecure': -2.5, 'unresponsive': -2.5,
    'waste': -2.5, 'regret': -2.5, 'failed': -2.5,
    'costly': -2, 'slow': -2, 'bugs': -2, 'lag': -2, 'laggy': -2, 'late': -2,
    'delayed': -2, 'missing': -2, 'wrong': -2, 'bad': -2, 'confusing': -2,
    'clunky': -2, 'downtime': -2, 'hidden': -2, 'ignored': -2, 'stuck': -2,
    'difficult': -1.5, 'unclear': -1.5, 'problem': -1.5, 'problems': -1.5,
    'issue': -1.5, 'issues': -1.5, 'complaint': -1.5, 'refund': -1.5,
    'cancelled': -1.5,
  };

  static const Set<String> negators = {
    'not', 'never', 'no', 'without', 'isnt', 'wasnt', 'dont', 'doesnt',
    'cant', 'cannot', 'hardly'
  };
  static const Set<String> intensifiers = {
    'very', 'really', 'extremely', 'incredibly', 'super', 'absolutely'
  };
  static const Set<String> diminutives = {
    'slightly', 'somewhat', 'barely', 'kinda'
  };

  static List<String> tokens(String text) => _tokenRegex
      .allMatches(text.toLowerCase())
      .map((m) => m.group(0)!)
      .toList();

  /// Score in [-1, 1] using tanh compression.
  static double score(String text) {
    final list = tokens(text);
    var negationWindow = 0;
    var sum = 0.0;
    for (var i = 0; i < list.length; i++) {
      final token = list[i];
      final previous = i > 0 ? list[i - 1] : null;
      if (previous != null && negators.contains(previous)) negationWindow = 3;
      var weight = lexicon[token] ?? 0.0;
      if (negationWindow > 0 && weight != 0) {
        weight = -weight;
        negationWindow--;
      }
      if (previous != null && intensifiers.contains(previous)) weight *= 1.5;
      if (previous != null && diminutives.contains(previous)) weight *= 0.6;
      sum += weight;
    }
    return _tanh(sum / 6.0).toDouble().clamp(-1.0, 1.0).toDouble();
  }

  static String label(double score) {
    if (score > 0.15) return 'Positive';
    if (score < -0.15) return 'Negative';
    return 'Mixed';
  }

  /// Sentiment in a +/-7 token window around mentions of one aspect.
  static double aspectSentiment(String text, String aspect) {
    final list = tokens(text);
    final keywords = AspectExtractor.keywordsFor(aspect);
    if (keywords.isEmpty) return 0.0;
    final known = <String, double>{...lexicon};
    for (final word in negators) {
      known[word] = 0;
    }
    for (final word in intensifiers) {
      known[word] = 0;
    }
    var hits = 0;
    var sum = 0.0;
    for (var i = 0; i < list.length; i++) {
      if (!keywords.contains(list[i])) continue;
      hits++;
      final from = math.max(i - 6, 0);
      final to = math.min(i + 7, list.length);
      var localNegation = 0;
      for (var j = from; j < to; j++) {
        final token = list[j];
        if (negators.contains(token)) localNegation = 3;
        var weight = known[token] ?? 0.0;
        if (localNegation > 0 && weight != 0) {
          weight = -weight;
          localNegation--;
        }
        sum += weight;
      }
    }
    if (hits == 0) return 0.0;
    return _tanh((sum / hits) / 4.0).toDouble().clamp(-1.0, 1.0).toDouble();
  }
}
