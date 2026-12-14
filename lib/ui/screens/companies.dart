import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:venturex/core/designsystem/components.dart';
import 'package:venturex/core/routes.dart';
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

  Future<void> _openCategoryFilter(DirectoryState directory) async {
    final picked = await VxFilterSheet.show<String>(
      context,
      title: 'Filter by category',
      // Both a dismissal and this chip return null, leaving state untouched.
      resetLabel: 'No change',
      selected: directory.category,
      options: [
        VxFilterOption<String>(
          label: 'All',
          value: 'All',
          icon: Icons.grid_view_outlined,
        ),
        for (final category in SeedData.categories)
          VxFilterOption<String>(
            label: category,
            value: category,
            icon: Icons.category_outlined,
          ),
      ],
    );
    if (!mounted || picked == null) return;
    directory.setCategory(picked);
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
      body: VxRefreshable(
        onRefresh: app.repository.refresh,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 1100 ? 2 : 1;
            final gridDelegate = SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              mainAxisSpacing: VxTokens.spaceSm,
              crossAxisSpacing: VxTokens.spaceSm,
              childAspectRatio: 2.4,
            );

            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                          maxWidth: VxTokens.maxContentWidth),
                      child: _header(context, directory, items.length),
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
                          title: 'No companies found',
                          message: 'Try a different search or category.',
                          icon: Icons.search_off,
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
                                child: _companyCard(context, items[index]),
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
                                  child: _companyCard(context, items[index]),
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

  Widget _header(BuildContext context, DirectoryState directory, int count) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        VxTokens.spaceMd,
        VxTokens.spaceMd,
        VxTokens.spaceMd,
        VxTokens.spaceSm,
      ),
      child: VxStagger(
        children: [
          VxHero(
            eyebrow: 'Directory',
            title: 'Company directory',
            subtitle: '$count ${count == 1 ? 'company' : 'companies'} '
                'with community review insights',
            child: VxSearchField(
              controller: _searchController,
              hint: 'Search companies or categories',
              onChanged: directory.setQuery,
              onClear: () => directory.setQuery(''),
            ),
          ),
          const SizedBox(height: VxTokens.spaceSm),
          VxTonalCard(
            padding: const EdgeInsets.all(VxTokens.spaceSm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final category
                                in ['All', ...SeedData.categories])
                              Padding(
                                padding: const EdgeInsets.only(
                                    right: VxTokens.spaceXs),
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
                                        : VxTokens.muted(context),
                                  ),
                                  selectedColor:
                                      VxColors.categoryColor(category),
                                  showCheckmark: false,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: VxTokens.spaceXs),
                    IconButton.filledTonal(
                      tooltip: 'Filter by category',
                      onPressed: () => _openCategoryFilter(directory),
                      icon: const Icon(Icons.filter_list),
                    ),
                  ],
                ),
                const SizedBox(height: VxTokens.spaceXs),
                Row(
                  children: [
                    Icon(Icons.sort,
                        size: 16, color: VxTokens.muted(context)),
                    const SizedBox(width: 6),
                    Text(
                      'Sort:',
                      style: VxType.caption(context,
                          color: VxTokens.muted(context)),
                    ),
                    const SizedBox(width: VxTokens.spaceXs),
                    DropdownButton<CompanySort>(
                      value: directory.sort,
                      underline: const SizedBox(),
                      style: VxType.label(context),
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
        ],
      ),
    );
  }

  Widget _companyCard(BuildContext context, CompanySummary item) {
    return VxTonalCard(
      onTap: () => context.push(VxRoutes.companyDetail(item.company.id)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CompanyAvatar(
            name: item.company.name,
            category: item.company.category,
          ),
          const SizedBox(width: VxTokens.spaceMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.company.name,
                        style: VxType.cardTitle(context),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const Icon(Icons.chevron_right,
                        size: 18, color: VxColors.muted),
                  ],
                ),
                const SizedBox(height: VxTokens.spaceXs),
                Wrap(
                  spacing: VxTokens.spaceXs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    CategoryPill(category: item.company.category),
                    if (item.reviewCount > 0)
                      VxSentimentPill(
                        label: SentimentLabel.of(item.sentiment),
                        score: item.sentiment,
                      ),
                  ],
                ),
                const SizedBox(height: VxTokens.spaceXs),
                Text(
                  item.company.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: VxType.caption(context),
                ),
                const SizedBox(height: VxTokens.spaceXs),
                Row(
                  children: [
                    VxRatingBar(rating: item.averageRating, size: 13),
                    const SizedBox(width: VxTokens.spaceXs),
                    Text(
                      item.reviewCount == 0
                          ? 'No reviews'
                          : '${item.averageRating.toStringAsFixed(1)} '
                              '(${item.reviewCount})',
                      style: VxType.caption(context,
                          color: VxTokens.muted(context)),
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
}

class SentimentLabel {
  SentimentLabel._();

  static String of(double score) {
    if (score > 0.15) return 'Positive';
    if (score < -0.15) return 'Negative';
    return 'Mixed';
  }
}
