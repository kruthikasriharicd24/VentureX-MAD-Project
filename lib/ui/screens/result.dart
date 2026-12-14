import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import 'package:venturex/core/designsystem/components.dart';
import 'package:venturex/core/pdf_report.dart';
import 'package:venturex/core/routes.dart';
import 'package:venturex/data/models.dart';
import 'package:venturex/logic/aspects.dart';
import 'package:venturex/logic/report.dart';
import 'package:venturex/logic/viability.dart';
import 'package:venturex/state/app_state.dart';
import 'package:venturex/ui/widgets/design.dart';

Future<void> _share(BuildContext context, EvaluationEntity entity) async {
  try {
    await VxPdfReport.share(entity);
    return;
  } catch (_) {
    // Fall back to the original text report if a device cannot prepare/share
    // the PDF. The feature must remain usable fully offline.
  }
  try {
    await SharePlus.instance.share(
      ShareParams(
        text: ReportFormatter.asText(entity),
        subject: 'VentureX report — ${entity.ideaName}',
      ),
    );
  } catch (_) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Could not share the report.')),
    );
  }
}

class ResultScreen extends StatelessWidget {
  const ResultScreen({super.key, required this.evaluationId});

  final int evaluationId;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final entity = app.evaluation(evaluationId);
    if (entity == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Result')),
        body: const ErrorState(message: 'This evaluation is no longer available.'),
      );
    }
    final color = VxColors.verdictColor(entity.verdict);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Your verdict'),
        actions: [
          IconButton(
            tooltip: 'Share report',
            icon: const Icon(Icons.ios_share),
            onPressed: () => _share(context, entity),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(VxSpacing.md),
        children: [
          VxHero(
            eyebrow: 'VERDICT · ${entity.category.toUpperCase()}',
            title: entity.ideaName,
            subtitle: 'Your idea, scored from stored evidence.',
            gradient: VxColors.brandGradient,
            child: Column(
              children: [
                AnimatedScoreGauge(
                  score: entity.viabilityScore,
                  label: entity.verdict,
                  color: color,
                ),
                const SizedBox(height: VxSpacing.md),
                Text(
                  entity.verdict == 'Go'
                      ? 'Strong signal. Build a focused pilot.'
                      : entity.verdict == 'Tweak'
                          ? 'Promising, but sharpen the positioning.'
                          : 'Rethink the wedge before building.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: Colors.white.withValues(alpha: 0.9)),
                ),
              ],
            ),
          ),
          const SizedBox(height: VxSpacing.md),
          VxTonalCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                VxSectionHeader(
                  title: 'Score breakdown',
                  subtitle: 'Every number has a reason',
                ),
                const SizedBox(height: VxSpacing.md),
                Center(
                  child: VxRadarChart(
                    labels: const [
                      'Demand',
                      'Gap',
                      'Competition',
                      'Feasibility',
                    ],
                    series: [
                      [
                        entity.marketDemand,
                        entity.painPointGap,
                        entity.competitionSaturation,
                        entity.feasibility,
                      ],
                    ],
                    colors: [color],
                    maxValue: 100,
                    size: 220,
                  ),
                ),
                const SizedBox(height: VxSpacing.md),
                VxScoreBar(
                    label: 'Market demand',
                    value: entity.marketDemand,
                    color: VxColors.primary),
                const SizedBox(height: VxSpacing.md),
                VxScoreBar(
                    label: 'Pain-point gap',
                    value: entity.painPointGap,
                    color: VxColors.secondary),
                const SizedBox(height: VxSpacing.md),
                VxScoreBar(
                    label: 'Competition saturation',
                    value: entity.competitionSaturation,
                    color: VxColors.negativeBright),
                const SizedBox(height: VxSpacing.md),
                VxScoreBar(
                    label: 'Feasibility',
                    value: entity.feasibility,
                    color: VxColors.tertiary),
              ],
            ),
          ),
          const SizedBox(height: VxSpacing.md),
          _ConfidenceCard(entity: entity),
          const SizedBox(height: VxSpacing.md),
          _ThemeCard(entity: entity),
          const SizedBox(height: VxSpacing.md),
          _SensitivityCard(entity: entity),
          const SizedBox(height: VxSpacing.md),
          VxTonalCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                VxSectionHeader(
                    title: 'Recommendations', subtitle: 'Based on stored evidence'),
                const SizedBox(height: VxSpacing.sm),
                ...entity.recommendations
                    .split('\n')
                    .where((line) => line.trim().isNotEmpty)
                    .map(
                      (line) => Padding(
                        padding: const EdgeInsets.only(bottom: VxSpacing.sm),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              margin: const EdgeInsets.only(top: 4),
                              width: 7,
                              height: 7,
                              decoration: const BoxDecoration(
                                  color: VxColors.primary, shape: BoxShape.circle),
                            ),
                            const SizedBox(width: VxSpacing.sm),
                            Expanded(
                              child: Text(line,
                                  style: Theme.of(context).textTheme.bodySmall),
                            ),
                          ],
                        ),
                      ),
                    ),
              ],
            ),
          ),
          const SizedBox(height: VxSpacing.md),
          _CompetitorCard(entity: entity),
          const SizedBox(height: VxSpacing.md),
          _PainPointCard(entity: entity),
          const SizedBox(height: VxSpacing.md),
          VxTonalCard(
            color: VxColors.brandSoft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.functions, size: 18, color: VxColors.primary),
                    const SizedBox(width: VxSpacing.sm),
                    Text('The formula',
                        style: Theme.of(context).textTheme.titleSmall),
                  ],
                ),
                const SizedBox(height: VxSpacing.sm),
                Text(ViabilityEngine.formula,
                    style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          const SizedBox(height: VxSpacing.lg),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => context.go(VxRoutes.ideaDetail(evaluationId)),
                  icon: const Icon(Icons.description_outlined, size: 17),
                  label: const Text('Full details'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    side: const BorderSide(color: VxColors.primary),
                    foregroundColor: VxColors.primary,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
              const SizedBox(width: VxSpacing.sm),
              Expanded(
                child: VxGradientButton(
                  label: 'Share report',
                  height: 48,
                  icon: Icons.share,
                  onPressed: () => _share(context, entity),
                ),
              ),
            ],
          ),
          const SizedBox(height: VxSpacing.lg),
        ],
      ),
    );
  }
}

class _CompetitorCard extends StatelessWidget {
  const _CompetitorCard({required this.entity});

  final EvaluationEntity entity;

  @override
  Widget build(BuildContext context) {
    final competitors = ReportFormatter.competitors(entity);
    return VxTonalCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          VxSectionHeader(
              title: 'Closest competitors',
              subtitle: 'TF-IDF + BM25, with matched terms'),
          const SizedBox(height: VxSpacing.sm),
          if (competitors.isEmpty)
            const Text('No comparable companies found.'),
          ...competitors.asMap().entries.map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: VxSpacing.sm),
                  child: Row(
                    children: [
                      RankBadge(rank: entry.key + 1),
                      const SizedBox(width: VxSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(entry.value.name,
                                style: Theme.of(context).textTheme.titleSmall),
                            Text(
                              entry.value.why.isEmpty
                                  ? entry.value.category
                                  : '${entry.value.category} · ${entry.value.why}',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(color: VxColors.muted),
                            ),
                          ],
                        ),
                      ),
                      Text('${(entry.value.similarity * 100).toInt()}%',
                          style: Theme.of(context)
                              .textTheme
                              .labelMedium
                              ?.copyWith(
                                color: VxColors.primary,
                                fontWeight: FontWeight.w800,
                              )),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class _PainPointCard extends StatelessWidget {
  const _PainPointCard({required this.entity});

  final EvaluationEntity entity;

  @override
  Widget build(BuildContext context) {
    final points = ReportFormatter.painPoints(entity);
    return VxTonalCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          VxSectionHeader(
              title: 'Unmet pain points',
              subtitle: 'Negative aspects in the same category'),
          const SizedBox(height: VxSpacing.sm),
          if (points.isEmpty) const Text('No negative aspects detected.'),
          ...points.asMap().entries.map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: VxSpacing.sm),
                  child: Row(
                    children: [
                      RankBadge(rank: entry.key + 1, color: VxColors.negative),
                      const SizedBox(width: VxSpacing.sm),
                      Expanded(
                        child: Text(
                          AspectExtractor.label(entry.value.aspect),
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                      Text(
                        '${entry.value.mentions} mentions · '
                        '${(entry.value.share * 100).toInt()}%',
                        style: Theme.of(context)
                            .textTheme
                            .labelSmall
                            ?.copyWith(color: VxColors.muted),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class _ConfidenceCard extends StatelessWidget {
  const _ConfidenceCard({required this.entity});

  final EvaluationEntity entity;

  @override
  Widget build(BuildContext context) {
    final width = (entity.confidenceHigh - entity.confidenceLow).round();
    return VxTonalCard(
      color: VxColors.brandSoft,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.gps_fixed, size: 18, color: VxColors.primary),
              const SizedBox(width: VxSpacing.sm),
              Text('Confidence & stability',
                  style: Theme.of(context).textTheme.titleSmall),
              const Spacer(),
              VxSentimentPill(
                  label: entity.stability,
                  score: entity.stability == 'High'
                      ? 0.8
                      : entity.stability == 'Medium'
                          ? 0.3
                          : -0.4),
            ],
          ),
          const SizedBox(height: VxSpacing.sm),
          Text(
            '${entity.confidenceLow.round()}–${entity.confidenceHigh.round()} / 100 '
            '(±$width spread from 1,000 deterministic resamples)',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _ThemeCard extends StatelessWidget {
  const _ThemeCard({required this.entity});

  final EvaluationEntity entity;

  @override
  Widget build(BuildContext context) {
    final themes = ReportFormatter.themes(entity);
    return VxTonalCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          VxSectionHeader(
            title: 'What reviewers keep repeating',
            subtitle: 'Deterministic k-means over negative sentences',
          ),
          const SizedBox(height: VxSpacing.sm),
          if (themes.isEmpty) const Text('No negative themes detected.'),
          ...themes.map(
            (theme) => Padding(
              padding: const EdgeInsets.only(bottom: VxSpacing.sm),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(VxSpacing.sm),
                decoration: BoxDecoration(
                  color: VxColors.negativeBright.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(theme.label,
                              style: Theme.of(context).textTheme.titleSmall),
                        ),
                        Text('${(theme.share * 100).toInt()}%',
                            style: Theme.of(context).textTheme.labelMedium),
                      ],
                    ),
                    if (theme.representative.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text('“${theme.representative}”',
                          style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SensitivityCard extends StatelessWidget {
  const _SensitivityCard({required this.entity});

  final EvaluationEntity entity;

  @override
  Widget build(BuildContext context) {
    final factors = ReportFormatter.sensitivity(entity);
    return VxTonalCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          VxSectionHeader(
            title: 'What moves the score',
            subtitle: 'Sensitivity analysis on your inputs',
          ),
          const SizedBox(height: VxSpacing.sm),
          if (factors.isEmpty) const Text('No sensitivity data on this older report.'),
          ...factors.map(
            (factor) => Padding(
              padding: const EdgeInsets.only(bottom: VxSpacing.sm),
              child: Row(
                children: [
                  SizedBox(
                    width: 110,
                    child: Text(factor.name,
                        style: Theme.of(context).textTheme.bodySmall),
                  ),
                  Expanded(
                    child: LinearProgressIndicator(
                      value: (factor.high / 100).clamp(0, 1),
                      minHeight: 8,
                      color: VxColors.primary,
                      backgroundColor: VxColors.brandSoft,
                    ),
                  ),
                  const SizedBox(width: VxSpacing.sm),
                  Text(
                    '${factor.delta >= 0 ? '+' : ''}${factor.delta.toInt()}',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: factor.delta >= 0
                              ? VxColors.positive
                              : VxColors.negative,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Full saved evaluation view (results plus original inputs).
class IdeaDetailScreen extends StatelessWidget {
  const IdeaDetailScreen({super.key, required this.evaluationId});

  final int evaluationId;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final entity = app.evaluation(evaluationId);
    if (entity == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Idea details')),
        body: const ErrorState(message: 'This evaluation is no longer available.'),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(entity.ideaName),
        actions: [
          IconButton(
            tooltip: 'Share report',
            icon: const Icon(Icons.ios_share),
            onPressed: () => _share(context, entity),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(VxSpacing.md),
        children: [
          VxHero(
            eyebrow: 'SAVED EVALUATION',
            title: entity.ideaName,
            subtitle: entity.category,
            child: Row(
              children: [
                Text('${entity.viabilityScore.toInt()}/100',
                    style: Theme.of(context)
                        .textTheme
                        .displayMedium
                        ?.copyWith(color: Colors.white)),
                const Spacer(),
                VerdictPill(
                    label: entity.verdict,
                    color: VxColors.verdictColor(entity.verdict)),
              ],
            ),
          ),
          const SizedBox(height: VxSpacing.md),
          VxTonalCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                VxSectionHeader(title: 'Original inputs'),
                _DetailRow(label: 'Problem', value: entity.problemStatement),
                _DetailRow(label: 'Audience', value: entity.targetAudience),
                _DetailRow(label: 'Revenue', value: entity.revenueModel),
                _DetailRow(label: 'Budget', value: '₹${entity.budget.toInt()}'),
                _DetailRow(label: 'Team', value: '${entity.teamSize} people'),
              ],
            ),
          ),
          const SizedBox(height: VxSpacing.md),
          VxTonalCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                VxSectionHeader(title: 'Score breakdown'),
                const SizedBox(height: VxSpacing.sm),
                VxScoreBar(
                    label: 'Market demand',
                    value: entity.marketDemand,
                    color: VxColors.primary),
                const SizedBox(height: VxSpacing.md),
                VxScoreBar(
                    label: 'Pain-point gap',
                    value: entity.painPointGap,
                    color: VxColors.secondary),
                const SizedBox(height: VxSpacing.md),
                VxScoreBar(
                    label: 'Competition saturation',
                    value: entity.competitionSaturation,
                    color: VxColors.negativeBright),
                const SizedBox(height: VxSpacing.md),
                VxScoreBar(
                    label: 'Feasibility',
                    value: entity.feasibility,
                    color: VxColors.tertiary),
              ],
            ),
          ),
          const SizedBox(height: VxSpacing.md),
          VxTonalCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                VxSectionHeader(title: 'Recommendations'),
                ...entity.recommendations
                    .split('\n')
                    .where((line) => line.trim().isNotEmpty)
                    .map((line) => Padding(
                          padding: const EdgeInsets.only(bottom: VxSpacing.xs),
                          child: Text('• $line',
                              style: Theme.of(context).textTheme.bodySmall),
                        )),
              ],
            ),
          ),
          const SizedBox(height: VxSpacing.md),
          VxTonalCard(
            color: VxColors.brandSoft,
            child: Text(ViabilityEngine.formula,
                style: Theme.of(context).textTheme.bodySmall),
          ),
          const SizedBox(height: VxSpacing.lg),
          VxGradientButton(
            label: 'View result card',
            icon: Icons.speed,
            onPressed: () => context.go(VxRoutes.ideaResult(evaluationId)),
          ),
          const SizedBox(height: VxSpacing.lg),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: VxSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 86,
            child: Text(label,
                style: Theme.of(context)
                    .textTheme
                    .labelSmall
                    ?.copyWith(color: VxColors.muted)),
          ),
          Expanded(
            child: Text(value, style: Theme.of(context).textTheme.bodySmall),
          ),
        ],
      ),
    );
  }
}
