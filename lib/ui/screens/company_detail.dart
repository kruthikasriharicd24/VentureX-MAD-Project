import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'package:venturex/core/routes.dart';
import 'package:venturex/core/theme.dart';
import 'package:venturex/logic/aspects.dart';
import 'package:venturex/logic/sentiment.dart';
import 'package:venturex/state/app_state.dart';
import 'package:venturex/ui/widgets/design.dart';

class CompanyDetailScreen extends StatelessWidget {
  const CompanyDetailScreen({super.key, required this.companyId});

  final int companyId;

  String _date(int millis) =>
      DateFormat('dd MMM yyyy').format(DateTime.fromMillisecondsSinceEpoch(millis));

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final summary = app.summaryFor(companyId);

    if (summary == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Company')),
        body: const ErrorState(message: 'This company no longer exists.'),
      );
    }

    final company = summary.company;
    final reviews = app.reviewsFor(companyId);
    final myReview = reviews
        .where((review) => review.userId == app.user?.id)
        .toList();

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 208,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(gradient: VxColors.coolGradient),
                padding: const EdgeInsets.fromLTRB(VxSpacing.md, 72, VxSpacing.md, VxSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        CompanyAvatar(
                          name: company.name,
                          category: company.category,
                          diameter: 50,
                        ),
                        const SizedBox(width: VxSpacing.md),
                        Expanded(
                          child: Text(
                            company.name,
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: VxSpacing.sm),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(50),
                      ),
                      child: Text(company.category,
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              )),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(VxSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(company.description,
                            style: Theme.of(context).textTheme.bodyMedium),
                        if (company.website.isNotEmpty) ...[
                          const SizedBox(height: VxSpacing.sm),
                          Row(
                            children: [
                              const Icon(Icons.link, size: 15, color: VxColors.muted),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  company.website.replaceFirst(RegExp(r'^https?://'), ''),
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(color: VxColors.primary),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: VxSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: StatCard(
                          label: 'Avg. rating',
                          value: summary.reviewCount == 0
                              ? '—'
                              : summary.averageRating.toStringAsFixed(1),
                          icon: Icons.star,
                          color: VxColors.star,
                        ),
                      ),
                      const SizedBox(width: VxSpacing.md),
                      Expanded(
                        child: StatCard(
                          label: 'Reviews',
                          value: '${summary.reviewCount}',
                          icon: Icons.rate_review,
                          color: VxColors.tertiary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: VxSpacing.md),
                  SectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SectionHeading(
                          title: 'Review sentiment',
                          subtitle: 'Aggregated from local review text',
                        ),
                        const SizedBox(height: VxSpacing.md),
                        Row(
                          children: [
                            SentimentBadge(
                              label: SentimentScorer.label(summary.sentiment),
                              score: summary.sentiment,
                            ),
                            const Spacer(),
                            Text(
                              '${(summary.sentiment * 100).round()}%',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ],
                        ),
                        const SizedBox(height: VxSpacing.md),
                        if (summary.positiveAspects.isEmpty &&
                            summary.negativeAspects.isEmpty)
                          Text('No aspects detected yet.',
                              style: Theme.of(context).textTheme.bodySmall)
                        else ...[
                          _AspectRow(
                            title: 'Praised',
                            aspects: summary.positiveAspects,
                            color: VxColors.positive,
                            container: VxColors.positiveContainer,
                            icon: Icons.thumb_up_alt_outlined,
                          ),
                          if (summary.positiveAspects.isNotEmpty &&
                              summary.negativeAspects.isNotEmpty)
                            const SizedBox(height: VxSpacing.sm),
                          _AspectRow(
                            title: 'Complaints',
                            aspects: summary.negativeAspects,
                            color: VxColors.negative,
                            container: VxColors.negativeContainer,
                            icon: Icons.thumb_down_alt_outlined,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: VxSpacing.lg),
                  SectionHeading(
                    title: 'Reviews',
                    subtitle: '${reviews.length} written by local founders',
                  ),
                  const SizedBox(height: VxSpacing.sm),
                  if (reviews.isEmpty)
                    const SectionCard(
                      child: Padding(
                        padding: EdgeInsets.all(VxSpacing.lg),
                        child: Text('Be the first to review this company.'),
                      ),
                    )
                  else
                    ...reviews.map(
                      (review) => Padding(
                        padding: const EdgeInsets.only(bottom: VxSpacing.sm),
                        child: SectionCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(review.title,
                                        style: Theme.of(context).textTheme.titleSmall),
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
                                                      onPressed: () => Navigator.of(
                                                              dialogContext)
                                                          .pop(false),
                                                      child: const Text('Cancel'),
                                                    ),
                                                    TextButton(
                                                      onPressed: () => Navigator.of(
                                                              dialogContext)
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
                                        PopupMenuItem(
                                            value: 'edit', child: Text('Edit')),
                                        PopupMenuItem(
                                            value: 'delete', child: Text('Delete')),
                                      ],
                                    ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  RatingBar(rating: review.rating.toDouble(), size: 13),
                                  const SizedBox(width: VxSpacing.sm),
                                  SentimentBadge(
                                    label: SentimentScorer.label(review.sentimentScore),
                                    score: review.sentimentScore,
                                  ),
                                  const Spacer(),
                                  Text(_date(review.createdAt),
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall
                                          ?.copyWith(color: VxColors.muted)),
                                ],
                              ),
                              const SizedBox(height: VxSpacing.sm),
                              Text(review.text,
                                  style: Theme.of(context).textTheme.bodySmall),
                              if (review.aspectList.isNotEmpty) ...[
                                const SizedBox(height: VxSpacing.sm),
                                Wrap(
                                  spacing: 6,
                                  children: [
                                    for (final aspect in review.aspectList)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: VxColors.brandSoft,
                                          borderRadius: BorderRadius.circular(50),
                                        ),
                                        child: Text(
                                          AspectExtractor.label(aspect),
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelSmall
                                              ?.copyWith(
                                                color: VxColors.primary,
                                                fontWeight: FontWeight.w600,
                                              ),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 88),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(VxRoutes.reviewEditor(
            companyId, myReview.isEmpty ? 0 : myReview.first.id)),
        icon: Icon(myReview.isEmpty ? Icons.add : Icons.edit),
        label: Text(myReview.isEmpty ? 'Write a review' : 'Edit my review'),
        backgroundColor: VxColors.primary,
        foregroundColor: Colors.white,
      ),
    );
  }
}

class _AspectRow extends StatelessWidget {
  const _AspectRow({
    required this.title,
    required this.aspects,
    required this.color,
    required this.container,
    required this.icon,
  });

  final String title;
  final List<String> aspects;
  final Color color;
  final Color container;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    if (aspects.isEmpty) return const SizedBox();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: container,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 16),
        ),
        const SizedBox(width: VxSpacing.sm),
        Expanded(
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final aspect in aspects)
                Chip(
                  label: Text(AspectExtractor.label(aspect)),
                  labelStyle: Theme.of(context)
                      .textTheme
                      .labelSmall
                      ?.copyWith(color: color, fontWeight: FontWeight.w700),
                  backgroundColor: container,
                  side: BorderSide.none,
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
