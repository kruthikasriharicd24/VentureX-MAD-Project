import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:venturex/core/config.dart';
import 'package:venturex/core/designsystem/components.dart';
import 'package:venturex/core/routes.dart';
import 'package:venturex/logic/area_analysis.dart';
import 'package:venturex/state/discovery_state.dart';

/// Geographic market signals derived from the published startup workspace.
/// It compares normalized areas and never fabricates external market data.
class AreaAnalysisScreen extends StatefulWidget {
  const AreaAnalysisScreen({super.key});

  @override
  State<AreaAnalysisScreen> createState() => _AreaAnalysisScreenState();
}

class _AreaAnalysisScreenState extends State<AreaAnalysisScreen> {
  String _country = 'All';
  String _state = 'All';
  String _city = 'All';
  String? _firstKey;
  String? _secondKey;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = context.read<DiscoveryState>();
      if (state.ideas.isEmpty) state.load();
    });
  }

  List<GeographicArea> _filtered(List<GeographicArea> areas) => areas
      .where((area) =>
          (_country == 'All' || area.country == _country) &&
          (_state == 'All' || area.stateRegion == _state) &&
          (_city == 'All' || area.city == _city))
      .toList();

  List<String> _values(
    List<GeographicArea> areas,
    String Function(GeographicArea) pick,
  ) =>
      areas.map(pick).where((value) => value.isNotEmpty).toSet().toList()
        ..sort();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<DiscoveryState>();
    final analysis = AreaAnalysis.fromIdeas(state.ideas);
    final all = analysis.areas;
    final countries = _values(all, (area) => area.country);
    final states = _values(
      all
          .where((area) => _country == 'All' || area.country == _country)
          .toList(),
      (area) => area.stateRegion,
    );
    final cities = _values(
      all
          .where((area) =>
              (_country == 'All' || area.country == _country) &&
              (_state == 'All' || area.stateRegion == _state))
          .toList(),
      (area) => area.city,
    );
    final filtered = _filtered(all);
    final selectable = filtered.isEmpty ? all : filtered;
    final first = _areaFor(selectable, _firstKey) ??
        (selectable.isEmpty ? null : selectable.first);
    final second = _areaFor(selectable, _secondKey) ??
        (selectable.length < 2 ? null : selectable[1]);

    return VxRefreshable(
      onRefresh: state.load,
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
                    title: 'Geographic market signals',
                    subtitle:
                        'Normalized country, state and city values from published ideas. Startups and reviews are evidence from this workspace, not external market estimates.',
                    child: VxSentimentPill(
                      label: state.isCloud
                          ? '${all.length} AREAS'
                          : 'SUPABASE SETUP REQUIRED',
                      icon: state.isCloud
                          ? Icons.public_outlined
                          : Icons.cloud_off_outlined,
                      color: VxTokens.onBrand(context),
                    ),
                  ),
                  const SizedBox(height: VxTokens.spaceLg),
                  if (!state.isCloud)
                    VxEmptyState(
                      title: 'Supabase is not configured',
                      message: VxConfig.configErrorMessage,
                      actionLabel: 'Back to discovery',
                      onAction: () => context.go(VxRoutes.discover),
                    )
                  else if (state.loading && all.isEmpty)
                    const SizedBox(
                      height: 220,
                      child: VxShimmer(width: double.infinity, height: 220),
                    )
                  else if (state.error != null && all.isEmpty)
                    VxErrorState(
                      message: state.error!,
                      onRetry: state.load,
                    )
                  else if (all.isEmpty)
                    const VxEmptyState(
                      title: 'No geographic evidence yet',
                      message:
                          'Publish an idea with a country, state and city to start building area signals.',
                    )
                  else ...[
                    VxTonalCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const VxSectionHeader(
                            title: 'Filter areas',
                            subtitle:
                                'Values are normalized so capitalization and spacing do not split an area.',
                            icon: Icons.filter_alt_outlined,
                          ),
                          const SizedBox(height: VxTokens.spaceSm),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final columns =
                                  constraints.maxWidth >= 720 ? 3 : 1;
                              final width = (constraints.maxWidth -
                                      VxTokens.spaceSm * (columns - 1)) /
                                  columns;
                              return Wrap(
                                spacing: VxTokens.spaceSm,
                                runSpacing: VxTokens.spaceSm,
                                children: [
                                  SizedBox(
                                    width: width,
                                    child: _dropdown(
                                      label: 'Country',
                                      value: _country,
                                      values: ['All', ...countries],
                                      onChanged: (value) => setState(() {
                                        _country = value;
                                        _state = 'All';
                                        _city = 'All';
                                      }),
                                    ),
                                  ),
                                  SizedBox(
                                    width: width,
                                    child: _dropdown(
                                      label: 'State/Region',
                                      value: _state,
                                      values: ['All', ...states],
                                      onChanged: (value) => setState(() {
                                        _state = value;
                                        _city = 'All';
                                      }),
                                    ),
                                  ),
                                  SizedBox(
                                    width: width,
                                    child: _dropdown(
                                      label: 'City',
                                      value: _city,
                                      values: ['All', ...cities],
                                      onChanged: (value) =>
                                          setState(() => _city = value),
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: VxTokens.spaceLg),
                    VxSectionHeader(
                      title: 'Area distribution',
                      subtitle:
                          'Competition = published startups. Demand proxy = reviews collected.',
                      icon: Icons.map_outlined,
                    ),
                    const SizedBox(height: VxTokens.spaceSm),
                    ...selectable.map(
                      (area) => Padding(
                        padding:
                            const EdgeInsets.only(bottom: VxTokens.spaceSm),
                        child: _AreaRow(area: area),
                      ),
                    ),
                    const SizedBox(height: VxTokens.spaceLg),
                    const VxSectionHeader(
                      title: 'Compare two areas',
                      subtitle:
                          'Select normalized areas. Missing evidence is shown as unavailable, never as zero.',
                      icon: Icons.compare_arrows,
                    ),
                    const SizedBox(height: VxTokens.spaceSm),
                    if (selectable.length < 2)
                      const VxEmptyState(
                        title: 'Two areas are required',
                        message:
                            'Add location evidence to at least two startup ideas to compare them.',
                      )
                    else ...[
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final width =
                              (constraints.maxWidth - VxTokens.spaceSm) / 2;
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: width,
                                child: _dropdown(
                                  label: 'First area',
                                  value: first?.key ?? selectable.first.key,
                                  values: selectable
                                      .map((area) => area.key)
                                      .toList(),
                                  labels: {
                                    for (final area in selectable)
                                      area.key: area.label,
                                  },
                                  onChanged: (value) =>
                                      setState(() => _firstKey = value),
                                ),
                              ),
                              const SizedBox(width: VxTokens.spaceSm),
                              SizedBox(
                                width: width,
                                child: _dropdown(
                                  label: 'Second area',
                                  value: second?.key ?? selectable.last.key,
                                  values: selectable
                                      .map((area) => area.key)
                                      .toList(),
                                  labels: {
                                    for (final area in selectable)
                                      area.key: area.label,
                                  },
                                  onChanged: (value) =>
                                      setState(() => _secondKey = value),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: VxTokens.spaceSm),
                      _AreaComparisonCard(
                        comparison: AreaComparison(
                          first ?? selectable.first,
                          second ?? selectable.last,
                        ),
                      ),
                    ],
                    if (state.error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: VxTokens.spaceSm),
                        child: VxErrorState(
                          message: state.error!,
                          onRetry: state.load,
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  GeographicArea? _areaFor(List<GeographicArea> areas, String? key) {
    if (key == null) return null;
    for (final area in areas) {
      if (area.key == key) return area;
    }
    return null;
  }

  Widget _dropdown({
    required String label,
    required String value,
    required List<String> values,
    required ValueChanged<String> onChanged,
    Map<String, String> labels = const {},
  }) {
    final safeValue = values.contains(value) ? value : values.first;
    return DropdownButtonFormField<String>(
      initialValue: safeValue,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      items: [
        for (final option in values)
          DropdownMenuItem(
            value: option,
            child: Text(
              labels[option] ?? option,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      onChanged: (next) {
        if (next != null) onChanged(next);
      },
    );
  }
}

class _AreaRow extends StatelessWidget {
  const _AreaRow({required this.area});

  final GeographicArea area;

  @override
  Widget build(BuildContext context) {
    return VxTonalCard(
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: Theme.of(context).colorScheme.primaryContainer,
            child: Icon(Icons.location_city_outlined,
                color: Theme.of(context).colorScheme.primary),
          ),
          const SizedBox(width: VxTokens.spaceSm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(area.label, style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: VxTokens.spaceXs),
                Text(
                  '${area.ideaCount} startups · ${area.reviewCount} reviews'
                  '${area.topCategory == null ? '' : ' · ${area.topCategory}'}',
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: VxTokens.muted(context)),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                area.averageRating == null
                    ? '—'
                    : area.averageRating!.toStringAsFixed(1),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text(
                'avg rating',
                style: Theme.of(context)
                    .textTheme
                    .labelSmall
                    ?.copyWith(color: VxTokens.muted(context)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AreaComparisonCard extends StatelessWidget {
  const _AreaComparisonCard({required this.comparison});

  final AreaComparison comparison;

  @override
  Widget build(BuildContext context) {
    final first = comparison.first;
    final second = comparison.second;
    return VxTonalCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 620;
              final children = [
                _AreaColumn(area: first),
                const SizedBox(
                    width: VxTokens.spaceSm, height: VxTokens.spaceSm),
                _AreaColumn(area: second),
              ];
              return wide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: children[0]),
                        children[1],
                        Expanded(child: children[2]),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: children,
                    );
            },
          ),
          const Divider(height: VxTokens.spaceLg),
          Text(
            comparison.evidenceNote,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: VxTokens.muted(context),
                ),
          ),
        ],
      ),
    );
  }
}

class _AreaColumn extends StatelessWidget {
  const _AreaColumn({required this.area});

  final GeographicArea area;

  @override
  Widget build(BuildContext context) {
    final rating = area.averageRating;
    final sentiment = area.averageSentiment;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(area.label, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: VxTokens.spaceSm),
        _metric(context, 'Startups (competition)', '${area.ideaCount}'),
        _metric(context, 'Reviews (demand proxy)', '${area.reviewCount}'),
        _metric(context, 'Average rating',
            rating == null ? 'Unavailable' : rating.toStringAsFixed(2)),
        _metric(context, 'Net sentiment',
            sentiment == null ? 'Unavailable' : sentiment.toStringAsFixed(2)),
        _metric(context, 'Top category', area.topCategory ?? 'Unavailable'),
        _metric(context, 'Saved ideas', '${area.savedCount}'),
      ],
    );
  }

  Widget _metric(BuildContext context, String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: VxTokens.spaceXs),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: VxTokens.muted(context)),
              ),
            ),
            const SizedBox(width: VxTokens.spaceXs),
            Text(value, style: Theme.of(context).textTheme.labelLarge),
          ],
        ),
      );
}
