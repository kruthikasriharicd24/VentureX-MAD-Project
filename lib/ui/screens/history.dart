import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'package:venturex/core/routes.dart';
import 'package:venturex/core/theme.dart';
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
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                  VxSpacing.md, VxSpacing.md, VxSpacing.md, VxSpacing.sm),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Evaluation history',
                            style: Theme.of(context).textTheme.headlineSmall),
                        Text('${items.length} saved ${items.length == 1 ? 'idea' : 'ideas'}',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: VxColors.muted)),
                      ],
                    ),
                  ),
                  if (items.length >= 2)
                    IconButton.filledTonal(
                      tooltip: _compareMode ? 'Exit compare' : 'Compare ideas',
                      onPressed: () => setState(() {
                        _compareMode = !_compareMode;
                        _selected.clear();
                      }),
                      icon: Icon(_compareMode ? Icons.close : Icons.compare_arrows),
                    ),
                ],
              ),
            ),
          ),
          if (_compareMode)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: VxSpacing.md),
                child: Text(
                  'Select two evaluations to compare (${_selected.length}/2)',
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: VxColors.secondary),
                ),
              ),
            ),
          if (items.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                title: 'No evaluations yet',
                message: 'Evaluate an idea and it will appear here for comparison.',
                icon: Icons.history,
                actionLabel: 'Evaluate an idea',
                onAction: () => context.go(VxRoutes.evaluate),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                  VxSpacing.md, VxSpacing.sm, VxSpacing.md, 96),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final item = items[index];
                    final selected = _selected.contains(item.id);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: VxSpacing.sm),
                      child: SectionCard(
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
                                padding: const EdgeInsets.only(right: VxSpacing.sm),
                                child: Icon(
                                  selected
                                      ? Icons.check_circle
                                      : Icons.radio_button_unchecked,
                                  color: selected ? VxColors.primary : VxColors.muted,
                                ),
                              ),
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    VxColors.verdictColor(item.verdict).withValues(alpha: 0.85),
                                    VxColors.verdictColor(item.verdict),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                '${item.viabilityScore.toInt()}',
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800),
                              ),
                            ),
                            const SizedBox(width: VxSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(item.ideaName,
                                      style: Theme.of(context).textTheme.titleSmall,
                                      overflow: TextOverflow.ellipsis),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      VerdictPill(
                                        label: item.verdict,
                                        color: VxColors.verdictColor(item.verdict),
                                      ),
                                      const SizedBox(width: VxSpacing.sm),
                                      CategoryPill(category: item.category),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(_date(item.createdAt),
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall
                                          ?.copyWith(color: VxColors.muted)),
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
                      ),
                    );
                  },
                  childCount: items.length,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
