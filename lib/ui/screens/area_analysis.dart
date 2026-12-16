import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:venturex/core/config.dart';
import 'package:venturex/core/designsystem/components.dart';
import 'package:venturex/core/routes.dart';
import 'package:venturex/data/models.dart';
import 'package:venturex/logic/area_analysis.dart';
import 'package:venturex/logic/area_fit.dart';
import 'package:venturex/state/app_state.dart';
import 'package:venturex/state/discovery_state.dart';

/// Geographic market signals derived from the published startup workspace.
/// It compares normalized areas and never fabricates external market data.
class AreaAnalysisScreen extends StatefulWidget {
  const AreaAnalysisScreen({super.key, this.evaluationId});

  final int? evaluationId;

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
      if (widget.evaluationId != null) return;
      final state = context.read<DiscoveryState>();
      if (state.areaIdeas.isEmpty) state.loadAreaEvidence();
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
    final app = context.watch<AppState>();
    final analysis = AreaAnalysis.fromIdeas(state.areaIdeas);
    final evaluation = widget.evaluationId == null
        ? null
        : app.evaluation(widget.evaluationId!);
    final citySignals = evaluation == null
        ? <CityFitSignal>[]
        : AreaFitEngine.rankCities(
            category: evaluation.category,
            targetAudience: evaluation.targetAudience,
            selectedCity: evaluation.selectedCity,
          );
    final selectedCity = evaluation == null
        ? null
        : AreaFitEngine.scoreCity(
            city: evaluation.selectedCity,
            category: evaluation.category,
            targetAudience: evaluation.targetAudience,
          );
    if (selectedCity != null &&
        !citySignals.any((signal) => signal.city == selectedCity.city)) {
      citySignals.add(selectedCity);
    }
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
      onRefresh: evaluation == null ? state.loadAreaEvidence : () async {},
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
                    title: evaluation == null
                        ? 'Compare market areas'
                        : 'Suggested regions',
                    subtitle: evaluation == null
                        ? 'Compare published startup activity and reviews by location. This workspace data is not an official market-size estimate.'
                        : 'Offline estimates suggest the strongest city matches for your idea and audience.',
                    child: VxSentimentPill(
                      label: evaluation != null
                          ? 'OFFLINE CITY ESTIMATES'
                          : state.isCloud
                              ? '${all.length} AREAS'
                              : 'SUPABASE SETUP REQUIRED',
                      icon: evaluation != null
                          ? Icons.offline_bolt_outlined
                          : state.isCloud
                              ? Icons.public_outlined
                              : Icons.cloud_off_outlined,
                      color: VxTokens.onBrand(context),
                    ),
                  ),
                  if (widget.evaluationId != null) ...[
                    const SizedBox(height: VxTokens.spaceMd),
                    _IdeaCityComparison(
                      evaluation: evaluation,
                      signals: citySignals,
                    ),
                  ],
                  if (widget.evaluationId == null) ...[
                    const SizedBox(height: VxTokens.spaceLg),
                    if (!state.isCloud)
                      VxEmptyState(
                        title: 'Supabase is not configured',
                        message: VxConfig.configErrorMessage,
                        actionLabel: 'Back to discovery',
                        onAction: () => context.go(VxRoutes.discover),
                      )
                    else if (state.areaLoading && all.isEmpty)
                      const SizedBox(
                        height: 220,
                        child: VxShimmer(width: double.infinity, height: 220),
                      )
                    else if (state.areaError != null && all.isEmpty)
                      VxErrorState(
                        message: state.areaError!,
                        onRetry: state.loadAreaEvidence,
                      )
                    else if (all.isEmpty)
                      const VxEmptyState(
                        title: 'No geographic evidence yet',
                        message:
                            'Published ideas with location details will help build regional suggestions.',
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
                            'See published startup activity and the reviews collected in each area.',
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
                      if (state.areaError != null)
                        Padding(
                          padding: const EdgeInsets.only(top: VxTokens.spaceSm),
                          child: VxErrorState(
                            message: state.areaError!,
                            onRetry: state.loadAreaEvidence,
                          ),
                        ),
                    ],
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

class _IdeaCityComparison extends StatefulWidget {
  const _IdeaCityComparison({
    required this.evaluation,
    required this.signals,
  });

  final EvaluationEntity? evaluation;
  final List<CityFitSignal> signals;

  @override
  State<_IdeaCityComparison> createState() => _IdeaCityComparisonState();
}

class _IdeaCityComparisonState extends State<_IdeaCityComparison> {
  String? _firstCity;
  String? _secondCity;
  String? _thirdCity;

  @override
  void initState() {
    super.initState();
    _initializeSelection();
  }

  @override
  void didUpdateWidget(covariant _IdeaCityComparison oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.evaluation?.id != widget.evaluation?.id ||
        oldWidget.signals.length != widget.signals.length) {
      _initializeSelection();
    }
  }

  void _initializeSelection() {
    final selected = widget.signals.where((signal) => signal.isSelected);
    final ranked = widget.signals.take(3).map((signal) => signal.city).toList();
    final preferredCity = selected.isEmpty ? null : selected.first.city;
    _firstCity = preferredCity ?? (ranked.isEmpty ? null : ranked.first);
    final alternatives = ranked.where((city) => city != _firstCity);
    _secondCity = alternatives.isEmpty ? null : alternatives.first;
    _thirdCity = null;
  }

  CityFitSignal? _signalFor(String? city) {
    if (city == null) return null;
    for (final signal in widget.signals) {
      if (signal.city == city) return signal;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final evaluation = widget.evaluation;
    final recommendations = widget.signals.take(3).toList();
    final selected = [
      _signalFor(_firstCity),
      _signalFor(_secondCity),
      _signalFor(_thirdCity),
    ].whereType<CityFitSignal>().toList();
    final options = widget.signals.map((signal) => signal.city).toList();

    return VxTonalCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          VxSectionHeader(
            title: evaluation == null
                ? 'Location suggestions unavailable'
                : 'Where your idea may fit best',
            subtitle: evaluation == null
                ? 'This saved evaluation could not be found.'
                : 'Offline estimates combine category demand, audience fit and local startup support.',
            icon: Icons.location_city_outlined,
          ),
          if (evaluation != null) ...[
            const SizedBox(height: VxTokens.spaceSm),
            Text(
              evaluation.ideaName,
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: VxTokens.spaceSm),
            for (var index = 0; index < recommendations.length; index++)
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: VxTokens.spaceXs,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      index == 0
                          ? Icons.place_outlined
                          : Icons.location_city_outlined,
                      size: 18,
                      color: VxTokens.primary(context),
                    ),
                    const SizedBox(width: VxTokens.spaceSm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${index + 1}. ${recommendations[index].label}',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          Text(
                            recommendations[index].reason,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${recommendations[index].score.round()}',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            color: VxTokens.primary(context),
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ],
                ),
              ),
            if (evaluation.selectedCity.isNotEmpty &&
                !recommendations.any((signal) => signal.isSelected))
              Padding(
                padding: const EdgeInsets.only(top: VxTokens.spaceXs),
                child: Text(
                  'Your city is not in the top three; it is still available to compare below.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            const SizedBox(height: VxTokens.spaceSm),
            Text(
              'Compare two or three locations side by side.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 700 ? 3 : 1;
                final width = columns == 1
                    ? constraints.maxWidth
                    : (constraints.maxWidth -
                            VxTokens.spaceSm * (columns - 1)) /
                        columns;
                return Wrap(
                  spacing: VxTokens.spaceSm,
                  runSpacing: VxTokens.spaceSm,
                  children: [
                    SizedBox(
                      width: width,
                      child: _cityPicker(
                        label: 'First city',
                        value: _firstCity,
                        options: options,
                        onChanged: (value) =>
                            setState(() => _firstCity = value),
                      ),
                    ),
                    SizedBox(
                      width: width,
                      child: _cityPicker(
                        label: 'Second city',
                        value: _secondCity,
                        options: options,
                        onChanged: (value) =>
                            setState(() => _secondCity = value),
                      ),
                    ),
                    SizedBox(
                      width: width,
                      child: _cityPicker(
                        label: 'Third city (optional)',
                        value: _thirdCity,
                        options: options,
                        optional: true,
                        onChanged: (value) =>
                            setState(() => _thirdCity = value),
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: VxTokens.spaceSm),
            if (selected.isNotEmpty)
              LayoutBuilder(
                builder: (context, constraints) {
                  final columns = constraints.maxWidth >= 700
                      ? selected.length.clamp(1, 3)
                      : 1;
                  final width = columns == 1
                      ? constraints.maxWidth
                      : (constraints.maxWidth -
                              VxTokens.spaceSm * (columns - 1)) /
                          columns;
                  return Wrap(
                    spacing: VxTokens.spaceSm,
                    runSpacing: VxTokens.spaceSm,
                    children: [
                      for (final signal in selected)
                        SizedBox(
                          width: width,
                          child: _cityCard(
                            signal,
                            isStrongest: signal.city ==
                                (recommendations.isEmpty
                                    ? ''
                                    : recommendations.first.city),
                          ),
                        ),
                    ],
                  );
                },
              ),
          ],
        ],
      ),
    );
  }

  Widget _cityPicker({
    required String label,
    required String? value,
    required List<String> options,
    required ValueChanged<String?> onChanged,
    bool optional = false,
  }) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      items: [
        if (optional)
          const DropdownMenuItem<String>(
            value: null,
            child: Text('No third city'),
          ),
        for (final city in options)
          DropdownMenuItem(
            value: city,
            child: Text(city, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: onChanged,
    );
  }

  Widget _cityCard(CityFitSignal signal, {required bool isStrongest}) {
    return VxTonalCard(
      color: isStrongest
          ? Theme.of(context).colorScheme.surfaceContainerHighest
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(signal.label,
                    style: Theme.of(context).textTheme.titleMedium),
              ),
              if (isStrongest)
                const VxSentimentPill(
                  label: 'BEST CURRENT MATCH',
                  icon: Icons.trending_up,
                ),
            ],
          ),
          const SizedBox(height: VxTokens.spaceSm),
          Text(
            '${signal.score.round()} / 100 area fit',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: VxTokens.primary(context),
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: VxTokens.spaceSm),
          _CityMetric(label: 'Category demand', value: '${signal.demand}/100'),
          _CityMetric(
              label: 'Listed competitors', value: '${signal.competitorCount}'),
          _CityMetric(
              label: 'Startup ecosystem', value: '${signal.ecosystem}/100'),
          _CityMetric(
              label: 'Audience fit', value: '${signal.audienceFit}/100'),
          _CityMetric(
              label: 'Talent availability', value: '${signal.talent}/100'),
          const SizedBox(height: VxTokens.spaceSm),
          Text(
            signal.reason,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (!signal.hasBundledEvidence)
            Padding(
              padding: const EdgeInsets.only(top: VxTokens.spaceXs),
              child: Text(
                'City-specific data is not in the offline dataset; neutral estimates are used.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
        ],
      ),
    );
  }
}

class _CityMetric extends StatelessWidget {
  const _CityMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: Theme.of(context).textTheme.bodySmall),
          ),
          Text(value, style: Theme.of(context).textTheme.labelLarge),
        ],
      ),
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
        _metric(context, 'Published startups', '${area.ideaCount}'),
        _metric(context, 'Community reviews', '${area.reviewCount}'),
        _metric(context, 'Average rating',
            rating == null ? 'Unavailable' : rating.toStringAsFixed(2)),
        _metric(context, 'Feedback tone',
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
