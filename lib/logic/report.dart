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
              why: parts.length > 5 ? parts.sublist(5).join('|') : '',
            ))
        .toList();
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
      ..writeln()
      ..writeln('SCORE BREAKDOWN')
      ..writeln('• Market Demand: ${e.marketDemand.toInt()}/100')
      ..writeln(e.categoryReviewCount < 0
          ? '  This older report does not include the review count.'
          : e.categoryReviewCount == 0
              ? '  There were no published reviews in this category to help judge interest.'
              : '  Based on feedback from ${e.categoryReviewCount} published reviews.')
      ..writeln('• Problem Match: ${e.painPointGap.toInt()}/100')
      ..writeln(e.negativeReviewCount < 0
          ? '  This older report does not include the review count.'
          : e.negativeReviewCount == 0
              ? '  There were no published complaints to compare with the problem you described.'
              : '  We compared your problem with feedback from ${e.negativeReviewCount} published reviews.')
      ..writeln(
          '• Room to Stand Out: ${(100 - e.competitionSaturation).toInt()}/100')
      ..writeln(
          '  Higher scores mean fewer close matches among published ideas we could compare.')
      ..writeln('• Build Readiness: ${e.feasibility.toInt()}/100')
      ..writeln(
          '  Based on your budget, team size, intended customers, and plan to earn money.')
      ..writeln()
      ..writeln('INPUTS')
      ..writeln('Problem: ${e.problemStatement}')
      ..writeln('Audience: ${e.targetAudience}')
      ..writeln('Revenue: ${e.revenueModel}')
      ..writeln('Budget: ${e.budget.toInt()}   Team: ${e.teamSize}')
      ..writeln()
      ..writeln('RECOMMENDATIONS');
    for (final line in e.recommendations.split('\n')) {
      if (line.trim().isNotEmpty) buffer.writeln('• ${line.trim()}');
    }
    buffer
      ..writeln()
      ..writeln('PUBLISHED STARTUPS WITH SIMILAR IDEAS');
    final comps = competitors(e);
    for (var i = 0; i < comps.length; i++) {
      final c = comps[i];
      buffer
          .writeln('${i + 1}. ${c.name} — ${c.rating.toInt()}★, ${c.category}');
    }
    buffer
      ..writeln()
      ..writeln('COMMON REVIEW FEEDBACK');
    final themes = ReportFormatter.themes(e);
    for (var i = 0; i < themes.length; i++) {
      final theme = themes[i];
      buffer.writeln(
          '${i + 1}. ${theme.label} — ${theme.mentions} mentions in published reviews');
      if (theme.representative.isNotEmpty) {
        buffer.writeln('   “${theme.representative}”');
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
    buffer
      ..writeln()
      ..writeln('COMMON COMPLAINTS');
    final points = painPoints(e);
    for (var i = 0; i < points.length; i++) {
      final p = points[i];
      final label = AspectExtractor.label(p.aspect);
      final display = label.isEmpty
          ? label
          : '${label[0].toUpperCase()}${label.substring(1)}';
      buffer.writeln(
          '${i + 1}. $display — ${p.mentions} mentions in published reviews');
    }
    buffer
      ..writeln()
      ..write(
          'Calculated locally from your inputs and available published feedback. Scores are not probabilities of success.');
    return buffer.toString();
  }
}
