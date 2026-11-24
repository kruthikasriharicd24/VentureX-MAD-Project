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
      ..writeln('VIABILITY SCORE: ${e.viabilityScore.toInt()}/100 — ${e.verdict.toUpperCase()}')
      ..writeln('CONFIDENCE: ${e.confidenceLow.toInt()}–${e.confidenceHigh.toInt()} '
          '(${e.stability} stability, 1000 deterministic resamples)')
      ..writeln()
      ..writeln('SCORE BREAKDOWN')
      ..writeln('• Market Demand: ${e.marketDemand.toInt()}/100')
      ..writeln('• Pain-Point Gap: ${e.painPointGap.toInt()}/100')
      ..writeln('• Competition Saturation: ${e.competitionSaturation.toInt()}/100')
      ..writeln('• Feasibility: ${e.feasibility.toInt()}/100')
      ..writeln()
      ..writeln('FORMULA')
      ..writeln(
          'Viability = 0.30×Market Demand + 0.30×Pain-Point Gap + 0.20×(100−Saturation) + 0.20×Feasibility')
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
      ..writeln('TOP 3 SIMILAR COMPETITORS');
    final comps = competitors(e);
    for (var i = 0; i < comps.length; i++) {
      final c = comps[i];
      buffer.writeln(
          '${i + 1}. ${c.name} — ${(c.similarity * 100).toInt()}% TF-IDF, '
          'BM25 ${c.bm25.toStringAsFixed(1)}, ${c.rating.toInt()}★, ${c.category}');
      if (c.why.isNotEmpty) buffer.writeln('   ${c.why}');
    }
    buffer
      ..writeln()
      ..writeln('NEGATIVE REVIEW THEMES');
    final themes = ReportFormatter.themes(e);
    for (var i = 0; i < themes.length; i++) {
      final theme = themes[i];
      buffer.writeln(
          '${i + 1}. ${theme.label} — ${theme.mentions} clauses (${(theme.share * 100).toInt()}%)');
      if (theme.representative.isNotEmpty) {
        buffer.writeln('   “${theme.representative}”');
      }
    }
    buffer
      ..writeln()
      ..writeln('SENSITIVITY');
    for (final factor in ReportFormatter.sensitivity(e)) {
      buffer.writeln(
          '• ${factor.name}: ${factor.low.toInt()} → ${factor.high.toInt()} '
          '(${factor.delta >= 0 ? '+' : ''}${factor.delta.toInt()} points)');
    }
    buffer
      ..writeln()
      ..writeln('TOP 3 UNMET PAIN POINTS');
    final points = painPoints(e);
    for (var i = 0; i < points.length; i++) {
      final p = points[i];
      final label = AspectExtractor.label(p.aspect);
      final display =
          label.isEmpty ? label : '${label[0].toUpperCase()}${label.substring(1)}';
      buffer.writeln(
          '${i + 1}. $display — ${p.mentions} mentions (${(p.share * 100).toInt()}% of negative aspects)');
    }
    buffer
      ..writeln()
      ..write('Generated offline by VentureX. Explainable rules, no AI APIs.');
    return buffer.toString();
  }
}
