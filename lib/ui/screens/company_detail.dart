import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'package:venturex/core/designsystem/components.dart';
import 'package:venturex/core/routes.dart';
import 'package:venturex/core/settings_store.dart';
import 'package:venturex/data/models.dart';
import 'package:venturex/logic/aspects.dart';
import 'package:venturex/logic/sentiment.dart';
import 'package:venturex/state/app_state.dart';
import 'package:venturex/ui/widgets/design.dart';

class CompanyDetailScreen extends StatelessWidget {
  const CompanyDetailScreen({super.key, required this.companyId});

  final int companyId;

  String _date(int millis) => DateFormat('dd MMM yyyy')
      .format(DateTime.fromMillisecondsSinceEpoch(millis));

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final settings = context.read<SettingsStore>();
    final summary = app.summaryFor(companyId);

    if (summary == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Company')),
        body: const VxErrorState(message: 'This company no longer exists.'),
      );
    }

    final company = summary.company;
    final reviews = app.reviewsFor(companyId);
    final myReview =
        reviews.where((review) => review.userId == app.user?.id).toList();

    return Scaffold(
      body: VxRefreshable(
        onRefresh: app.repository.refresh,
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: 270,
              pinned: true,
              actions: [
                ValueListenableBuilder<List<int>>(
                  valueListenable: settings.watchlist,
                  builder: (context, watched, _) => IconButton(
                    key: ValueKey('watch-${company.id}'),
                    tooltip: watched.contains(company.id)
                        ? 'Remove from watchlist'
                        : 'Add to watchlist',
                    icon: Icon(
                      watched.contains(company.id)
                          ? Icons.bookmark
                          : Icons.bookmark_border,
                      color: VxTokens.onBrand(context),
                    ),
                    onPressed: () => settings.toggleWatchlist(company.id),
                  ),
                ),
              ],
              flexibleSpace: FlexibleSpaceBar(
                collapseMode: CollapseMode.pin,
                background: Container(
                  decoration:
                      const BoxDecoration(gradient: VxColors.brandGradient),
                  padding: const EdgeInsets.fromLTRB(
                      VxTokens.spaceMd, 64, VxTokens.spaceMd, VxTokens.spaceMd),
                  child: VxHero(
                    eyebrow: 'Company profile',
                    title: company.name,
                    subtitle: company.category,
                    gradient: VxColors.brandGradient,
                    height: 170,
                    child: Row(
                      children: [
                        CompanyAvatar(
                          name: company.name,
                          category: company.category,
                          diameter: 38,
                        ),
                        const SizedBox(width: VxTokens.spaceSm),
                        VxSentimentPill(
                          label: SentimentScorer.label(summary.sentiment),
                          score: summary.sentiment,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints:
                      const BoxConstraints(maxWidth: VxTokens.maxContentWidth),
                  child: Padding(
                    padding: const EdgeInsets.all(VxTokens.spaceMd),
                    child: VxStagger(
                      children: [
                        _aboutCard(
                            context, company.description, company.website),
                        const SizedBox(height: VxTokens.spaceMd),
                        _metrics(context, summary),
                        const SizedBox(height: VxTokens.spaceMd),
                        _sentimentCard(context, summary),
                        const SizedBox(height: VxTokens.spaceLg),
                        _reviews(context, app, reviews),
                        const SizedBox(height: 88),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(VxRoutes.reviewEditor(
            companyId, myReview.isEmpty ? 0 : myReview.first.id)),
        icon: Icon(myReview.isEmpty ? Icons.add : Icons.edit),
        label: Text(myReview.isEmpty ? 'Write a review' : 'Edit my review'),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
      ),
    );
  }

  Widget _aboutCard(BuildContext context, String description, String website) {
    return VxTonalCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(description, style: VxType.body(context)),
          if (website.isNotEmpty) ...[
            const SizedBox(height: VxTokens.spaceSm),
            Row(
              children: [
                Icon(Icons.link, size: 15, color: VxTokens.muted(context)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    website.replaceFirst(RegExp(r'^https?://'), ''),
                    style: VxType.caption(context, color: VxColors.primary),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _metrics(BuildContext context, CompanySummary summary) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final gap = VxTokens.spaceMd;
        final width = (constraints.maxWidth - gap) / 2;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            SizedBox(
              width: width,
              height: 144,
              child: VxMetricTile(
                value: summary.reviewCount == 0
                    ? '—'
                    : summary.averageRating.toStringAsFixed(1),
                label: 'Avg. rating',
                icon: Icons.star,
                color: VxColors.star,
              ),
            ),
            SizedBox(
              width: width,
              height: 144,
              child: VxMetricTile(
                value: '${summary.reviewCount}',
                label: 'Reviews',
                icon: Icons.rate_review,
                color: VxColors.tertiary,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _sentimentCard(BuildContext context, CompanySummary summary) {
    return VxTonalCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          VxSectionHeader(
            icon: Icons.sentiment_satisfied_alt_outlined,
            title: 'Review sentiment',
            subtitle: 'Aggregated from stored review text',
          ),
          const SizedBox(height: VxTokens.spaceMd),
          Row(
            children: [
              VxSentimentPill(
                label: SentimentScorer.label(summary.sentiment),
                score: summary.sentiment,
              ),
              const Spacer(),
              Text(
                '${(summary.sentiment * 100).round()}%',
                style: VxType.metric(context),
              ),
            ],
          ),
          const SizedBox(height: VxTokens.spaceMd),
          if (summary.positiveAspects.isEmpty &&
              summary.negativeAspects.isEmpty)
            Text('No aspects detected yet.', style: VxType.caption(context))
          else ...[
            _AspectRow(
              title: 'Praised',
              aspects: summary.positiveAspects,
              value: 0.62,
              icon: Icons.thumb_up_alt_outlined,
            ),
            if (summary.positiveAspects.isNotEmpty &&
                summary.negativeAspects.isNotEmpty)
              const SizedBox(height: VxTokens.spaceSm),
            _AspectRow(
              title: 'Complaints',
              aspects: summary.negativeAspects,
              value: -0.62,
              icon: Icons.thumb_down_alt_outlined,
            ),
          ],
        ],
      ),
    );
  }

  Widget _reviews(
    BuildContext context,
    AppState app,
    List<ReviewEntity> reviews,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VxSectionHeader(
          icon: Icons.reviews_outlined,
          title: 'Reviews',
          subtitle: '${reviews.length} from the community',
        ),
        const SizedBox(height: VxTokens.spaceSm),
        if (reviews.isEmpty)
          VxTonalCard(
            child: VxEmptyState(
              title: 'Be the first to review this company.',
              message:
                  'Your review helps other founders evaluate this company.',
              icon: Icons.rate_review,
            ),
          )
        else
          ...reviews.map(
            (review) => Padding(
              padding: const EdgeInsets.only(bottom: VxTokens.spaceSm),
              child: VxTonalCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(review.title,
                              style: VxType.cardTitle(context)),
                        ),
                        if (review.isSynthetic)
                          VxSentimentPill(
                            label: 'Synthetic',
                            icon: Icons.science_outlined,
                          ),
                        if (review.userId == app.user?.id)
                          PopupMenuButton<String>(
                            onSelected: (value) async {
                              if (value == 'edit') {
                                context.push(VxRoutes.reviewEditor(
                                    companyId, review.id));
                              } else {
                                final confirmed = await showDialog<bool>(
                                      context: context,
                                      builder: (dialogContext) => AlertDialog(
                                        title: const Text('Delete review?'),
                                        content: const Text(
                                            'This cannot be undone.'),
                                        actions: [
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.of(dialogContext)
                                                    .pop(false),
                                            child: const Text('Cancel'),
                                          ),
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.of(dialogContext)
                                                    .pop(true),
                                            child: const Text('Delete'),
                                          ),
                                        ],
                                      ),
                                    ) ??
                                    false;
                                if (confirmed) {
                                  await app.deleteReview(review.id);
                                }
                              }
                            },
                            itemBuilder: (context) => const [
                              PopupMenuItem(value: 'edit', child: Text('Edit')),
                              PopupMenuItem(
                                  value: 'delete', child: Text('Delete')),
                            ],
                          ),
                      ],
                    ),
                    const SizedBox(height: VxTokens.spaceXs),
                    Wrap(
                      spacing: VxTokens.spaceSm,
                      runSpacing: VxTokens.spaceXs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        VxRatingBar(rating: review.rating.toDouble(), size: 13),
                        VxSentimentPill(
                          label: SentimentScorer.label(review.sentimentScore),
                          score: review.sentimentScore,
                        ),
                        Text(_date(review.createdAt),
                            style: VxType.caption(context,
                                color: VxTokens.muted(context))),
                      ],
                    ),
                    const SizedBox(height: VxTokens.spaceSm),
                    Text(review.text, style: VxType.caption(context)),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _AspectRow extends StatelessWidget {
  const _AspectRow({
    required this.title,
    required this.aspects,
    required this.value,
    required this.icon,
  });

  final String title;
  final List<String> aspects;
  final double value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    if (aspects.isEmpty) return const SizedBox();
    final color =
        value >= 0 ? VxTokens.positive(context) : VxTokens.negative(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.10),
                borderRadius: VxRadius.smAll,
              ),
              child: Icon(icon, color: color, size: 16),
            ),
            const SizedBox(width: VxTokens.spaceSm),
            Text(title, style: VxType.label(context)),
          ],
        ),
        const SizedBox(height: VxTokens.spaceXs),
        VxAspectHeatmap(
          values: {
            for (final aspect in aspects) AspectExtractor.label(aspect): value,
          },
        ),
      ],
    );
  }
}
