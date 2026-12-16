import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:venturex/core/config.dart';
import 'package:venturex/core/designsystem/components.dart';
import 'package:venturex/core/routes.dart';
import 'package:venturex/data/cloud_models.dart';
import 'package:venturex/state/discovery_state.dart';

/// Server-backed activity feed. Without a Supabase session it explains that
/// notifications require a connected workspace instead of inventing events.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DiscoveryState>().loadNotifications();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<DiscoveryState>();
    final unread = state.notifications.where((item) => !item.isRead).length;

    return VxRefreshable(
      onRefresh: state.loadNotifications,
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
                    title: 'Notifications',
                    subtitle: state.isCloud
                        ? 'Feedback and saves from your connected workspace.'
                        : VxConfig.configErrorMessage,
                    child: VxSentimentPill(
                      label: state.isCloud
                          ? '$unread unread'
                          : 'SUPABASE SETUP REQUIRED',
                      icon: state.isCloud
                          ? Icons.notifications_active_outlined
                          : Icons.cloud_off_outlined,
                      color: VxTokens.onBrand(context),
                    ),
                  ),
                  const SizedBox(height: VxTokens.spaceLg),
                  if (!state.isCloud)
                    VxEmptyState(
                      title: 'Supabase is not configured',
                      message:
                          'Add SUPABASE_URL and SUPABASE_ANON_KEY, apply the migrations, then retry.',
                      actionLabel: 'Back to discovery',
                      onAction: () => context.go(VxRoutes.discover),
                    )
                  else if (state.notifications.isEmpty)
                    const VxEmptyState(
                      title: 'Nothing new yet',
                      message:
                          'Reviews on your ideas and saves from other founders will appear here.',
                    )
                  else
                    ...state.notifications.map(
                      (item) => Padding(
                        padding:
                            const EdgeInsets.only(bottom: VxTokens.spaceSm),
                        child: _NotificationTile(item: item),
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

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.item});

  final AppNotification item;

  @override
  Widget build(BuildContext context) {
    final state = context.read<DiscoveryState>();
    final scheme = Theme.of(context).colorScheme;
    return VxTonalCard(
      onTap: () async {
        if (!item.isRead) await state.readNotification(item.id);
        final ideaId = item.ideaId;
        if (!context.mounted) return;
        if (ideaId != null) {
          context.go(VxRoutes.startupDetail(ideaId));
          return;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Marked as read')),
        );
      },
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor: item.isRead
                ? scheme.surfaceContainerHighest
                : scheme.primaryContainer,
            child: Icon(
              item.type == 'review'
                  ? Icons.rate_review_outlined
                  : Icons.info_outline,
              color: item.isRead ? scheme.onSurfaceVariant : scheme.primary,
              size: 19,
            ),
          ),
          const SizedBox(width: VxTokens.spaceSm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight:
                            item.isRead ? FontWeight.w500 : FontWeight.w700,
                      ),
                ),
                const SizedBox(height: VxTokens.spaceXs),
                Text(
                  item.body,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: VxTokens.muted(context)),
                ),
                const SizedBox(height: VxTokens.spaceXs),
                Text(
                  _time(item.createdAt),
                  style: Theme.of(context)
                      .textTheme
                      .labelSmall
                      ?.copyWith(color: VxTokens.muted(context)),
                ),
              ],
            ),
          ),
          if (!item.isRead)
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: scheme.primary,
                shape: BoxShape.circle,
              ),
            ),
        ],
      ),
    );
  }

  String _time(DateTime value) {
    final difference = DateTime.now().difference(value);
    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inHours < 1) return '${difference.inMinutes}m ago';
    if (difference.inDays < 1) return '${difference.inHours}h ago';
    if (difference.inDays < 7) return '${difference.inDays}d ago';
    return value.toLocal().toString().split(' ').first;
  }
}
