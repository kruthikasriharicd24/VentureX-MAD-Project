import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import 'package:venturex/core/designsystem/components.dart';
import 'package:venturex/data/cloud_models.dart';

/// Editorial idea card used across Home, Discovery and the creator workspace.
class IdeaCard extends StatelessWidget {
  const IdeaCard({
    super.key,
    required this.idea,
    required this.onTap,
    this.onSave,
    this.width = 268,
  });

  final StartupIdea idea;
  final VoidCallback onTap;
  final VoidCallback? onSave;
  final double width;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: width,
      child: VxTonalCard(
        padding: EdgeInsets.zero,
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(VxRadius.lg),
              ),
              child: Container(
                height: 116,
                color: VxColors.beige,
                child: Stack(
                  children: [
                    if (idea.imageUrl != null &&
                        idea.imageUrl!.isNotEmpty)
                      Positioned.fill(
                        child: CachedNetworkImage(
                          imageUrl: idea.imageUrl!,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => const _CoverPlaceholder(),
                          errorWidget: (_, __, ___) =>
                              const _CoverPlaceholder(),
                        ),
                      )
                    else
                      const _CoverPlaceholder(),
                    if (onSave != null)
                      Positioned(
                        right: 10,
                        top: 10,
                        child: Semantics(
                          button: true,
                          label: idea.isSaved ? 'Remove from saved' : 'Save idea',
                          child: InkWell(
                            onTap: onSave,
                            borderRadius: BorderRadius.circular(18),
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: scheme.surface.withValues(alpha: 0.88),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                idea.isSaved
                                    ? Icons.bookmark
                                    : Icons.bookmark_border,
                                size: 18,
                                color: scheme.primary,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(VxTokens.spaceMd),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    idea.category.toUpperCase(),
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: scheme.primary,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: VxTokens.spaceXs),
                  Text(
                    idea.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontSize: 19,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: VxTokens.spaceXs),
                  Text(
                    idea.tagline.isEmpty ? idea.description : idea.tagline,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: VxTokens.muted(context),
                          height: 1.45,
                        ),
                  ),
                  const SizedBox(height: VxTokens.spaceSm),
                  Row(
                    children: [
                      Icon(Icons.star_rounded, size: 15, color: VxColors.star),
                      const SizedBox(width: 4),
                      Text(
                        idea.reviewCount == 0
                            ? 'New'
                            : idea.averageRating.toStringAsFixed(1),
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                      const SizedBox(width: 10),
                      Icon(Icons.forum_outlined,
                          size: 14, color: VxTokens.muted(context)),
                      const SizedBox(width: 4),
                      Text(
                        '${idea.reviewCount} reviews',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: VxTokens.muted(context),
                            ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CoverPlaceholder extends StatelessWidget {
  const _CoverPlaceholder();

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              VxColors.beige,
              VxColors.ivory,
              VxColors.parchment,
            ],
          ),
        ),
        child: Center(
          child: VxBotanical(
            size: 120,
            color: VxColors.forest.withValues(alpha: 0.7),
            opacity: 0.5,
          ),
        ),
      );
}

/// Horizontal editorial rail with a section heading and a trailing action.
class IdeaRail extends StatelessWidget {
  const IdeaRail({
    super.key,
    required this.title,
    required this.subtitle,
    required this.ideas,
    required this.onOpen,
    required this.onSave,
    this.onSeeAll,
  });

  final String title;
  final String subtitle;
  final List<StartupIdea> ideas;
  final void Function(StartupIdea idea) onOpen;
  final void Function(StartupIdea idea) onSave;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    if (ideas.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: VxType.section(context)),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: VxTokens.muted(context)),
                  ),
                ],
              ),
            ),
            if (onSeeAll != null)
              TextButton(onPressed: onSeeAll, child: const Text('See all')),
          ],
        ),
        const SizedBox(height: VxTokens.spaceSm),
        SizedBox(
          height: 286,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: ideas.length,
            separatorBuilder: (_, __) => const SizedBox(width: VxTokens.spaceSm),
            itemBuilder: (context, index) {
              final idea = ideas[index];
              return IdeaCard(
                idea: idea,
                onTap: () => onOpen(idea),
                onSave: () => onSave(idea),
              );
            },
          ),
        ),
      ],
    );
  }
}
