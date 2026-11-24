import 'dart:math' as math;

import 'package:venturex/logic/aspects.dart';

/// One clause/sentence scored by the explainable VADER-style analyser.
class SentimentSentence {
  const SentimentSentence({
    required this.text,
    required this.score,
    required this.matchedTerms,
    required this.signals,
  });

  final String text;
  final double score;
  final List<String> matchedTerms;
  final List<String> signals;

  String get label => SentimentScorer.label(score);
}

/// Full sentence-level sentiment explanation for a review.
class SentimentAnalysis {
  const SentimentAnalysis({
    required this.score,
    required this.sentences,
    required this.signals,
    required this.matchedTerms,
  });

  final double score;
  final List<SentimentSentence> sentences;
  final List<String> signals;
  final List<String> matchedTerms;

  String get label => SentimentScorer.label(score);
}

/// One aspect's sentiment, aggregated across all sentences of a review.
class AspectSignal {
  const AspectSignal(this.aspect, this.score, this.mentions);

  final String aspect;
  final double score;
  final int mentions;
}

/// Deterministic lexicon sentiment scorer — no model, no network, fully explainable.
///
/// [score] is the original v1 scorer and is intentionally unchanged: seeded
/// reviews and saved verdicts depend on it. [analyze]/[scoreV2] add VADER-style
/// signals (negation, boosters, punctuation, CAPS, emoji and clause splitting)
/// for the newer explainability surfaces.
class SentimentScorer {
  SentimentScorer._();

  static final RegExp _tokenRegex = RegExp(r"[a-z']+");
  static final RegExp _v2TokenRegex = RegExp(
    r"[A-Za-z']+|[\u{1F300}-\u{1FAFF}]|[\u{2600}-\u{27BF}]",
    unicode: true,
  );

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
  static const Set<String> boosters = intensifiers;

  /// Unicode emoji are scored directly; no external model or network lookup.
  static const Map<String, double> emojiLexicon = {
    '😀': 2.5, '😃': 2.5, '😄': 2.5, '🙂': 1.5, '😊': 2, '👍': 2,
    '❤': 3, '❤️': 3, '🔥': 2, '😞': -2, '😠': -2.5, '👎': -2.5, '💔': -3,
  };

  static List<String> tokens(String text) => _tokenRegex
      .allMatches(text.toLowerCase())
      .map((m) => m.group(0)!)
      .toList();

  /// Score in [-1, 1] using tanh compression (v1, stable for seeded data).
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
    if (AspectExtractor.keywordsFor(aspect).isEmpty) return 0.0;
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
      if (!AspectExtractor.matchesToken(aspect, list[i])) continue;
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

  // ---------- VADER-style v2 analyser ----------

  /// Splits on sentence terminators without depending on RegExp lookbehind.
  static List<String> splitSentences(String text) {
    final out = <String>[];
    final buffer = StringBuffer();
    for (var i = 0; i < text.length; i++) {
      final char = text[i];
      buffer.write(char);
      if (char == '.' || char == '!' || char == '?') {
        final next = i + 1 < text.length ? text[i + 1] : '';
        if (next.isEmpty || next == ' ' || next == '\n') {
          final value = buffer.toString().trim();
          if (value.isNotEmpty) out.add(value);
          buffer.clear();
        }
      }
    }
    final tail = buffer.toString().trim();
    if (tail.isNotEmpty) out.add(tail);
    return out.isEmpty && text.trim().isNotEmpty ? [text.trim()] : out;
  }

  /// Explainable sentence-level score with VADER-style modifiers.
  static SentimentAnalysis analyze(String text) {
    final sentences = <SentimentSentence>[];
    final allSignals = <String>[];
    final allTerms = <String>[];

    for (final clause in splitSentences(text)) {
      final raw = _v2TokenRegex
          .allMatches(clause)
          .map((m) => m.group(0)!)
          .toList(growable: false);
      final lower = raw.map((t) => t.toLowerCase()).toList(growable: false);
      final signals = <String>[];
      final matched = <String>[];
      var sum = 0.0;
      var negationWindow = 0;

      for (var i = 0; i < raw.length; i++) {
        final token = lower[i];
        var weight = lexicon[token] ?? emojiLexicon[raw[i]] ?? 0.0;
        if (weight == 0) continue;
        matched.add(token);
        final previous = i > 0 ? lower[i - 1] : null;
        for (var back = 1; back <= 3 && i - back >= 0; back++) {
          final candidate = lower[i - back];
          if (negators.contains(candidate)) {
            negationWindow = 3;
            signals.add('negation:$candidate');
            break;
          }
        }
        if (negationWindow > 0) {
          weight = -weight;
          negationWindow--;
          if (!signals.contains('negation')) signals.add('negation');
        }
        if (previous != null && boosters.contains(previous)) {
          weight *= 1.5;
          signals.add('booster:$previous');
        }
        if (previous != null && diminutives.contains(previous)) {
          weight *= 0.6;
          signals.add('diminutive:$previous');
        }
        sum += weight;
      }

      final alphabetic = lower.where((t) => RegExp(r'^[a-z]+$').hasMatch(t)).toList();
      final upperCount = raw
          .where((t) => t.length > 1 && t == t.toUpperCase() && RegExp(r'^[A-Z]+$').hasMatch(t))
          .length;
      if (alphabetic.length >= 3 && upperCount / alphabetic.length > 0.6) {
        sum *= 1.25;
        signals.add('CAPS');
      }

      final bangs = clause.split('!').length - 1;
      if (bangs > 0) {
        sum += math.min(bangs, 4) * 0.35;
        signals.add('punctuation:${'!' * math.min(bangs, 4)}');
      }
      final questions = clause.split('?').length - 1;
      if (questions > 1) {
        sum += 0.18;
        signals.add('punctuation:??');
      }
      if (lower.contains('but')) {
        sum *= 1.12;
        signals.add('contrast:but');
      }

      final value = _tanh(sum / 6.0).toDouble().clamp(-1.0, 1.0).toDouble();
      sentences.add(SentimentSentence(
        text: clause,
        score: value,
        matchedTerms: matched,
        signals: signals.toSet().toList(),
      ));
      for (final signal in signals) {
        if (!allSignals.contains(signal)) allSignals.add(signal);
      }
      for (final term in matched) {
        if (!allTerms.contains(term)) allTerms.add(term);
      }
    }

    var weighted = 0.0;
    var weightSum = 0.0;
    for (final sentence in sentences) {
      final weight = math.max(1, sentence.matchedTerms.length);
      weighted += sentence.score * weight;
      weightSum += weight;
    }
    final score = weightSum == 0 ? 0.0 : weighted / weightSum;
    return SentimentAnalysis(
      score: score.clamp(-1.0, 1.0).toDouble(),
      sentences: sentences,
      signals: allSignals,
      matchedTerms: allTerms,
    );
  }

  static double scoreV2(String text) => analyze(text).score;

  /// Per-aspect explanation across every sentence of a review.
  static Map<String, AspectSignal> aspectSignals(String text, {bool extended = true}) {
    final aspects = extended ? AspectExtractor.all : AspectExtractor.core;
    final result = <String, AspectSignal>{};
    for (final aspect in aspects) {
      var total = 0.0;
      var mentions = 0;
      for (final sentence in sentencesOf(text)) {
        final local = aspectSentiment(sentence, aspect);
        if (local == 0) continue;
        total += local;
        mentions++;
      }
      if (mentions > 0) {
        result[aspect] = AspectSignal(aspect, total / mentions, mentions);
      }
    }
    return result;
  }

  static List<String> sentencesOf(String text) => splitSentences(text);
}
