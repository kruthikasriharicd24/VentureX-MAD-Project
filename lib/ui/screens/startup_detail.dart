import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:venturex/core/designsystem/components.dart';
import 'package:venturex/core/routes.dart';
import 'package:venturex/data/cloud_models.dart';
import 'package:venturex/state/app_state.dart';
import 'package:venturex/state/discovery_state.dart';

/// Immersive startup detail: an editorial story plus real community feedback.
class StartupDetailScreen extends StatefulWidget {
  const StartupDetailScreen({super.key, required this.ideaId});

  final String ideaId;

  @override
  State<StartupDetailScreen> createState() => _StartupDetailScreenState();
}

class _StartupDetailScreenState extends State<StartupDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DiscoveryState>().open(widget.ideaId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<DiscoveryState>();
    final app = context.watch<AppState>();
    final idea = state.openIdea;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            backgroundColor: scheme.surface,
            surfaceTintColor: Colors.transparent,
            leading: IconButton(
              tooltip: 'Back',
              icon: const Icon(Icons.arrow_back),
              onPressed: () => context.canPop()
                  ? context.pop()
                  : context.go(VxRoutes.discover),
            ),
            actions: [
              IconButton(
                tooltip: idea?.isSaved == true ? 'Remove saved' : 'Save idea',
                icon: Icon(idea?.isSaved == true
                    ? Icons.bookmark
                    : Icons.bookmark_border),
                onPressed:
                    idea == null ? null : () => state.toggleSave(idea.id),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: idea == null
                  ? const DecoratedBox(
                      decoration:
                          BoxDecoration(gradient: VxColors.brandGradient),
                    )
                  : DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: VxColors.brandGradient,
                      ),
                      child: Stack(
                        children: [
                          Positioned(
                            right: -28,
                            top: -12,
                            child: VxBotanical(
                              size: 250,
                              color: Colors.white,
                              opacity: 0.24,
                              mirrored: true,
                            ),
                          ),
                          Positioned(
                            left: VxTokens.spaceLg,
                            right: VxTokens.spaceLg,
                            bottom: VxTokens.spaceLg,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  idea.category.toUpperCase(),
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(
                                          color: Colors.white
                                              .withValues(alpha: 0.82),
                                          letterSpacing: 1.4),
                                ),
                                const SizedBox(height: VxTokens.spaceXs),
                                Text(
                                  idea.title,
                                  style:
                                      VxType.hero(context, color: Colors.white),
                                ),
                                const SizedBox(height: VxTokens.spaceXs),
                                Text(
                                  idea.tagline.isEmpty
                                      ? idea.description
                                      : idea.tagline,
                                  maxLines: 2,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(
                                          color: Colors.white
                                              .withValues(alpha: 0.88)),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ),
        ],
        body: state.loading && idea == null
            ? const Center(
                child: SizedBox(
                  width: 260,
                  height: 180,
                  child: VxShimmer(width: 260, height: 180),
                ),
              )
            : idea == null
                ? VxErrorState(
                    message: state.error ?? 'This idea could not be loaded.',
                    onRetry: () => state.open(widget.ideaId),
                  )
                : ListView(
                    padding: const EdgeInsets.all(VxTokens.spaceMd),
                    children: [
                      _metrics(context, idea),
                      const SizedBox(height: VxTokens.spaceLg),
                      VxSectionHeader(
                        title: 'The idea',
                        subtitle: 'What it is and why it matters',
                        icon: Icons.auto_stories_outlined,
                      ),
                      const SizedBox(height: VxTokens.spaceSm),
                      VxTonalCard(
                        child: Text(
                          idea.description,
                          style:
                              Theme.of(context).textTheme.bodyLarge?.copyWith(
                                    height: 1.6,
                                  ),
                        ),
                      ),
                      const SizedBox(height: VxTokens.spaceMd),
                      _storyBlock(
                          context, 'Problem', idea.problem, Icons.help_outline),
                      _storyBlock(context, 'Solution', idea.solution,
                          Icons.lightbulb_outline),
                      _storyBlock(context, 'Target audience',
                          idea.targetAudience, Icons.people_outline),
                      if (idea.features.isNotEmpty) ...[
                        const SizedBox(height: VxTokens.spaceMd),
                        VxTonalCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              VxSectionHeader(
                                  title: 'Product features', icon: Icons.tune),
                              const SizedBox(height: VxTokens.spaceSm),
                              ...idea.features.map(
                                (feature) => Padding(
                                  padding: const EdgeInsets.symmetric(
                                      vertical: VxTokens.spaceXs),
                                  child: Row(
                                    children: [
                                      Icon(Icons.check,
                                          size: 16, color: scheme.primary),
                                      const SizedBox(width: VxTokens.spaceXs),
                                      Expanded(child: Text(feature)),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: VxTokens.spaceLg),
                      VxSectionHeader(
                        title: 'Community feedback',
                        subtitle:
                            '${state.reviews.length} reviews · synthetic records are labelled',
                        icon: Icons.forum_outlined,
                      ),
                      const SizedBox(height: VxTokens.spaceSm),
                      if (state.reviews.isEmpty)
                        VxEmptyState(
                          title: app.isReviewer
                              ? 'Be the first to review'
                              : 'No reviews yet',
                          message: app.isReviewer
                              ? 'Your structured feedback helps this founder decide what to build next.'
                              : 'Reviewer accounts submit structured feedback on published ideas.',
                          actionLabel: app.isReviewer ? 'Write a review' : null,
                          onAction: app.isReviewer
                              ? () =>
                                  context.go(VxRoutes.startupReview(idea.id))
                              : null,
                        )
                      else
                        ...state.reviews.map(
                          (review) => Padding(
                            padding:
                                const EdgeInsets.only(bottom: VxTokens.spaceSm),
                            child: VxTonalCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 16,
                                        backgroundColor:
                                            scheme.primaryContainer,
                                        child: Text(
                                          review.authorName.isNotEmpty
                                              ? review.authorName[0]
                                                  .toUpperCase()
                                              : 'M',
                                          style: TextStyle(
                                              color: scheme.onPrimaryContainer),
                                        ),
                                      ),
                                      const SizedBox(width: VxTokens.spaceSm),
                                      Expanded(
                                        child: Text(review.authorName,
                                            style: Theme.of(context)
                                                .textTheme
                                                .labelLarge),
                                      ),
                                      VxRatingBar(
                                          rating: review.rating.toDouble()),
                                    ],
                                  ),
                                  const SizedBox(height: VxTokens.spaceSm),
                                  Text(review.title,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium),
                                  if (review.isSynthetic) ...[
                                    const SizedBox(height: VxTokens.spaceXs),
                                    VxSentimentPill(
                                      label:
                                          'Synthetic sample · not a real customer quote',
                                      icon: Icons.science_outlined,
                                    ),
                                  ],
                                  const SizedBox(height: VxTokens.spaceXs),
                                  Text(review.body,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(
                                              color: VxTokens.muted(context))),
                                  if (review.strengths.isNotEmpty)
                                    _feedbackLine(context, 'Strengths',
                                        review.strengths, Icons.add),
                                  if (review.weaknesses.isNotEmpty)
                                    _feedbackLine(context, 'Weaknesses',
                                        review.weaknesses, Icons.remove),
                                  if (review.suggestion.isNotEmpty) ...[
                                    const SizedBox(height: VxTokens.spaceSm),
                                    Text(
                                      'Suggestion: ${review.suggestion}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: VxTokens.primary(context),
                                          ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: VxTokens.spaceLg),
                      if (app.isReviewer)
                        VxPrimaryButton(
                          label: 'Write structured feedback',
                          icon: Icons.rate_review_outlined,
                          onPressed: () =>
                              context.go(VxRoutes.startupReview(idea.id)),
                        )
                      else
                        Text(
                          'Structured feedback is submitted by Reviewer accounts. '
                          'Switch role from the profile menu if needed.',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: VxTokens.muted(context)),
                        ),
                      const SizedBox(height: VxTokens.spaceSm),
                    ],
                  ),
      ),
    );
  }

  Widget _metrics(BuildContext context, StartupIdea idea) => Row(
        children: [
          Expanded(
            child: VxMetricTile(
              value: idea.reviewCount.toString(),
              label: 'Reviews',
              icon: Icons.forum_outlined,
              color: VxTokens.primary(context),
            ),
          ),
          const SizedBox(width: VxTokens.spaceSm),
          Expanded(
            child: VxMetricTile(
              value: idea.averageRating == 0
                  ? '—'
                  : idea.averageRating.toStringAsFixed(1),
              label: 'Avg rating',
              icon: Icons.star_outline,
              color: VxTokens.warning(context),
            ),
          ),
          const SizedBox(width: VxTokens.spaceSm),
          Expanded(
            child: VxMetricTile(
              value: idea.sentiment > 0.15
                  ? 'Positive'
                  : idea.sentiment < -0.15
                      ? 'Needs work'
                      : 'Mixed',
              label: 'Signal',
              icon: Icons.show_chart,
              color: VxTokens.forSentiment(context, idea.sentiment),
            ),
          ),
        ],
      );

  Widget _storyBlock(
    BuildContext context,
    String title,
    String body,
    IconData icon,
  ) {
    if (body.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: VxTokens.spaceSm),
      child: VxTonalCard(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: VxTokens.spaceSm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: VxTokens.spaceXs),
                  Text(body,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: VxTokens.muted(context), height: 1.5)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _feedbackLine(
    BuildContext context,
    String label,
    List<String> values,
    IconData icon,
  ) =>
      Padding(
        padding: const EdgeInsets.only(top: VxTokens.spaceSm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 14, color: VxTokens.primary(context)),
                const SizedBox(width: VxTokens.spaceXs),
                Text(label, style: Theme.of(context).textTheme.labelSmall),
              ],
            ),
            const SizedBox(height: VxTokens.spaceXs),
            Wrap(
              spacing: VxTokens.spaceXs,
              runSpacing: VxTokens.spaceXs,
              children: [
                for (final value in values)
                  Chip(
                    label: Text(value),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
          ],
        ),
      );
}
