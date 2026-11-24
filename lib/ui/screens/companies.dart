import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:venturex/core/routes.dart';
import 'package:venturex/core/theme.dart';
import 'package:venturex/data/models.dart';
import 'package:venturex/data/seed.dart';
import 'package:venturex/state/app_state.dart';
import 'package:venturex/state/directory_state.dart';
import 'package:venturex/ui/widgets/design.dart';

class CompaniesScreen extends StatefulWidget {
  const CompaniesScreen({super.key});

  @override
  State<CompaniesScreen> createState() => _CompaniesScreenState();
}

class _CompaniesScreenState extends State<CompaniesScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.text = context.read<DirectoryState>().query;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final directory = context.watch<DirectoryState>();
    final items = app.directory(
      query: directory.query,
      category: directory.category,
      sort: directory.sort,
    );

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(VxRoutes.addCompany),
        icon: const Icon(Icons.add),
        label: const Text('Add company'),
        backgroundColor: VxColors.primary,
        foregroundColor: Colors.white,
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                  VxSpacing.md, VxSpacing.md, VxSpacing.md, VxSpacing.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Company directory',
                      style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 4),
                  Text(
                    '${items.length} ${items.length == 1 ? 'company' : 'companies'} '
                    'with local review insights',
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: VxColors.muted),
                  ),
                  const SizedBox(height: VxSpacing.md),
                  TextField(
                    controller: _searchController,
                    onChanged: directory.setQuery,
                    decoration: InputDecoration(
                      hintText: 'Search companies or categories',
                      prefixIcon: const Icon(Icons.search, size: 20),
                      suffixIcon: directory.query.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.close, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                directory.setQuery('');
                              },
                            ),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 13),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(
                            color: Theme.of(context)
                                .colorScheme
                                .outline
                                .withValues(alpha: 0.3)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(
                            color: Theme.of(context)
                                .colorScheme
                                .outline
                                .withValues(alpha: 0.3)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                            color: VxColors.primary, width: 2),
                      ),
                    ),
                  ),
                  const SizedBox(height: VxSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (final category in ['All', ...SeedData.categories])
                                Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: ChoiceChip(
                                    label: Text(category),
                                    selected: directory.category == category,
                                    onSelected: (_) =>
                                        directory.setCategory(category),
                                    labelStyle: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: directory.category == category
                                          ? Colors.white
                                          : VxColors.muted,
                                    ),
                                    selectedColor: VxColors.categoryColor(category),
                                    backgroundColor: Colors.white,
                                    side: BorderSide(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .outline
                                            .withValues(alpha: 0.18)),
                                    shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(50)),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: VxSpacing.xs),
                  Row(
                    children: [
                      const Icon(Icons.sort, size: 16, color: VxColors.muted),
                      const SizedBox(width: 6),
                      Text('Sort:',
                          style: Theme.of(context)
                              .textTheme
                              .labelSmall
                              ?.copyWith(color: VxColors.muted)),
                      const SizedBox(width: 4),
                      DropdownButton<CompanySort>(
                        value: directory.sort,
                        underline: const SizedBox(),
                        style: Theme.of(context).textTheme.labelMedium,
                        items: const [
                          DropdownMenuItem(
                              value: CompanySort.rating,
                              child: Text('Highest rated')),
                          DropdownMenuItem(
                              value: CompanySort.sentiment,
                              child: Text('Best sentiment')),
                          DropdownMenuItem(
                              value: CompanySort.reviews,
                              child: Text('Most reviewed')),
                          DropdownMenuItem(
                              value: CompanySort.name, child: Text('Name A-Z')),
                        ],
                        onChanged: (value) {
                          if (value != null) directory.setSort(value);
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (items.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                title: 'No companies found',
                message: 'Try a different search or category.',
                icon: Icons.search_off,
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                  VxSpacing.md, VxSpacing.xs, VxSpacing.md, 96),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final item = items[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: VxSpacing.sm),
                      child: SectionCard(
                        onTap: () => context.push(
                            VxRoutes.companyDetail(item.company.id)),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CompanyAvatar(
                              name: item.company.name,
                              category: item.company.category,
                            ),
                            const SizedBox(width: VxSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          item.company.name,
                                          style:
                                              Theme.of(context).textTheme.titleSmall,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const Icon(Icons.chevron_right,
                                          size: 18, color: VxColors.muted),
                                    ],
                                  ),
                                  const SizedBox(height: 5),
                                  CategoryPill(category: item.company.category),
                                  const SizedBox(height: 7),
                                  Text(
                                    item.company.description,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      RatingBar(
                                          rating: item.averageRating, size: 13),
                                      const SizedBox(width: 6),
                                      Text(
                                        item.reviewCount == 0
                                            ? 'No reviews'
                                            : '${item.averageRating.toStringAsFixed(1)} '
                                                '(${item.reviewCount})',
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelSmall
                                            ?.copyWith(color: VxColors.muted),
                                      ),
                                      const Spacer(),
                                      if (item.reviewCount > 0)
                                        SentimentBadge(
                                          label: SentimentLabel.of(item.sentiment),
                                          score: item.sentiment,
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

class SentimentLabel {
  SentimentLabel._();

  static String of(double score) {
    if (score > 0.15) return 'Positive';
    if (score < -0.15) return 'Negative';
    return 'Mixed';
  }
}
