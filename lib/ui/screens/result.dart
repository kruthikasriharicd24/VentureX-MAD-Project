import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import 'package:venturex/core/designsystem/components.dart';
import 'package:venturex/core/pdf_report.dart';
import 'package:venturex/core/routes.dart';
import 'package:venturex/data/models.dart';
import 'package:venturex/logic/area_analysis.dart';
import 'package:venturex/logic/aspects.dart';
import 'package:venturex/logic/report.dart';
import 'package:venturex/state/app_state.dart';
import 'package:venturex/state/discovery_state.dart';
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

void _goBack(BuildContext context) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go(VxRoutes.history);
  }
}

class _ScoreNarrative {
  static const _market = 'Market demand';
  static const _problem = 'Problem match';
  static const _standOut = 'Room to stand out';
  static const _readiness = 'Build readiness';

  static List<(String, double)> scores(EvaluationEntity entity) => [
        (_market, entity.marketDemand),
        (_problem, entity.painPointGap),
        (_standOut, 100 - entity.competitionSaturation),
        (_readiness, entity.feasibility),
      ];

  static String verdict(EvaluationEntity entity) {
    final ordered = scores(entity)..sort((a, b) => a.$2.compareTo(b.$2));
    final lowest = ordered.first;
    final strongest = ordered.last;
    return switch (entity.verdict) {
      'Go' =>
        'Your strongest area is ${strongest.$1} (${strongest.$2.toInt()}/100). Test the idea with a small group of customers.',
      'Tweak' =>
        'Start by improving ${lowest.$1} (${lowest.$2.toInt()}/100); it has the most room to improve.',
      _ =>
        'Before investing, work on ${lowest.$1} (${lowest.$2.toInt()}/100), your lowest-scoring area.',
    };
  }

  static String explanation(EvaluationEntity entity, String label) {
    switch (label) {
      case _market:
        return entity.categoryReviewCount < 0
            ? 'This older report does not include the review count.'
            : entity.categoryReviewCount == 0
                ? 'There were no published reviews in this category to help judge interest.'
                : 'Based on feedback from ${entity.categoryReviewCount} published reviews in this category.';
      case _problem:
        return entity.negativeReviewCount < 0
            ? 'This older report does not include the review count.'
            : entity.negativeReviewCount == 0
                ? 'There were no published complaints to compare with the problem you described.'
                : 'We compared your problem with feedback from ${entity.negativeReviewCount} published reviews.';
      case _standOut:
        return ReportFormatter.competitors(entity).isEmpty
            ? 'There were no similar published ideas to compare with yours.'
            : 'Compared your idea with similar published ideas. A higher score means fewer close matches in our records.';
      default:
        return 'Based on the budget, team size, people you want to serve, and how you plan to earn money.';
    }
  }
}

Widget _explainedScore(
  BuildContext context,
  EvaluationEntity entity, {
  required String label,
  required double value,
  required Color color,
}) =>
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        VxScoreBar(label: label, value: value, color: color),
        const SizedBox(height: VxSpacing.xs),
        Text(
          _ScoreNarrative.explanation(entity, label),
          style: Theme.of(context)
              .textTheme
              .bodySmall
              ?.copyWith(color: VxColors.muted),
        ),
      ],
    );

class ResultScreen extends StatelessWidget {
  const ResultScreen({super.key, required this.evaluationId});

  final int evaluationId;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final entity = app.evaluation(evaluationId);
    if (entity == null) {
      return Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Back',
            icon: const Icon(Icons.arrow_back),
            onPressed: () => _goBack(context),
          ),
          title: const Text('Result'),
        ),
        body: const ErrorState(
            message: 'This evaluation is no longer available.'),
      );
    }
    final color = VxColors.verdictColor(entity.verdict);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back),
          onPressed: () => _goBack(context),
        ),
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
                  _ScoreNarrative.verdict(entity),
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
                      'Problem',
                      'Stand out',
                      'Build',
                    ],
                    series: [
                      [
                        entity.marketDemand,
                        entity.painPointGap,
                        100 - entity.competitionSaturation,
                        entity.feasibility,
                      ],
                    ],
                    colors: [color],
                    maxValue: 100,
                    size: 220,
                  ),
                ),
                const SizedBox(height: VxSpacing.md),
                _explainedScore(context, entity,
                    label: 'Market demand',
                    value: entity.marketDemand,
                    color: VxColors.primary),
                const SizedBox(height: VxSpacing.md),
                _explainedScore(context, entity,
                    label: 'Problem match',
                    value: entity.painPointGap,
                    color: VxColors.secondary),
                const SizedBox(height: VxSpacing.md),
                _explainedScore(context, entity,
                    label: 'Room to stand out',
                    value: 100 - entity.competitionSaturation,
                    color: VxColors.negativeBright),
                const SizedBox(height: VxSpacing.md),
                _explainedScore(context, entity,
                    label: 'Build readiness',
                    value: entity.feasibility,
                    color: VxColors.tertiary),
              ],
            ),
          ),
          const SizedBox(height: VxSpacing.md),
          _IdeaRegionRecommendation(evaluation: entity),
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
                    title: 'Recommendations',
                    subtitle: 'Based on stored evidence'),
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
                                  color: VxColors.primary,
                                  shape: BoxShape.circle),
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
          const SizedBox(height: VxSpacing.lg),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () =>
                      context.push(VxRoutes.ideaDetail(evaluationId)),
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
          OutlinedButton.icon(
            onPressed: () => context.push(
              '${VxRoutes.areas}?evaluationId=$evaluationId',
            ),
            icon: const Icon(Icons.location_city_outlined),
            label: const Text('View city recommendations'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              foregroundColor: VxColors.primary,
            ),
          ),
          const SizedBox(height: VxSpacing.lg),
        ],
      ),
    );
  }
}

class _IdeaRegionRecommendation extends StatefulWidget {
  const _IdeaRegionRecommendation({required this.evaluation});

  final EvaluationEntity evaluation;

  @override
  State<_IdeaRegionRecommendation> createState() =>
      _IdeaRegionRecommendationState();
}

class _IdeaRegionRecommendationState extends State<_IdeaRegionRecommendation> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final discovery = context.read<DiscoveryState>();
      if (discovery.areaIdeas.isEmpty && !discovery.areaLoading) {
        unawaited(discovery.loadAreaEvidence());
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final discovery = context.watch<DiscoveryState>();
    final regions = AreaIdeaAnalyzer.compareIndiaCities(
      widget.evaluation,
      discovery.areaIdeas,
    ).where((signal) => signal.score != null).take(3).toList();

    return VxTonalCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const VxSectionHeader(
            title: 'Where your idea may fit best',
            subtitle:
                'Suggested automatically from published ideas and reviews',
            icon: Icons.location_on_outlined,
          ),
          const SizedBox(height: VxSpacing.sm),
          if (discovery.areaLoading && discovery.areaIdeas.isEmpty)
            const LinearProgressIndicator()
          else if (discovery.areaError != null && discovery.areaIdeas.isEmpty)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Could not load location data: ${discovery.areaError}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                TextButton.icon(
                  onPressed: () => unawaited(discovery.loadAreaEvidence()),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Try again'),
                ),
              ],
            )
          else if (regions.isEmpty)
            Text(
              'There is not enough published city feedback in this category to suggest a region yet. You do not need to enter a location.',
              style: Theme.of(context).textTheme.bodySmall,
            )
          else ...[
            Text(
              'These are the strongest matches in the available records, not a guarantee of success.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: VxSpacing.sm),
            for (var index = 0; index < regions.length; index++)
              Padding(
                padding: const EdgeInsets.only(bottom: VxSpacing.xs),
                child: Row(
                  children: [
                    Icon(
                      index == 0 ? Icons.place : Icons.location_city_outlined,
                      size: 18,
                      color: VxTokens.primary(context),
                    ),
                    const SizedBox(width: VxSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            regions[index].label,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          Text(
                            '${regions[index].ideaCount} published ideas · ${regions[index].reviewCount} reviews',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${regions[index].score!.round()}/100',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            color: VxTokens.primary(context),
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ],
                ),
              ),
          ],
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
              subtitle: 'Published startups with similar idea descriptions'),
          const SizedBox(height: VxSpacing.sm),
          if (competitors.isEmpty) const Text('No comparable companies found.'),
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
                              entry.value.category,
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(color: VxColors.muted),
                            ),
                          ],
                        ),
                      ),
                      Text('Similar',
                          style:
                              Theme.of(context).textTheme.labelMedium?.copyWith(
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
              title: 'Common complaints',
              subtitle: 'From published reviews in this category'),
          const SizedBox(height: VxSpacing.sm),
          if (points.isEmpty)
            const Text('No verified reviewer feedback in this category yet.'),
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
                        '${entry.value.mentions} mentions',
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
    return VxTonalCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.gps_fixed, size: 18, color: VxColors.primary),
              const SizedBox(width: VxSpacing.sm),
              Text('Score range',
                  style: Theme.of(context).textTheme.titleSmall),
            ],
          ),
          const SizedBox(height: VxSpacing.sm),
          Text(
            'The estimate is ${entity.confidenceLow.round()}–${entity.confidenceHigh.round()} / 100 based on the information available. It is a guide, not a chance of success.',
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
            subtitle: 'Patterns in published feedback for this category',
          ),
          const SizedBox(height: VxSpacing.sm),
          if (themes.isEmpty)
            const Text('No verified reviewer feedback in this category yet.'),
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
                        Text('${theme.mentions} mentions',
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
            title: 'What could improve the score',
            subtitle: 'Estimated effect of changing one detail at a time',
          ),
          const SizedBox(height: VxSpacing.sm),
          if (factors.isEmpty)
            const Text('No input comparison is available for this report.'),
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
                    '${factor.delta >= 0 ? '+' : ''}${factor.delta.toInt()} pts',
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
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Back',
            icon: const Icon(Icons.arrow_back),
            onPressed: () => _goBack(context),
          ),
          title: const Text('Idea details'),
        ),
        body: const ErrorState(
            message: 'This evaluation is no longer available.'),
      );
    }
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back),
          onPressed: () => _goBack(context),
        ),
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
          _IdeaRegionRecommendation(evaluation: entity),
          const SizedBox(height: VxSpacing.md),
          VxTonalCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                VxSectionHeader(title: 'Score breakdown'),
                const SizedBox(height: VxSpacing.sm),
                _explainedScore(context, entity,
                    label: 'Market demand',
                    value: entity.marketDemand,
                    color: VxColors.primary),
                const SizedBox(height: VxSpacing.md),
                _explainedScore(context, entity,
                    label: 'Problem match',
                    value: entity.painPointGap,
                    color: VxColors.secondary),
                const SizedBox(height: VxSpacing.md),
                _explainedScore(context, entity,
                    label: 'Room to stand out',
                    value: 100 - entity.competitionSaturation,
                    color: VxColors.negativeBright),
                const SizedBox(height: VxSpacing.md),
                _explainedScore(context, entity,
                    label: 'Build readiness',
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
          const SizedBox(height: VxSpacing.lg),
          VxGradientButton(
            label: 'View result card',
            icon: Icons.speed,
            onPressed: () => context.push(VxRoutes.ideaResult(evaluationId)),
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
