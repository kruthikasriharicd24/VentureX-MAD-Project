import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:venturex/core/designsystem/components.dart';
import 'package:venturex/core/routes.dart';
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
        body: const VxErrorState(
            message: 'One of these evaluations is no longer available.'),
      );
    }

    final winner = first.viabilityScore >= second.viabilityScore ? first : second;
    final loser = identical(winner, first) ? second : first;
    final difference = (winner.viabilityScore - loser.viabilityScore).round();
    final wide = MediaQuery.sizeOf(context).width >= 1000;

    return Scaffold(
      appBar: AppBar(title: const Text('Compare ideas')),
      body: ListView(
        padding: const EdgeInsets.all(VxTokens.spaceMd),
        children: [
          Center(
            child: ConstrainedBox(
              constraints:
                  const BoxConstraints(maxWidth: VxTokens.maxContentWidth),
              child: VxStagger(
                children: [
                  VxHero(
                    eyebrow: 'The stronger signal',
                    title: winner.ideaName,
                    subtitle: difference == 0
                        ? 'Both ideas score the same — differentiate on execution.'
                        : '${winner.ideaName} leads by $difference points with a '
                            '${winner.verdict.toLowerCase()} verdict.',
                    gradient: VxColors.coolGradient,
                    child: VerdictPill(
                      label: winner.verdict,
                      color: VxColors.verdictColor(winner.verdict),
                    ),
                  ),
                  const SizedBox(height: VxTokens.spaceMd),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _ideaCard(context, first)),
                      const SizedBox(width: VxTokens.spaceSm),
                      Expanded(child: _ideaCard(context, second)),
                    ],
                  ),
                  const SizedBox(height: VxTokens.spaceMd),
                  if (wide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _radarCard(context, first, second, wide),
                        ),
                        const SizedBox(width: VxTokens.spaceMd),
                        Expanded(child: _factorCard(context, first, second)),
                      ],
                    )
                  else
                    Column(
                      children: [
                        _radarCard(context, first, second, wide),
                        const SizedBox(height: VxTokens.spaceMd),
                        _factorCard(context, first, second),
                      ],
                    ),
                  const SizedBox(height: VxTokens.spaceMd),
                  VxTonalCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        VxSectionHeader(
                          icon: Icons.north_east,
                          title: 'What to do next',
                        ),
                        Text(
                          winner.verdict == 'Go'
                              ? 'Back ${winner.ideaName} with a small pilot and track real sign-ups.'
                              : winner.verdict == 'Tweak'
                                  ? 'Refine ${winner.ideaName} around the top complaint before scaling.'
                                  : 'Both ideas need sharper positioning; interview target users first.',
                          style: VxType.body(context),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: VxTokens.spaceLg),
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
                      const SizedBox(width: VxTokens.spaceSm),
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
                  const SizedBox(height: VxTokens.spaceLg),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _ideaCard(BuildContext context, EvaluationEntity entity) {
    return VxTonalCard(
      padding: const EdgeInsets.all(VxTokens.spaceMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            entity.ideaName,
            style: VxType.cardTitle(context),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: VxTokens.spaceXs),
          CategoryPill(category: entity.category),
          const SizedBox(height: VxTokens.spaceMd),
          Text(
            '${entity.viabilityScore.toInt()}',
            style: VxType.metric(context,
                color: VxColors.verdictColor(entity.verdict)),
          ),
          const SizedBox(height: VxTokens.spaceXs),
          VerdictPill(
            label: entity.verdict,
            color: VxColors.verdictColor(entity.verdict),
          ),
        ],
      ),
    );
  }

  Widget _radarCard(
    BuildContext context,
    EvaluationEntity first,
    EvaluationEntity second,
    bool wide,
  ) {
    return VxTonalCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          VxSectionHeader(
            icon: Icons.radar,
            title: 'Factor radar',
            subtitle: 'A balanced view of both ideas',
          ),
          Center(
            child: VxRadarChart(
              labels: const ['Demand', 'Gap', 'Competition', 'Feasibility'],
              series: [
                [
                  first.marketDemand,
                  first.painPointGap,
                  100 - first.competitionSaturation,
                  first.feasibility,
                ],
                [
                  second.marketDemand,
                  second.painPointGap,
                  100 - second.competitionSaturation,
                  second.feasibility,
                ],
              ],
              colors: const [VxColors.primary, VxColors.secondary],
              size: wide ? 280 : 230,
            ),
          ),
          const SizedBox(height: VxTokens.spaceXs),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: const BoxDecoration(
                    color: VxColors.primary, shape: BoxShape.circle),
              ),
              const SizedBox(width: VxTokens.spaceXs),
              Text(first.ideaName,
                  style: VxType.caption(context),
                  overflow: TextOverflow.ellipsis),
              const SizedBox(width: VxTokens.spaceMd),
              Container(
                width: 10,
                height: 10,
                decoration: const BoxDecoration(
                    color: VxColors.secondary, shape: BoxShape.circle),
              ),
              const SizedBox(width: VxTokens.spaceXs),
              Text(second.ideaName,
                  style: VxType.caption(context),
                  overflow: TextOverflow.ellipsis),
            ],
          ),
        ],
      ),
    );
  }

  Widget _factorCard(
    BuildContext context,
    EvaluationEntity first,
    EvaluationEntity second,
  ) {
    return VxTonalCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          VxSectionHeader(
            icon: Icons.insights_outlined,
            title: 'Score by factor',
            subtitle: 'Higher is better for demand, gap and feasibility',
          ),
          _factor(context, 'Market demand', first.marketDemand,
              second.marketDemand, first.ideaName, second.ideaName),
          _factor(context, 'Pain-point gap', first.painPointGap,
              second.painPointGap, first.ideaName, second.ideaName),
          _factor(context, 'Competition pressure', first.competitionSaturation,
              second.competitionSaturation, first.ideaName, second.ideaName,
              lowerIsBetter: true),
          _factor(context, 'Feasibility', first.feasibility, second.feasibility,
              first.ideaName, second.ideaName),
        ],
      ),
    );
  }

  Widget _factor(
    BuildContext context,
    String label,
    double first,
    double second,
    String firstName,
    String secondName, {
    bool lowerIsBetter = false,
  }) {
    final firstWins = lowerIsBetter ? first < second : first > second;
    return Padding(
      padding: const EdgeInsets.only(bottom: VxTokens.spaceMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label, style: VxType.label(context)),
          const SizedBox(height: VxTokens.spaceSm),
          VxScoreBar(
            label: firstName,
            value: first,
            color: firstWins ? VxColors.primary : VxColors.muted,
          ),
          const SizedBox(height: VxTokens.spaceSm),
          VxScoreBar(
            label: secondName,
            value: second,
            color: !firstWins ? VxColors.secondary : VxColors.muted,
          ),
        ],
      ),
    );
  }
}
