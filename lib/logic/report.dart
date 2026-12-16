import 'dart:convert';

import 'package:intl/intl.dart';

import 'package:venturex/data/models.dart';
import 'package:venturex/logic/aspects.dart';
import 'package:venturex/logic/types.dart';

/// Builds the plain-text report shown in the platform share sheet.
class ReportFormatter {
  ReportFormatter._();

  static List<ParsedCompetitor> competitors(EvaluationEntity entity) {
    return entity.competitors
        .split('\n')
        .where((line) => line.trim().isNotEmpty)
        .map((line) => line.split('|'))
        .where((parts) => parts.length >= 4)
        .map((parts) => ParsedCompetitor(
              name: parts[0],
              similarity: double.tryParse(parts[1]) ?? 0.0,
              rating: double.tryParse(parts[2]) ?? 0.0,
              category: parts[3],
              bm25: parts.length > 4 ? double.tryParse(parts[4]) ?? 0 : 0,
              why: parts.length > 5 ? parts[5] : '',
              stage: parts.length > 6 ? parts[6] : '',
              city: parts.length > 7 ? parts[7] : '',
              foundedYear: parts.length > 8 ? int.tryParse(parts[8]) : null,
              description: parts.length > 9 ? parts[9] : '',
              localReviewCount:
                  parts.length > 10 ? int.tryParse(parts[10]) ?? 0 : 0,
              localReviewSentiment:
                  parts.length > 11 ? double.tryParse(parts[11]) ?? 0 : 0,
            ))
        .toList();
  }

  static List<EvaluationFactor> factors(EvaluationEntity entity) {
    if (entity.factorReasons.trim().isEmpty) return const [];
    try {
      final decoded = jsonDecode(entity.factorReasons);
      if (decoded is! List) return const [];
      return decoded.whereType<Map>().map((row) {
        return EvaluationFactor(
          name: row['name'] as String? ?? '',
          score: (row['score'] as num?)?.toDouble() ?? 0,
          weight: (row['weight'] as num?)?.toDouble() ?? 0,
          reason: row['reason'] as String? ?? '',
          evidence: (row['evidence'] as num?)?.toDouble() ?? 0,
        );
      }).toList();
    } catch (_) {
      return const [];
    }
  }

  static List<CityRecommendation> bestFitCities(EvaluationEntity entity) {
    if (entity.bestFitCities.trim().isEmpty) return const [];
    try {
      final decoded = jsonDecode(entity.bestFitCities);
      if (decoded is! List) return const [];
      return decoded.whereType<Map>().map((row) {
        return CityRecommendation(
          city: row['city'] as String? ?? '',
          state: row['state'] as String? ?? '',
          score: (row['score'] as num?)?.toDouble() ?? 0,
          demand: (row['demand'] as num?)?.toInt() ?? 0,
          competitorCount: (row['competitor_count'] as num?)?.toInt() ?? 0,
          ecosystem: (row['ecosystem'] as num?)?.toInt() ?? 0,
          audienceFit: (row['audience_fit'] as num?)?.toInt() ?? 0,
          talent: (row['talent'] as num?)?.toInt() ?? 0,
          reason: row['reason'] as String? ?? '',
        );
      }).toList();
    } catch (_) {
      return const [];
    }
  }

  static List<ParsedPainPoint> painPoints(EvaluationEntity entity) {
    return entity.painPoints
        .split('\n')
        .where((line) => line.trim().isNotEmpty)
        .map((line) => line.split('|'))
        .where((parts) => parts.length >= 3)
        .map((parts) => ParsedPainPoint(
              aspect: parts[0],
              mentions: int.tryParse(parts[1]) ?? 0,
              share: double.tryParse(parts[2]) ?? 0.0,
            ))
        .toList();
  }

  static List<SensitivityFactor> sensitivity(EvaluationEntity entity) {
    if (entity.sensitivity.trim().isEmpty) return const [];
    try {
      final decoded = jsonDecode(entity.sensitivity);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map>()
          .map((row) => SensitivityFactor(
                name: row['name'] as String? ?? '',
                low: (row['low'] as num?)?.toDouble() ?? 0,
                high: (row['high'] as num?)?.toDouble() ?? 0,
                delta: (row['delta'] as num?)?.toDouble() ?? 0,
                detail: row['detail'] as String? ?? '',
              ))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  static List<PainTheme> themes(EvaluationEntity entity) {
    if (entity.themes.trim().isEmpty) return const [];
    try {
      final decoded = jsonDecode(entity.themes);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map>()
          .map((row) => PainTheme(
                label: row['label'] as String? ?? 'Theme',
                mentions: (row['mentions'] as num?)?.toInt() ?? 0,
                share: (row['share'] as num?)?.toDouble() ?? 0,
                representative: row['representative'] as String? ?? '',
                keywords: (row['keywords'] as List?)
                        ?.map((item) => item.toString())
                        .toList() ??
                    const [],
              ))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  static String asText(EvaluationEntity e) {
    final buffer = StringBuffer()
      ..writeln('VENTUREX — STARTUP IDEA REPORT')
      ..writeln('=============================')
      ..writeln('Idea: ${e.ideaName}')
      ..writeln('Category: ${e.category}')
      ..writeln(
          'Generated: ${DateFormat('dd MMM yyyy, HH:mm').format(DateTime.fromMillisecondsSinceEpoch(e.createdAt))}')
      ..writeln()
      ..writeln(
          'VIABILITY SCORE: ${e.viabilityScore.toInt()}/100 — ${e.verdict.toUpperCase()}')
      ..writeln(
          'ESTIMATED SCORE RANGE: ${e.confidenceLow.toInt()}–${e.confidenceHigh.toInt()} / 100 (a guide, not a chance of success)')
      ..writeln('CONFIDENCE: ${e.confidenceLevel}')
      ..writeln()
      ..writeln('SCORE BREAKDOWN');
    final factorScores = factors(e);
    if (factorScores.isNotEmpty) {
      for (final factor in factorScores) {
        buffer
          ..writeln(
              '• ${factor.name}: ${factor.score.toInt()}/100 (${(factor.weight * 100).toInt()}%)')
          ..writeln('  ${factor.reason}');
      }
    } else {
      buffer
        ..writeln('• Market Demand: ${e.marketDemand.toInt()}/100')
        ..writeln('• Problem Match: ${e.painPointGap.toInt()}/100')
        ..writeln(
            '• Room to Stand Out: ${(100 - e.competitionSaturation).toInt()}/100')
        ..writeln('• Build Readiness: ${e.feasibility.toInt()}/100');
    }
    buffer
      ..writeln('INPUTS')
      ..writeln('Problem: ${e.problemStatement}')
      ..writeln('Audience: ${e.targetAudience}')
      ..writeln('Revenue: ${e.revenueModel}')
      ..writeln('Budget: ${e.budget.toInt()}   Team: ${e.teamSize}');
    if (e.selectedCity.isNotEmpty) {
      buffer.writeln('Selected city: ${e.selectedCity}');
    }
    buffer
      ..writeln()
      ..writeln('RECOMMENDATIONS');
    for (final line in e.recommendations.split('\n')) {
      if (line.trim().isNotEmpty) buffer.writeln('• ${line.trim()}');
    }
    final cities = bestFitCities(e);
    if (cities.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('BEST-FIT CITIES');
      for (final city in cities) {
        buffer.writeln(
            '• ${city.label}: ${city.score.toInt()}/100 — ${city.reason}');
      }
    }
    buffer
      ..writeln()
      ..writeln('COMPETITORS IN THE BUNDLED DATASET');
    final comps = competitors(e);
    for (var i = 0; i < comps.length; i++) {
      final c = comps[i];
      buffer.writeln(
        '${i + 1}. ${c.name} — ${c.category}'
        '${c.city.isEmpty ? '' : ', ${c.city}'}'
        '${c.stage.isEmpty ? '' : ', ${c.stage}'}'
        '${c.foundedYear == null ? '' : ', founded ${c.foundedYear}'}'
        '${c.localReviewCount == 0 ? '' : ', ${c.localReviewCount} matching local reviews'}',
      );
    }
    final themes = ReportFormatter.themes(e);
    if (themes.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('COMMON REVIEW FEEDBACK');
      for (var i = 0; i < themes.length; i++) {
        final theme = themes[i];
        buffer.writeln(
            '${i + 1}. ${theme.label} — ${theme.mentions} mentions in published reviews');
        if (theme.representative.isNotEmpty) {
          buffer.writeln('   “${theme.representative}”');
        }
      }
    }
    buffer
      ..writeln()
      ..writeln('WHAT COULD IMPROVE THE SCORE');
    for (final factor in ReportFormatter.sensitivity(e)) {
      buffer.writeln(
          '• ${factor.name}: ${factor.low.toInt()} → ${factor.high.toInt()} '
          '(${factor.delta >= 0 ? '+' : ''}${factor.delta.toInt()} points)');
    }
    final points = painPoints(e);
    if (points.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('COMMON COMPLAINTS');
      for (var i = 0; i < points.length; i++) {
        final p = points[i];
        final label = AspectExtractor.label(p.aspect);
        final display = label.isEmpty
            ? label
            : '${label[0].toUpperCase()}${label.substring(1)}';
        buffer.writeln(
            '${i + 1}. $display — ${p.mentions} mentions in published reviews');
      }
    }
    buffer
      ..writeln()
      ..write(
          'Calculated locally from your inputs and bundled estimates, with any available real local feedback. Scores are not probabilities of success.');
    return buffer.toString();
  }
}
