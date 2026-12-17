import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:venturex/core/analytics_cache.dart';
import 'package:venturex/core/designsystem/components.dart';
import 'package:venturex/core/routes.dart';
import 'package:venturex/core/settings_store.dart';
import 'package:venturex/data/models.dart';
import 'package:venturex/logic/sentiment.dart';
import 'package:venturex/logic/trends.dart';
import 'package:venturex/state/app_state.dart';
import 'package:venturex/ui/widgets/chart.dart';
import 'package:venturex/ui/widgets/design.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final app = context.read<AppState>();
    final settings = context.read<SettingsStore>();
    final analytics = context.read<AnalyticsCoordinator>();
    final data = context.select<AppState, DashboardData>(
      (state) => state.dashboard(),
    );
    final companies = context.select<AppState, List<CompanyEntity>>(
      (state) => state.companies,
    );
    final name = context.select<AppState, String>(
      (state) => state.user?.displayName.split(' ').first ?? 'Founder',
    );
    final topCategory = data.trends.isEmpty
        ? null
        : data.trends
            .reduce((a, b) => a.averageSentiment > b.averageSentiment ? a : b);
    final wide = MediaQuery.sizeOf(context).width >= 1000;

    Future<void> refresh() async {
      await analytics.refreshNow(app.repository.database);
      await app.repository.refresh();
    }

    final charts = <Widget>[
      _sentimentCard(context, data, topCategory),
      _momentumCard(context, data),
    ];

    return VxRefreshable(
      onRefresh: refresh,
      child: ListView(
        padding: const EdgeInsets.all(VxTokens.spaceMd),
        children: [
          Center(
            child: ConstrainedBox(
              constraints:
                  const BoxConstraints(maxWidth: VxTokens.maxContentWidth),
              child: VxStagger(
                children: [
                  VxHero(
                    eyebrow: 'Community signals · VentureX',
                    title: '${_greeting()}, $name',
                    subtitle: _heroSubtitle(settings),
                    child: Wrap(
                      spacing: VxTokens.spaceSm,
                      runSpacing: VxTokens.spaceSm,
                      children: [
                        ConstrainedBox(
                          constraints: const BoxConstraints(
                              minWidth: 160, maxWidth: 220),
                          child: SizedBox(
                            height: VxTokens.hitTarget,
                            child: OutlinedButton.icon(
                              onPressed: () => context.go(VxRoutes.evaluate),
                              icon:
                                  const Icon(Icons.lightbulb_outline, size: 17),
                              label: const Text('Evaluate idea'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: VxTokens.onBrand(context),
                                side: BorderSide(
                                    color: VxTokens.onBrand(context)
                                        .withValues(alpha: 0.7)),
                                shape: RoundedRectangleBorder(
                                    borderRadius: VxRadius.mdAll),
                              ),
                            ),
                          ),
                        ),
                        ConstrainedBox(
                          constraints: const BoxConstraints(
                              minWidth: 160, maxWidth: 220),
                          child: SizedBox(
                            height: VxTokens.hitTarget,
                            child: OutlinedButton.icon(
                              onPressed: () => context.go(VxRoutes.companies),
                              icon:
                                  const Icon(Icons.business_outlined, size: 17),
                              label: const Text('Browse companies'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: VxTokens.onBrand(context),
                                side: BorderSide(
                                    color: VxTokens.onBrand(context)
                                        .withValues(alpha: 0.7)),
                                shape: RoundedRectangleBorder(
                                    borderRadius: VxRadius.mdAll),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  _decisionDesk(context, data, topCategory),
                  _metrics(context, data, wide),
                  if (wide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: charts[0]),
                        const SizedBox(width: VxTokens.spaceMd),
                        Expanded(child: charts[1]),
                      ],
                    )
                  else
                    Column(
                      children: [
                        charts[0],
                        const SizedBox(height: VxTokens.spaceMd),
                        charts[1],
                      ],
                    ),
                  ValueListenableBuilder<List<int>>(
                    valueListenable: settings.watchlist,
                    builder: (context, watched, _) =>
                        _watchlist(context, app, companies, watched),
                  ),
                  const SizedBox(height: VxTokens.spaceMd),
                  _latestFeedback(context, companies, data),
                  const SizedBox(height: VxTokens.spaceLg),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _heroSubtitle(SettingsStore settings) {
    final base = 'Turn community feedback into a clear next decision.';
    final updated = settings.lastUpdated.value;
    return updated == null ? base : '$base\nAnalytics last updated: $updated';
  }

  /// A single, glanceable decision brief. It replaces the old "stats first"
  /// homepage with a product-grade command centre that leads with the answer.
  Widget _decisionDesk(
    BuildContext context,
    DashboardData data,
    CategoryTrend? topCategory,
  ) {
    final score = data.averageViability.round().clamp(0, 100);
    final positive = data.sentimentMomentum >= 0;
    final verdict = score >= 70
        ? 'GO'
        : score >= 50
            ? 'TWEAK'
            : 'RECONSIDER';
    final verdictColor = VxTokens.forVerdict(context, verdict);

    return VxTonalCard(
      padding: const EdgeInsets.all(VxTokens.spaceLg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 108,
            height: 108,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: score / 100,
                  strokeWidth: 9,
                  backgroundColor: verdictColor.withValues(alpha: 0.14),
                  valueColor: AlwaysStoppedAnimation<Color>(verdictColor),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$score',
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w900),
                    ),
                    Text('AVG SCORE',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: VxTokens.muted(context),
                              letterSpacing: 0.8,
                            )),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: VxTokens.spaceLg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('Decision desk',
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                )),
                    const SizedBox(width: VxTokens.spaceSm),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: verdictColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(VxRadius.pill),
                      ),
                      child: Text(
                        verdict,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: verdictColor,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.8,
                            ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: VxTokens.spaceSm),
                Text(
                  'Your ${data.evaluationCount} saved ideas average $score / 100. '
                  'Evidence comes from ${data.totalReviews} stored reviews — '
                  'every signal stays explainable.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: VxTokens.muted(context),
                      ),
                ),
                const SizedBox(height: VxTokens.spaceMd),
                Wrap(
                  spacing: VxTokens.spaceSm,
                  runSpacing: VxTokens.spaceSm,
                  children: [
                    VxSentimentPill(
                      label: topCategory == null
                          ? 'No category signal'
                          : '${topCategory.category} strongest',
                      score: topCategory?.averageSentiment ?? 0,
                    ),
                    VxSentimentPill(
                      label: positive ? 'Momentum rising' : 'Momentum cooling',
                      score: data.sentimentMomentum,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _metrics(BuildContext context, DashboardData data, bool wide) {
    final columns = wide ? 4 : 2;
    final tiles = <Widget>[
      VxMetricTile(
        value: '${data.totalCompanies}',
        label: 'Companies',
        icon: Icons.business,
        color: VxTokens.primary(context),
      ),
      VxMetricTile(
        value: '${data.totalReviews}',
        label: 'Reviews',
        icon: Icons.rate_review,
        color: VxTokens.warning(context),
      ),
      VxMetricTile(
        value: '${data.evaluationCount}',
        label: 'Evaluations',
        icon: Icons.analytics,
        color: VxTokens.positive(context),
      ),
      VxMetricTile(
        value: data.averageViability.toInt().toString(),
        label: 'Avg. viability',
        icon: Icons.speed,
        color: VxTokens.warning(context),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final gap = VxTokens.spaceMd;
        final tileWidth =
            (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final tile in tiles)
              SizedBox(width: tileWidth, height: 144, child: tile),
          ],
        );
      },
    );
  }

  Widget _sentimentCard(
    BuildContext context,
    DashboardData data,
    CategoryTrend? topCategory,
  ) {
    return VxTonalCard(
      padding: const EdgeInsets.fromLTRB(
        VxTokens.spaceMd,
        VxTokens.spaceMd,
        VxTokens.spaceMd,
        VxTokens.spaceSm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          VxSectionHeader(
            icon: Icons.insert_chart_outlined,
            title: 'Customer feedback by category',
            subtitle: topCategory == null
                ? 'Summary of published reviews'
                : '${topCategory.category} leads at '
                    '${(topCategory.averageSentiment * 100).round()}%',
          ),
          const SizedBox(height: VxTokens.spaceSm),
          SentimentChart(trends: data.trends),
        ],
      ),
    );
  }

  Widget _momentumCard(BuildContext context, DashboardData data) {
    final momentum = data.sentimentMomentum;
    final values = <double>[
      for (final month in data.monthlySentiment) month.averageSentiment,
    ];

    return VxTonalCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          VxSectionHeader(
            icon: Icons.trending_up,
            title: 'Feedback over time',
            subtitle:
                '${MonthlyTrendAnalyzer.describe(data.sentimentMomentum)} · '
                '${momentum >= 0 ? '+' : ''}'
                '${(momentum * 100).toInt()} points',
          ),
          const SizedBox(height: VxTokens.spaceSm),
          VxSparkline(
            values: values,
            color: VxTokens.forSentiment(context, momentum),
            height: 64,
          ),
          const SizedBox(height: VxTokens.spaceXs),
          Row(
            children: [
              for (final month in data.monthlySentiment)
                Expanded(
                  child: Text(
                    month.shortLabel.split(' ').first,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context)
                        .textTheme
                        .labelSmall
                        ?.copyWith(color: VxTokens.muted(context)),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _watchlist(
    BuildContext context,
    AppState app,
    List<CompanyEntity> companies,
    List<int> watched,
  ) {
    final items = <CompanySummary>[];
    for (final id in watched) {
      if (!companies.any((company) => company.id == id)) continue;
      final summary = app.summaryFor(id);
      if (summary != null) items.add(summary);
      if (items.length == 4) break;
    }

    void browse() => context.go(VxRoutes.companies);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VxSectionHeader(
          icon: Icons.bookmark_border,
          title: 'Watchlist',
          subtitle: 'Companies you want to revisit',
          actionLabel: 'Browse companies',
          onAction: browse,
        ),
        const SizedBox(height: VxTokens.spaceSm),
        if (items.isEmpty)
          VxTonalCard(
            child: VxEmptyState(
              title: 'Your watchlist is empty.',
              message:
                  'Bookmark a company from its detail page to keep it here.',
              icon: Icons.bookmark_border,
              actionLabel: 'Browse companies',
              onAction: browse,
            ),
          )
        else
          ...items.map(
            (summary) => Padding(
              key: ValueKey('watch-${summary.company.id}'),
              padding: const EdgeInsets.only(bottom: VxTokens.spaceSm),
              child: VxTonalCard(
                onTap: () =>
                    context.go(VxRoutes.companyDetail(summary.company.id)),
                child: Row(
                  children: [
                    CompanyAvatar(
                      name: summary.company.name,
                      category: summary.company.category,
                    ),
                    const SizedBox(width: VxTokens.spaceMd),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            summary.company.name,
                            style: VxType.cardTitle(context),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            summary.company.category,
                            style: VxType.caption(context),
                          ),
                          const SizedBox(height: VxTokens.spaceXs),
                          Wrap(
                            spacing: VxTokens.spaceSm,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              VxRatingBar(
                                  rating: summary.averageRating, size: 13),
                              VxSentimentPill(
                                label: SentimentScorer.label(summary.sentiment),
                                score: summary.sentiment,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      key: ValueKey('unwatch-${summary.company.id}'),
                      tooltip: 'Remove from watchlist',
                      icon: const Icon(Icons.bookmark),
                      color: VxTokens.primary(context),
                      onPressed: () => context
                          .read<SettingsStore>()
                          .toggleWatchlist(summary.company.id),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _latestFeedback(
    BuildContext context,
    List<CompanyEntity> companies,
    DashboardData data,
  ) {
    final reviews = data.recentReviews;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VxSectionHeader(
          icon: Icons.forum_outlined,
          title: 'Latest feedback',
          subtitle: 'Most recent feedback from the community',
          actionLabel: 'See all',
          onAction: () => context.go(VxRoutes.feedback),
        ),
        const SizedBox(height: VxTokens.spaceSm),
        if (reviews.isEmpty)
          VxTonalCard(
            child: VxEmptyState(
              title: 'No reviews yet.',
              message:
                  'Feedback you add will appear here as soon as it is saved.',
              icon: Icons.rate_review,
            ),
          )
        else
          ...reviews.map(
            (review) => Padding(
              key: ValueKey('review-${review.id}'),
              padding: const EdgeInsets.only(bottom: VxTokens.spaceSm),
              child: VxTonalCard(
                onTap: () =>
                    context.go(VxRoutes.companyDetail(review.companyId)),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CompanyAvatar(
                      name: _companyName(companies, review.companyId),
                      category: _companyCategory(companies, review.companyId),
                    ),
                    const SizedBox(width: VxTokens.spaceMd),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _companyName(companies, review.companyId),
                            style: VxType.cardTitle(context),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            review.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: VxType.caption(context),
                          ),
                          const SizedBox(height: VxTokens.spaceXs),
                          Wrap(
                            spacing: VxTokens.spaceSm,
                            runSpacing: VxTokens.spaceXs,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              VxRatingBar(
                                  rating: review.rating.toDouble(), size: 13),
                              VxSentimentPill(
                                label: SentimentScorer.label(
                                    review.sentimentScore),
                                score: review.sentimentScore,
                              ),
                              if (review.isSynthetic)
                                VxSentimentPill(
                                  label: 'Synthetic',
                                  icon: Icons.science_outlined,
                                ),
                            ],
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
    );
  }

  String _companyName(List<CompanyEntity> companies, int id) {
    for (final company in companies) {
      if (company.id == id) return company.name;
    }
    return 'Unknown company';
  }

  String _companyCategory(List<CompanyEntity> companies, int id) {
    for (final company in companies) {
      if (company.id == id) return company.category;
    }
    return 'SaaS';
  }
}
