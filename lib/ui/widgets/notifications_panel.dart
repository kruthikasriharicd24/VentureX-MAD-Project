import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:venturex/core/config.dart';
import 'package:venturex/core/designsystem/components.dart';
import 'package:venturex/core/routes.dart';
import 'package:venturex/data/cloud_models.dart';
import 'package:venturex/state/discovery_state.dart';

Future<void> showNotificationsPanel(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _NotificationsPanel(
      openIdea: (id) {
        if (context.mounted) context.push(VxRoutes.startupDetail(id));
      },
    ),
  );
}

class _NotificationsPanel extends StatefulWidget {
  const _NotificationsPanel({required this.openIdea});

  final ValueChanged<String> openIdea;

  @override
  State<_NotificationsPanel> createState() => _NotificationsPanelState();
}

class _NotificationsPanelState extends State<_NotificationsPanel> {
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    await context.read<DiscoveryState>().loadNotifications();
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<DiscoveryState>();
    final unread = state.notifications.where((item) => !item.isRead).length;
    return FractionallySizedBox(
      heightFactor: 0.82,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Notifications',
                          style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: 3),
                      Text('$unread unread',
                          style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Refresh',
                  onPressed: () {
                    setState(() => _loading = true);
                    _load();
                  },
                  icon: const Icon(Icons.refresh),
                ),
                IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: !_loading && !state.isCloud
                ? Padding(
                    padding: const EdgeInsets.all(VxTokens.spaceMd),
                    child: VxEmptyState(
                      title: 'Workspace unavailable',
                      message: VxConfig.configErrorMessage,
                    ),
                  )
                : _loading && state.notifications.isEmpty
                    ? const Center(child: CircularProgressIndicator())
                    : state.error != null && state.notifications.isEmpty
                        ? VxErrorState(message: state.error!, onRetry: _load)
                        : state.notifications.isEmpty
                            ? const VxEmptyState(
                                title: 'Nothing new yet',
                                message:
                                    'Reviews and saves on your ideas will appear here.',
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.all(VxTokens.spaceMd),
                                itemCount: state.notifications.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: VxTokens.spaceSm),
                                itemBuilder: (context, index) =>
                                    _NotificationTile(
                                  item: state.notifications[index],
                                  openIdea: widget.openIdea,
                                ),
                              ),
          ),
        ],
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({
    required this.item,
    required this.openIdea,
  });

  final AppNotification item;
  final ValueChanged<String> openIdea;

  @override
  Widget build(BuildContext context) {
    final state = context.read<DiscoveryState>();
    final scheme = Theme.of(context).colorScheme;
    return VxTonalCard(
      onTap: () async {
        try {
          if (!item.isRead) await state.readNotification(item.id);
        } catch (error) {
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not mark as read: $error')),
          );
          return;
        }
        if (!context.mounted) return;
        Navigator.of(context).pop();
        final ideaId = item.ideaId;
        if (ideaId != null) openIdea(ideaId);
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
                Text(item.body, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          if (!item.isRead)
            Padding(
              padding: const EdgeInsets.only(left: VxTokens.spaceSm, top: 4),
              child: Icon(Icons.circle, color: scheme.primary, size: 9),
            ),
        ],
      ),
    );
  }
}
