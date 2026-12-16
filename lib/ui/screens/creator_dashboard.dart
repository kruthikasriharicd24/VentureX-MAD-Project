import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:venturex/core/config.dart';
import 'package:venturex/core/designsystem/components.dart';
import 'package:venturex/core/routes.dart';
import 'package:venturex/data/backend.dart';
import 'package:venturex/data/cloud_models.dart';
import 'package:venturex/state/discovery_state.dart';

/// Founder-facing summary backed by the same Supabase rows as discovery.
class CreatorDashboardScreen extends StatefulWidget {
  const CreatorDashboardScreen({super.key});

  @override
  State<CreatorDashboardScreen> createState() => _CreatorDashboardScreenState();
}

class _CreatorDashboardScreenState extends State<CreatorDashboardScreen> {
  String? _ownerId;
  bool _checkingOwner = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final backend = context.read<Backend>();
      _ownerId = backend.supabase.client?.auth.currentUser?.id;
      if (mounted) setState(() => _checkingOwner = false);
      final state = context.read<DiscoveryState>();
      await state.load();
      await state.loadOwnedIdeas();
      if (_ownerId != null && _ownerId!.isNotEmpty) {
        await state.loadAnalytics(_ownerId!);
      }
    });
  }

  Future<void> _confirmDelete(
    BuildContext context,
    DiscoveryState state,
    StartupIdea idea,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this idea?'),
        content: Text(
          '“${idea.title}” and its reviews will be removed from your workspace.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final ok = await state.deleteIdea(idea.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Idea deleted.'
              : state.error ?? 'This idea could not be deleted.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_checkingOwner) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (_ownerId == null || _ownerId!.isEmpty) {
      return Scaffold(
        body: Center(
          child: VxEmptyState(
            title: 'Sign in to see your ideas',
            message:
                'Published ideas and their feedback appear here once connected.',
            actionLabel: 'Go to sign in',
            onAction: () => context.go(VxRoutes.login),
          ),
        ),
      );
    }
    final state = context.watch<DiscoveryState>();
    final owned = state.ownedIdeas
        .where((idea) =>
            idea.ownerId == _ownerId && idea.status == 'published')
        .toList();
    final drafts = state.ownedIdeas
        .where((idea) => idea.ownerId == _ownerId && idea.status == 'draft')
        .toList();
    final analytics = state.analytics;

    return VxRefreshable(
      onRefresh: () async {
        await state.load();
        await state.loadOwnedIdeas();
        if (_ownerId != null && _ownerId!.isNotEmpty) {
          await state.loadAnalytics(_ownerId!);
        }
      },
      child: ListView(
        padding: const EdgeInsets.all(VxTokens.spaceMd),
        children: [
          Center(
            child: ConstrainedBox(
              constraints:
                  const BoxConstraints(maxWidth: VxTokens.maxContentWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  VxHero(
                    eyebrow: VxConfig.workspaceLabel,
                    title: 'Your founder dashboard',
                    subtitle:
                        'Track what you published, the feedback it earned and what to do next.',
                    child: Wrap(
                      spacing: VxTokens.spaceSm,
                      runSpacing: VxTokens.spaceSm,
                      children: [
                        SizedBox(
                          height: VxTokens.hitTarget,
                          child: OutlinedButton.icon(
                            onPressed: () => context.go(VxRoutes.publish),
                            icon: const Icon(Icons.add, size: 17),
                            label: const Text('Publish idea'),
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
                        SizedBox(
                          height: VxTokens.hitTarget,
                          child: OutlinedButton.icon(
                            onPressed: () => context.go(VxRoutes.feedback),
                            icon:
                                const Icon(Icons.analytics_outlined, size: 17),
                            label: const Text('Analytics'),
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
                      ],
                    ),
                  ),
                  const SizedBox(height: VxTokens.spaceLg),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final columns = constraints.maxWidth >= 720 ? 3 : 1;
                      final width = (constraints.maxWidth -
                              VxTokens.spaceSm * (columns - 1)) /
                          columns;
                      return Wrap(
                        spacing: VxTokens.spaceSm,
                        runSpacing: VxTokens.spaceSm,
                        children: [
                          SizedBox(
                            width: width,
                            child: VxMetricTile(
                              value: '${analytics.publishedCount}',
                              label: 'Published ideas',
                              icon: Icons.auto_stories_outlined,
                              color: VxTokens.primary(context),
                            ),
                          ),
                          SizedBox(
                            width: width,
                            child: VxMetricTile(
                              value: '${analytics.reviewCount}',
                              label: 'Reviews received',
                              icon: Icons.forum_outlined,
                              color: VxTokens.warning(context),
                            ),
                          ),
                          SizedBox(
                            width: width,
                            child: VxMetricTile(
                              value: analytics.averageRating == 0
                                  ? '—'
                                  : analytics.averageRating.toStringAsFixed(1),
                              label: 'Average rating',
                              icon: Icons.star_outline,
                              color: VxTokens.warning(context),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: VxTokens.spaceLg),
                  if (drafts.isNotEmpty) ...[
                    VxSectionHeader(
                      title: 'Drafts',
                      subtitle: 'Saved ideas ready to continue or publish',
                      icon: Icons.drafts_outlined,
                    ),
                    const SizedBox(height: VxTokens.spaceSm),
                    ...drafts.map(
                      (idea) => Padding(
                        padding:
                            const EdgeInsets.only(bottom: VxTokens.spaceSm),
                        child: VxTonalCard(
                          child: Row(
                            children: [
                              const CircleAvatar(
                                child: Icon(Icons.edit_note_outlined),
                              ),
                              const SizedBox(width: VxTokens.spaceSm),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      idea.title.isEmpty
                                          ? 'Untitled draft'
                                          : idea.title,
                                      style:
                                          Theme.of(context).textTheme.titleSmall,
                                    ),
                                    Text(
                                      idea.category,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Edit draft',
                                icon: const Icon(Icons.edit_outlined),
                                onPressed: () => context
                                    .go('/publish/${Uri.encodeComponent(idea.id)}'),
                              ),
                              IconButton(
                                tooltip: 'Delete draft',
                                icon: const Icon(Icons.delete_outline),
                                onPressed: state.busy
                                    ? null
                                    : () =>
                                        _confirmDelete(context, state, idea),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                  VxSectionHeader(
                    title: 'Published ideas',
                    subtitle: 'Your work, with the feedback it has earned',
                    icon: Icons.auto_stories_outlined,
                  ),
                  const SizedBox(height: VxTokens.spaceSm),
                  if (state.loading && owned.isEmpty)
                    const SizedBox(
                      height: 160,
                      child: VxShimmer(width: double.infinity, height: 160),
                    )
                  else if (owned.isEmpty)
                    VxEmptyState(
                      title: 'No published ideas yet',
                      message:
                          'Share your first idea to start collecting structured feedback.',
                      actionLabel: 'Publish an idea',
                      onAction: () => context.go(VxRoutes.publish),
                    )
                  else
                    ...owned.map(
                      (idea) => Padding(
                        padding:
                            const EdgeInsets.only(bottom: VxTokens.spaceSm),
                        child: VxTonalCard(
                          child: Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: Theme.of(context)
                                    .colorScheme
                                    .primaryContainer,
                                child: Icon(
                                  Icons.lightbulb_outline,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              ),
                              const SizedBox(width: VxTokens.spaceSm),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      idea.title,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleSmall,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${idea.category} · ${idea.reviewCount} reviews · ${idea.averageRating.toStringAsFixed(1)} rating',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: VxTokens.muted(context),
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Edit idea',
                                icon: const Icon(Icons.edit_outlined),
                                onPressed: () => context.go(
                                    '/publish/${Uri.encodeComponent(idea.id)}'),
                              ),
                              IconButton(
                                tooltip: 'View idea',
                                icon: const Icon(Icons.open_in_new),
                                onPressed: () =>
                                    context.go(VxRoutes.startupDetail(idea.id)),
                              ),
                              IconButton(
                                tooltip: 'Delete idea',
                                icon: const Icon(Icons.delete_outline),
                                onPressed: state.busy
                                    ? null
                                    : () =>
                                        _confirmDelete(context, state, idea),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  if (state.error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: VxTokens.spaceSm),
                      child: VxErrorState(
                        message: state.error!,
                        onRetry: () async {
                          await state.load();
                          if (_ownerId != null) {
                            await state.loadAnalytics(_ownerId!);
                          }
                        },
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
