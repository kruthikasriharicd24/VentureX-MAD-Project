import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:venturex/core/designsystem/components.dart';
import 'package:venturex/core/routes.dart';
import 'package:venturex/data/models.dart';
import 'package:venturex/logic/types.dart';
import 'package:venturex/logic/viability.dart';
import 'package:venturex/logic/viability_v2.dart';
import 'package:venturex/state/app_state.dart';
import 'package:venturex/state/evaluation_state.dart';
import 'package:venturex/ui/widgets/design.dart';

class EvaluateScreen extends StatefulWidget {
  const EvaluateScreen({super.key});

  @override
  State<EvaluateScreen> createState() => _EvaluateScreenState();
}

class _EvaluateScreenState extends State<EvaluateScreen> {
  final _nameController = TextEditingController();
  final _problemController = TextEditingController();
  final _audienceController = TextEditingController();
  final _revenueController = TextEditingController();
  final _budgetController = TextEditingController();
  final _teamController = TextEditingController();

  bool _demoHydrated = false;

  @override
  void dispose() {
    _nameController.dispose();
    _problemController.dispose();
    _audienceController.dispose();
    _revenueController.dispose();
    _budgetController.dispose();
    _teamController.dispose();
    super.dispose();
  }

  /// The sample benchmark can be persisted from Profile while the form state
  /// is not. Hydrate it whenever the two drift, so the banner and the visible
  /// fields can never disagree. A user who has started typing is never
  /// overwritten.
  void _hydrateDemo(AppState app, EvaluationState state) {
    if (_demoHydrated ||
        !app.demoMode ||
        state.touched.isNotEmpty ||
        state.form.ideaName.isNotEmpty) {
      return;
    }
    _demoHydrated = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) state.loadDemoIdea();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _hydrateDemo(context.read<AppState>(), context.read<EvaluationState>());
  }

  void _sync(IdeaFormState form) {
    if (_nameController.text != form.ideaName) {
      _nameController.text = form.ideaName;
    }
    if (_problemController.text != form.problemStatement) {
      _problemController.text = form.problemStatement;
    }
    if (_audienceController.text != form.targetAudience) {
      _audienceController.text = form.targetAudience;
    }
    if (_revenueController.text != form.revenueModel) {
      _revenueController.text = form.revenueModel;
    }
    if (_budgetController.text != form.budget) {
      _budgetController.text = form.budget;
    }
    if (_teamController.text != form.teamSize) {
      _teamController.text = form.teamSize;
    }
  }

  Future<void> _submit() async {
    final state = context.read<EvaluationState>();

    if (!state.isValid) {
      state.revealAllErrors();
      state.setSubmitError('Check the highlighted fields and try again.');
      return;
    }

    state.setLoading(true);
    state.setSubmitError(null);

    final form = state.form;
    int? id;

    try {
      id = await context.read<AppState>().evaluate(
            ideaName: form.ideaName.trim(),
            category: form.category,
            problemStatement: form.problemStatement.trim(),
            targetAudience: form.targetAudience.trim(),
            revenueModel: form.revenueModel.trim(),
            budget: double.tryParse(form.budget.trim()) ?? 0,
            teamSize: int.tryParse(form.teamSize.trim()) ?? 0,
          );
    } catch (e, stackTrace) {
      debugPrint('========== EVALUATION ERROR ==========');
      debugPrint('Error: $e');
      debugPrint('Stack trace: $stackTrace');
      debugPrint('======================================');
      id = null;
    }

    if (!mounted) return;

    state.setLoading(false);

    if (id == null) {
      state.setSubmitError(
        'Could not evaluate this idea. Check your inputs and try again.',
      );
      return;
    }

    context.push(VxRoutes.ideaResult(id));
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final state = context.watch<EvaluationState>();
    final form = state.form;
    _hydrateDemo(app, state);
    _sync(form);

    return ListView(
      padding: const EdgeInsets.all(VxSpacing.md),
      children: [
        Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(maxWidth: VxTokens.maxContentWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                VxHero(
                  eyebrow: 'TRANSPARENT SCORING',
                  title: 'Evaluate your idea',
                  subtitle:
                      'A transparent score from sentiment, aspects, TF-IDF and your inputs.',
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child:
                            Icon(Icons.lightbulb_outline, color: Colors.white),
                      ),
                      const Spacer(),
                      Flexible(
                        child: Text(
                          'EXPLAINABLE • EVIDENCE-BASED',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.7),
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: VxSpacing.md),
                VxStepProgress(
                  steps: const ['Idea', 'Inputs', 'What-if', 'Verdict'],
                  current: state.isValid
                      ? 3
                      : state.touched.isNotEmpty
                          ? 2
                          : 1,
                ),
                if (app.demoMode) ...[
                  const SizedBox(height: VxSpacing.md),
                  VxTonalCard(
                    color: VxColors.warningContainer,
                    child: Row(
                      children: [
                        const Icon(Icons.auto_awesome,
                            color: VxColors.warning, size: 18),
                        const SizedBox(width: VxSpacing.sm),
                        Expanded(
                          child: Text(
                            'Sample benchmark loaded — the bundled idea is prefilled.',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: VxColors.warning),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: VxSpacing.md),
                VxSectionHeader(
                  title: 'Sample benchmark',
                  subtitle:
                      'Load the bundled idea to walk through the full evaluation flow.',
                  icon: Icons.auto_awesome,
                  actionLabel: 'Load sample idea',
                  onAction: () {
                    state.loadDemoIdea();
                    if (!app.demoMode) app.setDemoMode(true);
                  },
                ),
                const SizedBox(height: VxSpacing.xs),
                VxTonalCard(
                  padding: const EdgeInsets.all(VxSpacing.lg),
                  child: Column(
                    children: [
                      VxTextField(
                        label: 'Idea name',
                        controller: _nameController,
                        error: state.visibleError('ideaName'),
                        hint: 'StudyLoop',
                        prefixIcon: Icons.business_outlined,
                        onChanged: (value) => state.onField('ideaName', value),
                        onSubmitted: (_) => FocusScope.of(context).nextFocus(),
                      ),
                      const SizedBox(height: VxSpacing.md),
                      DropdownButtonFormField<String>(
                        initialValue: form.category,
                        decoration: InputDecoration(
                          labelText: 'Category',
                          filled: true,
                          fillColor: Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(
                                color: Theme.of(context)
                                    .colorScheme
                                    .outline
                                    .withValues(alpha: 0.35)),
                          ),
                        ),
                        items: [
                          for (final category in EvaluationState.categories)
                            DropdownMenuItem(
                                value: category, child: Text(category)),
                        ],
                        onChanged: (value) {
                          if (value != null) state.onField('category', value);
                        },
                      ),
                      const SizedBox(height: VxSpacing.md),
                      VxTextField(
                        label: 'Problem statement',
                        controller: _problemController,
                        error: state.visibleError('problemStatement'),
                        hint: 'Describe the problem in concrete terms',
                        maxLength: 600,
                        maxLines: 5,
                        onChanged: (value) =>
                            state.onField('problemStatement', value),
                        onSubmitted: (_) => FocusScope.of(context).nextFocus(),
                      ),
                      const SizedBox(height: VxSpacing.md),
                      VxTextField(
                        label: 'Target audience',
                        controller: _audienceController,
                        error: state.visibleError('targetAudience'),
                        hint: 'Who has this problem?',
                        onChanged: (value) =>
                            state.onField('targetAudience', value),
                        onSubmitted: (_) => FocusScope.of(context).nextFocus(),
                      ),
                      const SizedBox(height: VxSpacing.md),
                      VxTextField(
                        label: 'Revenue model',
                        controller: _revenueController,
                        error: state.visibleError('revenueModel'),
                        hint: 'How will this make money?',
                        onChanged: (value) =>
                            state.onField('revenueModel', value),
                        onSubmitted: (_) => FocusScope.of(context).nextFocus(),
                      ),
                      const SizedBox(height: VxSpacing.md),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: VxTextField(
                              label: 'Budget (₹)',
                              controller: _budgetController,
                              error: state.visibleError('budget'),
                              hint: '85000',
                              keyboardType: TextInputType.number,
                              onChanged: (value) =>
                                  state.onField('budget', value),
                              onSubmitted: (_) =>
                                  FocusScope.of(context).nextFocus(),
                            ),
                          ),
                          const SizedBox(width: VxSpacing.md),
                          Expanded(
                            child: VxTextField(
                              label: 'Team size',
                              controller: _teamController,
                              error: state.visibleError('teamSize'),
                              hint: '3',
                              keyboardType: TextInputType.number,
                              onChanged: (value) =>
                                  state.onField('teamSize', value),
                              onSubmitted: (_) => _submit(),
                            ),
                          ),
                        ],
                      ),
                      if (state.submitError != null) ...[
                        const SizedBox(height: VxSpacing.md),
                        Text(state.submitError!,
                            style: const TextStyle(
                                color: VxColors.negative, fontSize: 13),
                            textAlign: TextAlign.center),
                      ],
                      const SizedBox(height: VxSpacing.lg),
                      VxGradientButton(
                        label: 'Evaluate idea',
                        onPressed: _submit,
                        enabled: !state.isLoading,
                        loading: state.isLoading,
                        icon: Icons.analytics_outlined,
                      ),
                      const SizedBox(height: VxSpacing.sm),
                      Text(
                        'No black box — just transparent rules you can inspect.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context)
                            .textTheme
                            .labelSmall
                            ?.copyWith(color: VxColors.muted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: VxSpacing.md),
                _WhatIfPanel(
                  form: form,
                  companies: app.companies,
                  reviews: app.reviews,
                ),
                const SizedBox(height: VxSpacing.lg),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Live what-if lab: budget, team, price point and segment are recomputed on
/// every change with the same classical formulas used by the saved verdict.
class _WhatIfPanel extends StatefulWidget {
  const _WhatIfPanel({
    required this.form,
    required this.companies,
    required this.reviews,
  });

  final IdeaFormState form;
  final List<CompanyEntity> companies;
  final List<ReviewEntity> reviews;

  @override
  State<_WhatIfPanel> createState() => _WhatIfPanelState();
}

class _WhatIfPanelState extends State<_WhatIfPanel> {
  static const segments = [
    'Not set',
    'Students',
    'Professionals',
    'SMB',
    'Enterprise'
  ];

  late double _budget;
  late int _team;
  double _price = 199;
  String _segment = segments.first;
  int? _lastProjectionKey;
  EvaluationResult? _lastBase;
  WhatIfProjection? _lastProjection;

  @override
  void initState() {
    super.initState();
    _budget =
        (double.tryParse(widget.form.budget) ?? 85000).clamp(0.0, 300000.0);
    _team = int.tryParse(widget.form.teamSize) ?? 3;
  }

  EvaluationInput get _input => EvaluationInput(
        ideaName: widget.form.ideaName,
        category: widget.form.category,
        problemStatement: widget.form.problemStatement,
        targetAudience: widget.form.targetAudience,
        revenueModel: widget.form.revenueModel,
        budget: _budget <= 0 ? 1 : _budget,
        teamSize: _team < 1 ? 1 : _team,
        pricePoint: _price,
        segment: _segment == segments.first ? '' : _segment,
      );

  @override
  Widget build(BuildContext context) {
    // Both engines walk 25 companies / 150 reviews. Recompute only when an
    // actual input changes — not on every ancestor rebuild or keystroke.
    final input = _input;
    final key = Object.hash(
      identityHashCode(widget.companies),
      identityHashCode(widget.reviews),
      input.ideaName,
      input.category,
      input.problemStatement,
      input.targetAudience,
      input.revenueModel,
      input.budget,
      input.teamSize,
      _budget,
      _team,
      _price,
      _segment,
    );
    if (key != _lastProjectionKey ||
        _lastBase == null ||
        _lastProjection == null) {
      final base = ViabilityEngine.evaluate(
        input,
        widget.companies,
        widget.reviews,
      );
      _lastBase = base;
      _lastProjection = ViabilityV2.project(input, base.breakdown);
      _lastProjectionKey = key;
    }
    final projection = _lastProjection!;
    final positive = projection.delta >= 0;

    return VxTonalCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          VxSectionHeader(
            title: 'Live what-if lab',
            subtitle: 'Preview alternatives — the saved verdict never changes',
            icon: Icons.tune,
          ),
          const SizedBox(height: VxSpacing.md),
          _slider(
            label: 'Budget',
            value: _budget,
            min: 0,
            max: 300000,
            divisions: 60,
            display: '₹${_budget.round()}',
            onChanged: (value) => setState(() => _budget = value),
          ),
          _slider(
            label: 'Team size',
            value: _team.toDouble(),
            min: 1,
            max: 12,
            divisions: 11,
            display: '$_team',
            onChanged: (value) => setState(() => _team = value.round()),
          ),
          _slider(
            label: 'Price point',
            value: _price,
            min: 0,
            max: 1000,
            divisions: 100,
            display: '₹${_price.round()}',
            onChanged: (value) => setState(() => _price = value),
          ),
          const SizedBox(height: VxSpacing.sm),
          DropdownButtonFormField<String>(
            initialValue: _segment,
            decoration: InputDecoration(
              labelText: 'Primary segment',
              filled: true,
              fillColor: Theme.of(context).colorScheme.surfaceContainerHighest,
            ),
            items: [
              for (final segment in segments)
                DropdownMenuItem(value: segment, child: Text(segment)),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _segment = value);
            },
          ),
          const SizedBox(height: VxSpacing.md),
          VxTonalCard(
            color: (positive ? VxColors.positive : VxColors.negative)
                .withValues(alpha: 0.10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Live projection (not saved)',
                          style: Theme.of(context).textTheme.labelSmall),
                      Text('${projection.score.round()} / 100',
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(
                                color: positive
                                    ? VxColors.positive
                                    : VxColors.negative,
                                fontWeight: FontWeight.w800,
                              )),
                    ],
                  ),
                ),
                Text(
                  '${positive ? '+' : ''}${projection.delta.toInt()}',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: positive ? VxColors.positive : VxColors.negative,
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(height: VxSpacing.xs),
          Text(
            '${projection.note} · Saved baseline: '
            '${_lastBase!.breakdown.viability.round()} / 100 '
            '(${_lastBase!.verdict})',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: VxTokens.muted(context),
                ),
          ),
        ],
      ),
    );
  }

  Widget _slider({
    required String label,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required String display,
    required ValueChanged<double> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(label, style: Theme.of(context).textTheme.bodySmall),
            const Spacer(),
            Text(display, style: Theme.of(context).textTheme.labelMedium),
          ],
        ),
        Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          divisions: divisions,
          label: display,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
