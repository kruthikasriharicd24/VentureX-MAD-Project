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
          '${i + 1}. ${c.name} — ${(c.similarity * 100).toInt()}% similarity, ${c.rating.toInt()}★, ${c.category}');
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
