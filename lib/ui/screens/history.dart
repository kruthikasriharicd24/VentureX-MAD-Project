import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'package:venturex/core/designsystem/components.dart';
import 'package:venturex/core/routes.dart';
import 'package:venturex/data/models.dart';
import 'package:venturex/state/app_state.dart';
import 'package:venturex/ui/widgets/design.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final Set<int> _selected = {};
  bool _compareMode = false;
  Future<void>? _pendingDelete;

  void _toggleSelection(int id) {
    setState(() {
      if (_selected.contains(id)) {
        _selected.remove(id);
      } else {
        if (_selected.length >= 2) _selected.clear();
        _selected.add(id);
      }
    });
  }

  String _date(int millis) =>
      DateFormat('dd MMM yyyy, HH:mm').format(DateTime.fromMillisecondsSinceEpoch(millis));

  /// Restores the exact row that was swiped away. The delete itself goes
  /// through [AppState.deleteEvaluation]; undo writes the captured entity back
  /// and asks the repository to republish its listenables.
  Future<void> _restore(AppState app, EvaluationEntity item) async {
    // The snackbar appears as soon as the row is dismissed, so wait for the
    // delete it offered to undo before writing the entity back.
    await _pendingDelete;
    try {
      await app.repository.database.db
          .insert('idea_evaluations', item.toMap());
      await app.repository.refresh();
    } catch (_) {
      // A preview-only session may not have an open database. Deleting would
      // have been impossible there too, so there is nothing left to restore.
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final items = app.evaluations;

    return Scaffold(
      floatingActionButton: _compareMode && _selected.length == 2
          ? FloatingActionButton.extended(
              onPressed: () {
                final ids = _selected.toList();
                context.push(VxRoutes.compare(ids[0], ids[1]));
              },
              icon: const Icon(Icons.compare_arrows),
              label: const Text('Compare selected'),
              backgroundColor: VxColors.secondary,
              foregroundColor: Colors.white,
            )
          : null,
      body: VxRefreshable(
        onRefresh: app.repository.refresh,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final columns =
                !_compareMode && constraints.maxWidth >= 1100 ? 2 : 1;
            final gridDelegate = SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              mainAxisSpacing: VxTokens.spaceSm,
              crossAxisSpacing: VxTokens.spaceSm,
              childAspectRatio: 2.6,
            );

            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                          maxWidth: VxTokens.maxContentWidth),
                      child: _header(context, items.length),
                    ),
                  ),
                ),
                if (_compareMode)
                  SliverToBoxAdapter(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                            maxWidth: VxTokens.maxContentWidth),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: VxTokens.spaceMd),
                          child: VxTonalCard(
                            padding: const EdgeInsets.symmetric(
                                horizontal: VxTokens.spaceMd,
                                vertical: VxTokens.spaceSm),
                            color: VxColors.brandSoft,
                            child: Text(
                              'Select two evaluations to compare '
                              '(${_selected.length}/2)',
                              style: VxType.caption(context,
                                  color: VxColors.secondary),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                if (items.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                            maxWidth: VxTokens.maxContentWidth),
                        child: VxEmptyState(
                          title: 'No evaluations yet',
                          message:
                              'Evaluate an idea and it will appear here for comparison.',
                          icon: Icons.history,
                          actionLabel: 'Evaluate an idea',
                          onAction: () => context.go(VxRoutes.evaluate),
                        ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      VxTokens.spaceMd,
                      VxTokens.spaceSm,
                      VxTokens.spaceMd,
                      96,
                    ),
                    sliver: columns == 2
                        ? SliverGrid(
                            gridDelegate: gridDelegate,
                            delegate: SliverChildBuilderDelegate(
                              (context, index) => VxEnter(
                                child: _row(context, app, items[index]),
                              ),
                              childCount: items.length,
                            ),
                          )
                        : SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (context, index) => Padding(
                                padding: const EdgeInsets.only(
                                    bottom: VxTokens.spaceSm),
                                child: VxEnter(
                                  child: _row(context, app, items[index]),
                                ),
                              ),
                              childCount: items.length,
                            ),
                          ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _header(BuildContext context, int count) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        VxTokens.spaceMd,
        VxTokens.spaceMd,
        VxTokens.spaceMd,
        VxTokens.spaceSm,
      ),
      child: VxHero(
        eyebrow: 'Workspace',
        title: 'Evaluation history',
        subtitle: '$count saved ${count == 1 ? 'idea' : 'ideas'}',
        child: count >= 2
            ? Align(
                alignment: Alignment.centerLeft,
                child: IconButton.filledTonal(
                  tooltip: _compareMode ? 'Exit compare' : 'Compare ideas',
                  onPressed: () => setState(() {
                    _compareMode = !_compareMode;
                    _selected.clear();
                  }),
                  icon: Icon(
                      _compareMode ? Icons.close : Icons.compare_arrows),
                ),
              )
            : const SizedBox(height: VxTokens.hitTarget),
      ),
    );
  }

  Widget _row(BuildContext context, AppState app, EvaluationEntity item) {
    final selected = _selected.contains(item.id);
    final card = VxTonalCard(
      color: selected ? VxColors.brandSoft : null,
      onTap: () {
        if (_compareMode) {
          _toggleSelection(item.id);
        } else {
          context.push(VxRoutes.ideaResult(item.id));
        }
      },
      child: Row(
        children: [
          if (_compareMode)
            Padding(
              padding: const EdgeInsets.only(right: VxTokens.spaceSm),
              child: Icon(
                selected ? Icons.check_circle : Icons.radio_button_unchecked,
                color: selected ? VxColors.primary : VxColors.muted,
              ),
            ),
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  VxColors.verdictColor(item.verdict)
                      .withValues(alpha: 0.85),
                  VxColors.verdictColor(item.verdict),
                ],
              ),
              borderRadius: VxRadius.mdAll,
            ),
            alignment: Alignment.center,
            child: Text(
              '${item.viabilityScore.toInt()}',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
            ),
          ),
          const SizedBox(width: VxTokens.spaceMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.ideaName,
                  style: VxType.cardTitle(context),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: VxTokens.spaceXs),
                Wrap(
                  spacing: VxTokens.spaceXs,
                  runSpacing: VxTokens.spaceXs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    VerdictPill(
                      label: item.verdict,
                      color: VxColors.verdictColor(item.verdict),
                    ),
                    CategoryPill(category: item.category),
                  ],
                ),
                const SizedBox(height: VxTokens.spaceXs),
                Text(_date(item.createdAt),
                    style: VxType.caption(context,
                        color: VxTokens.muted(context))),
              ],
            ),
          ),
          if (!_compareMode)
            PopupMenuButton<String>(
              onSelected: (value) async {
                if (value == 'detail') {
                  context.push(VxRoutes.ideaDetail(item.id));
                } else if (value == 'delete') {
                  final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (dialogContext) => AlertDialog(
                          title: const Text('Delete evaluation?'),
                          content: const Text('This cannot be undone.'),
                          actions: [
                            TextButton(
                              onPressed: () =>
                                  Navigator.of(dialogContext).pop(false),
                              child: const Text('Cancel'),
                            ),
                            TextButton(
                              onPressed: () =>
                                  Navigator.of(dialogContext).pop(true),
                              child: const Text('Delete'),
                            ),
                          ],
                        ),
                      ) ??
                      false;
                  if (confirmed) {
                    await app.deleteEvaluation(item.id);
                  }
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'detail', child: Text('View details')),
                PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
        ],
      ),
    );

    return VxSwipeToDelete(
      itemKey: 'evaluation-${item.id}',
      enabled: !_compareMode,
      confirmTitle: 'Delete evaluation?',
      onDelete: () {
        _pendingDelete = app.deleteEvaluation(item.id);
      },
      onUndo: () => _restore(app, item),
      child: card,
    );
  }
}
