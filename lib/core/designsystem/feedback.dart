import 'package:flutter/material.dart';

import 'package:venturex/core/designsystem/motion.dart';
import 'package:venturex/core/designsystem/shapes.dart';
import 'package:venturex/core/designsystem/tokens.dart';

/// A one-shot shimmer. It intentionally stops after one pass so widget tests
/// using `pumpAndSettle` never hang.
class VxShimmer extends StatefulWidget {
  const VxShimmer({
    super.key,
    required this.width,
    required this.height,
    this.radius = VxRadius.sm,
  });

  final double width;
  final double height;
  final double radius;

  @override
  State<VxShimmer> createState() => _VxShimmerState();
}

class _VxShimmerState extends State<VxShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
    _animation = Tween(begin: -1.0, end: 1.0).animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = VxTokens.surfaceTonal(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.radius),
      child: AnimatedBuilder(
        animation: _animation,
        builder: (context, _) => Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment(-1, 0),
              end: Alignment(1, 0),
              colors: [
                base,
                base.withValues(alpha: 0.55),
                Colors.white.withValues(alpha: 0.22),
                base.withValues(alpha: 0.55),
                base,
              ],
              stops: [0.0, 0.35, 0.5, 0.65, 1.0],
              transform: GradientRotation(_animation.value * mathPi),
            ),
          ),
        ),
      ),
    );
  }
}

const double mathPi = 3.1415926535897932;

/// Illustrated empty state with a semantic label for TalkBack.
class VxEmptyState extends StatelessWidget {
  const VxEmptyState({
    super.key,
    required this.title,
    required this.message,
    this.icon = Icons.inbox_rounded,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$title. $message',
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(VxTokens.spaceXl),
          child: VxEnter(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 104,
                      height: 104,
                      decoration: BoxDecoration(
                        color: VxTokens.primary(context).withValues(alpha: 0.08),
                        shape: BoxShape.circle,
                      ),
                    ),
                    Container(
                      width: 74,
                      height: 74,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [
                          VxTokens.primary(context).withValues(alpha: 0.20),
                          VxColors.secondary.withValues(alpha: 0.12),
                        ]),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icon, color: VxTokens.primary(context), size: 34),
                    ),
                  ],
                ),
                const SizedBox(height: VxTokens.spaceLg),
                Text(title, style: VxType.section(context), textAlign: TextAlign.center),
                const SizedBox(height: VxTokens.spaceXs),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 380),
                  child: Text(
                    message,
                    style: VxType.caption(context, color: VxTokens.muted(context)),
                    textAlign: TextAlign.center,
                  ),
                ),
                if (actionLabel != null && onAction != null) ...[
                  const SizedBox(height: VxTokens.spaceLg),
                  FilledButton.icon(
                    onPressed: onAction,
                    icon: const Icon(Icons.add_rounded),
                    label: Text(actionLabel!),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class VxErrorState extends StatelessWidget {
  const VxErrorState({
    super.key,
    required this.message,
    this.onRetry,
  });

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final color = VxTokens.negative(context);
    return Semantics(
      label: 'Error: $message',
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(VxTokens.spaceXl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.10),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.error_outline_rounded, color: color, size: 34),
              ),
              const SizedBox(height: VxTokens.spaceMd),
              Text(message, style: VxType.body(context), textAlign: TextAlign.center),
              if (onRetry != null) ...[
                const SizedBox(height: VxTokens.spaceMd),
                OutlinedButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Retry'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class VxFilterOption<T> {
  const VxFilterOption({
    required this.label,
    required this.value,
    this.icon,
  });

  final String label;
  final T value;
  final IconData? icon;
}

/// Reusable filter bottom sheet. It returns the selected value or `null` when
/// dismissed, keeping filtering state in the caller (DirectoryState).
class VxFilterSheet {
  VxFilterSheet._();

  static Future<T?> show<T>(
    BuildContext context, {
    required String title,
    required List<VxFilterOption<T>> options,
    required T selected,
    String resetLabel = 'All',
  }) {
    return showModalBottomSheet<T>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            VxTokens.spaceLg,
            VxTokens.spaceXs,
            VxTokens.spaceLg,
            VxTokens.spaceLg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: VxType.section(sheetContext)),
              const SizedBox(height: VxTokens.spaceMd),
              Wrap(
                spacing: VxTokens.spaceXs,
                runSpacing: VxTokens.spaceXs,
                children: [
                  ChoiceChip(
                    label: Text(resetLabel),
                    selected: selected == null,
                    onSelected: (_) => Navigator.pop(sheetContext, null),
                  ),
                  for (final option in options)
                    ChoiceChip(
                      avatar: option.icon == null ? null : Icon(option.icon, size: 18),
                      label: Text(option.label),
                      selected: option.value == selected,
                      onSelected: (_) => Navigator.pop(sheetContext, option.value),
                    ),
                ],
              ),
              const SizedBox(height: VxTokens.spaceLg),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dismissible row with an undo affordance. The caller owns the underlying
/// list, so the undo callback simply re-inserts the deleted item.
class VxSwipeToDelete extends StatelessWidget {
  const VxSwipeToDelete({
    super.key,
    required this.itemKey,
    required this.child,
    required this.onDelete,
    this.onUndo,
    this.confirmTitle = 'Delete this item?',
    this.undoLabel = 'Undo',
    this.enabled = true,
  });

  final Object itemKey;
  final Widget child;
  final VoidCallback onDelete;
  final VoidCallback? onUndo;
  final String confirmTitle;
  final String undoLabel;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;
    return Dismissible(
      key: ValueKey<Object>(itemKey),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) async =>
          (await showDialog<bool>(
                context: context,
                builder: (dialogContext) => AlertDialog(
                  title: Text(confirmTitle),
                  content: const Text('You can restore it from the snackbar.'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext, false),
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(dialogContext, true),
                      child: const Text('Delete'),
                    ),
                  ],
                ),
              )) ??
          false,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: VxTokens.spaceLg),
        decoration: BoxDecoration(
          color: VxTokens.negative(context),
          borderRadius: VxRadius.lgAll,
        ),
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      onDismissed: (_) {
        onDelete();
        if (onUndo == null) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Item removed'),
            duration: const Duration(seconds: 4),
            action: SnackBarAction(
              label: undoLabel,
              onPressed: onUndo!,
            ),
          ),
        );
      },
      child: child,
    );
  }
}

class VxRefreshable extends StatelessWidget {
  const VxRefreshable({
    super.key,
    required this.child,
    required this.onRefresh,
  });

  final Widget child;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) => RefreshIndicator(
        onRefresh: onRefresh,
        color: VxTokens.primary(context),
        backgroundColor: VxTokens.surface(context),
        child: child,
      );
}
