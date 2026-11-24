import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import 'package:venturex/core/routes.dart';
import 'package:venturex/core/theme.dart';
import 'package:venturex/data/models.dart';
import 'package:venturex/logic/aspects.dart';
import 'package:venturex/logic/report.dart';
import 'package:venturex/logic/viability.dart';
import 'package:venturex/state/app_state.dart';
import 'package:venturex/ui/widgets/design.dart';

void _share(EvaluationEntity entity) {
  SharePlus.instance.share(
    ShareParams(
      text: ReportFormatter.asText(entity),
      subject: 'VentureX report — ${entity.ideaName}',
    ),
  );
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
            onPressed: () => _share(entity),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(VxSpacing.md),
        children: [
          GradientCard(
            brush: VxColors.coolGradient,
            child: Column(
              children: [
                Text('${entity.ideaName} · ${entity.category}',
                    style: Theme.of(context)
                        .textTheme
                        .labelSmall
                        ?.copyWith(color: Colors.white.withValues(alpha: 0.8))),
                const SizedBox(height: VxSpacing.sm),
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
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHeading(
                  title: 'Score breakdown',
                  subtitle: 'Every number has a reason',
                ),
                const SizedBox(height: VxSpacing.md),
                ScoreBar(
                    label: 'Market demand',
                    value: entity.marketDemand,
                    color: VxColors.primary),
                const SizedBox(height: VxSpacing.md),
                ScoreBar(
                    label: 'Pain-point gap',
                    value: entity.painPointGap,
                    color: VxColors.secondary),
                const SizedBox(height: VxSpacing.md),
                ScoreBar(
                    label: 'Competition saturation',
                    value: entity.competitionSaturation,
                    color: VxColors.negativeBright),
                const SizedBox(height: VxSpacing.md),
                ScoreBar(
                    label: 'Feasibility',
                    value: entity.feasibility,
                    color: VxColors.tertiary),
              ],
            ),
          ),
          const SizedBox(height: VxSpacing.md),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHeading(
                    title: 'Recommendations', subtitle: 'Based on local evidence'),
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
          SectionCard(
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
                  onPressed: () => _share(entity),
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
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeading(
              title: 'Closest competitors',
              subtitle: 'TF-IDF similarity to your idea text'),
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
                            Text(entry.value.category,
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(color: VxColors.muted)),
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
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeading(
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
            onPressed: () => _share(entity),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(VxSpacing.md),
        children: [
          GradientCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CategoryPill(category: entity.category),
                const SizedBox(height: VxSpacing.md),
                Row(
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
              ],
            ),
          ),
          const SizedBox(height: VxSpacing.md),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHeading(title: 'Original inputs'),
                _DetailRow(label: 'Problem', value: entity.problemStatement),
                _DetailRow(label: 'Audience', value: entity.targetAudience),
                _DetailRow(label: 'Revenue', value: entity.revenueModel),
                _DetailRow(label: 'Budget', value: '₹${entity.budget.toInt()}'),
                _DetailRow(label: 'Team', value: '${entity.teamSize} people'),
              ],
            ),
          ),
          const SizedBox(height: VxSpacing.md),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHeading(title: 'Score breakdown'),
                const SizedBox(height: VxSpacing.sm),
                ScoreBar(
                    label: 'Market demand',
                    value: entity.marketDemand,
                    color: VxColors.primary),
                const SizedBox(height: VxSpacing.md),
                ScoreBar(
                    label: 'Pain-point gap',
                    value: entity.painPointGap,
                    color: VxColors.secondary),
                const SizedBox(height: VxSpacing.md),
                ScoreBar(
                    label: 'Competition saturation',
                    value: entity.competitionSaturation,
                    color: VxColors.negativeBright),
                const SizedBox(height: VxSpacing.md),
                ScoreBar(
                    label: 'Feasibility',
                    value: entity.feasibility,
                    color: VxColors.tertiary),
              ],
            ),
          ),
          const SizedBox(height: VxSpacing.md),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHeading(title: 'Recommendations'),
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
          SectionCard(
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
