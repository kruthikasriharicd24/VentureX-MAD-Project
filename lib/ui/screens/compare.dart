import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:venturex/core/routes.dart';
import 'package:venturex/core/theme.dart';
import 'package:venturex/data/models.dart';
import 'package:venturex/state/app_state.dart';
import 'package:venturex/ui/widgets/design.dart';

class CompareScreen extends StatelessWidget {
  const CompareScreen({
    super.key,
    required this.firstId,
    required this.secondId,
  });

  final int firstId;
  final int secondId;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final first = app.evaluation(firstId);
    final second = app.evaluation(secondId);

    if (first == null || second == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Compare ideas')),
        body: const ErrorState(message: 'One of these evaluations is no longer available.'),
      );
    }

    final winner = first.viabilityScore >= second.viabilityScore ? first : second;
    final loser = identical(winner, first) ? second : first;
    final difference = (winner.viabilityScore - loser.viabilityScore).round();

    return Scaffold(
      appBar: AppBar(title: const Text('Compare ideas')),
      body: ListView(
        padding: const EdgeInsets.all(VxSpacing.md),
        children: [
          GradientCard(
            brush: VxColors.coolGradient,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('The stronger signal',
                    style: Theme.of(context)
                        .textTheme
                        .labelSmall
                        ?.copyWith(color: Colors.white.withValues(alpha: 0.8))),
                const SizedBox(height: VxSpacing.sm),
                Text(winner.ideaName,
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(color: Colors.white)),
                const SizedBox(height: VxSpacing.xs),
                Text(
                  difference == 0
                      ? 'Both ideas score the same — differentiate on execution.'
                      : '${winner.ideaName} leads by $difference points with a '
                          '${winner.verdict.toLowerCase()} verdict.',
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: Colors.white.withValues(alpha: 0.9)),
                ),
              ],
            ),
          ),
          const SizedBox(height: VxSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _IdeaColumn(entity: first)),
              const SizedBox(width: VxSpacing.sm),
              Expanded(child: _IdeaColumn(entity: second)),
            ],
          ),
          const SizedBox(height: VxSpacing.md),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHeading(
                    title: 'Score by factor',
                    subtitle: 'Higher is better for demand, gap and feasibility'),
                const SizedBox(height: VxSpacing.md),
                _CompareBar(
                  label: 'Market demand',
                  first: first.marketDemand,
                  second: second.marketDemand,
                  firstName: first.ideaName,
                  secondName: second.ideaName,
                ),
                _CompareBar(
                  label: 'Pain-point gap',
                  first: first.painPointGap,
                  second: second.painPointGap,
                  firstName: first.ideaName,
                  secondName: second.ideaName,
                ),
                _CompareBar(
                  label: 'Competition pressure',
                  first: first.competitionSaturation,
                  second: second.competitionSaturation,
                  firstName: first.ideaName,
                  secondName: second.ideaName,
                  lowerIsBetter: true,
                ),
                _CompareBar(
                  label: 'Feasibility',
                  first: first.feasibility,
                  second: second.feasibility,
                  firstName: first.ideaName,
                  secondName: second.ideaName,
                ),
              ],
            ),
          ),
          const SizedBox(height: VxSpacing.md),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHeading(title: 'What to do next'),
                const SizedBox(height: VxSpacing.sm),
                Text(
                  winner.verdict == 'Go'
                      ? 'Back ${winner.ideaName} with a small pilot and track real sign-ups.'
                      : winner.verdict == 'Tweak'
                          ? 'Refine ${winner.ideaName} around the top complaint before scaling.'
                          : 'Both ideas need sharper positioning; interview target users first.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: VxSpacing.lg),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => context.go(VxRoutes.ideaResult(firstId)),
                  icon: const Icon(Icons.speed, size: 17),
                  label: const Text('View first'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(46),
                    side: const BorderSide(color: VxColors.primary),
                    foregroundColor: VxColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: VxSpacing.sm),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => context.go(VxRoutes.ideaResult(secondId)),
                  icon: const Icon(Icons.speed, size: 17),
                  label: const Text('View second'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(46),
                    side: const BorderSide(color: VxColors.primary),
                    foregroundColor: VxColors.primary,
                  ),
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

class _IdeaColumn extends StatelessWidget {
  const _IdeaColumn({required this.entity});

  final EvaluationEntity entity;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      padding: const EdgeInsets.all(VxSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(entity.ideaName,
              style: Theme.of(context).textTheme.titleSmall,
              maxLines: 2,
              overflow: TextOverflow.ellipsis),
          const SizedBox(height: VxSpacing.xs),
          CategoryPill(category: entity.category),
          const SizedBox(height: VxSpacing.md),
          Text('${entity.viabilityScore.toInt()}',
              style: Theme.of(context).textTheme.displayMedium?.copyWith(
                    color: VxColors.verdictColor(entity.verdict),
                  )),
          VerdictPill(
            label: entity.verdict,
            color: VxColors.verdictColor(entity.verdict),
          ),
        ],
      ),
    );
  }
}

class _CompareBar extends StatelessWidget {
  const _CompareBar({
    required this.label,
    required this.first,
    required this.second,
    required this.firstName,
    required this.secondName,
    this.lowerIsBetter = false,
  });

  final String label;
  final double first;
  final double second;
  final String firstName;
  final String secondName;
  final bool lowerIsBetter;

  @override
  Widget build(BuildContext context) {
    final firstWins = lowerIsBetter ? first < second : first > second;
    return Padding(
      padding: const EdgeInsets.only(bottom: VxSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelMedium),
          const SizedBox(height: VxSpacing.sm),
          Row(
            children: [
              SizedBox(
                width: 58,
                child: Text(firstName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall),
              ),
              const SizedBox(width: VxSpacing.sm),
              Expanded(
                child: ScoreBar(
                    label: '',
                    value: first,
                    color: firstWins ? VxColors.primary : VxColors.muted),
              ),
              const SizedBox(width: VxSpacing.sm),
              Text('${first.toInt()}',
                  style: Theme.of(context).textTheme.labelMedium),
            ],
          ),
          const SizedBox(height: VxSpacing.sm),
          Row(
            children: [
              SizedBox(
                width: 58,
                child: Text(secondName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall),
              ),
              const SizedBox(width: VxSpacing.sm),
              Expanded(
                child: ScoreBar(
                    label: '',
                    value: second,
                    color: !firstWins ? VxColors.secondary : VxColors.muted),
              ),
              const SizedBox(width: VxSpacing.sm),
              Text('${second.toInt()}',
                  style: Theme.of(context).textTheme.labelMedium),
            ],
          ),
        ],
      ),
    );
  }
}
