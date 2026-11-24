import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:venturex/core/routes.dart';
import 'package:venturex/core/theme.dart';
import 'package:venturex/data/models.dart';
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

  void _sync(IdeaFormState form) {
    if (_nameController.text != form.ideaName) _nameController.text = form.ideaName;
    if (_problemController.text != form.problemStatement) {
      _problemController.text = form.problemStatement;
    }
    if (_audienceController.text != form.targetAudience) {
      _audienceController.text = form.targetAudience;
    }
    if (_revenueController.text != form.revenueModel) {
      _revenueController.text = form.revenueModel;
    }
    if (_budgetController.text != form.budget) _budgetController.text = form.budget;
    if (_teamController.text != form.teamSize) _teamController.text = form.teamSize;
  }

  Future<void> _submit() async {
    final state = context.read<EvaluationState>();
    if (!state.isValid) {
      state.revealAllErrors();
      return;
    }
    state.setLoading(true);
    state.setSubmitError(null);
    final form = state.form;
    final id = await context.read<AppState>().evaluate(
          ideaName: form.ideaName.trim(),
          category: form.category,
          problemStatement: form.problemStatement.trim(),
          targetAudience: form.targetAudience.trim(),
          revenueModel: form.revenueModel.trim(),
          budget: double.tryParse(form.budget.trim()) ?? 0,
          teamSize: int.tryParse(form.teamSize.trim()) ?? 0,
        );
    if (!mounted) return;
    state.setLoading(false);
    if (id == null) {
      state.setSubmitError('Could not evaluate this idea. Check your inputs and try again.');
      return;
    }
    context.push(VxRoutes.ideaResult(id));
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final state = context.watch<EvaluationState>();
    final form = state.form;
    _sync(form);

    return ListView(
      padding: const EdgeInsets.all(VxSpacing.md),
      children: [
        GradientCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.lightbulb_outline, color: Colors.white),
                  ),
                  const Spacer(),
                  const Text('100% ON-DEVICE',
                      style: TextStyle(
                          color: Colors.white70,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8)),
                ],
              ),
              const SizedBox(height: VxSpacing.md),
              Text('Evaluate your idea',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      )),
              const SizedBox(height: VxSpacing.xs),
              Text(
                'A transparent score from sentiment, aspects, TF-IDF and your inputs.',
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: Colors.white.withValues(alpha: 0.85)),
              ),
            ],
          ),
        ),
        if (app.demoMode) ...[
          const SizedBox(height: VxSpacing.md),
          Container(
            padding: const EdgeInsets.all(VxSpacing.md),
            decoration: BoxDecoration(
              color: VxColors.warningContainer,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const Icon(Icons.auto_awesome, color: VxColors.warning, size: 18),
                const SizedBox(width: VxSpacing.sm),
                Expanded(
                  child: Text(
                    'Demo mode is on — the sample idea is loaded.',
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
        Row(
          children: [
            const Icon(Icons.auto_awesome, size: 17, color: VxColors.secondary),
            const SizedBox(width: 6),
            Text('Presentation shortcut',
                style: Theme.of(context).textTheme.titleSmall),
            const Spacer(),
            TextButton.icon(
              onPressed: () {
                state.loadDemoIdea();
                if (!app.demoMode) app.setDemoMode(true);
              },
              icon: const Icon(Icons.auto_fix_high, size: 17),
              label: const Text('Load demo idea'),
            ),
          ],
        ),
        const SizedBox(height: VxSpacing.xs),
        SectionCard(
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
              ),
              const SizedBox(height: VxSpacing.md),
              DropdownButtonFormField<String>(
                initialValue: form.category,
                decoration: InputDecoration(
                  labelText: 'Category',
                  filled: true,
                  fillColor: Colors.white,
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
                    DropdownMenuItem(value: category, child: Text(category)),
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
                onChanged: (value) => state.onField('problemStatement', value),
              ),
              const SizedBox(height: VxSpacing.md),
              VxTextField(
                label: 'Target audience',
                controller: _audienceController,
                error: state.visibleError('targetAudience'),
                hint: 'Who has this problem?',
                onChanged: (value) => state.onField('targetAudience', value),
              ),
              const SizedBox(height: VxSpacing.md),
              VxTextField(
                label: 'Revenue model',
                controller: _revenueController,
                error: state.visibleError('revenueModel'),
                hint: 'How will this make money?',
                onChanged: (value) => state.onField('revenueModel', value),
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
                      onChanged: (value) => state.onField('budget', value),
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
                      onChanged: (value) => state.onField('teamSize', value),
                    ),
                  ),
                ],
              ),
              if (state.submitError != null) ...[
                const SizedBox(height: VxSpacing.md),
                Text(state.submitError!,
                    style: const TextStyle(color: VxColors.negative, fontSize: 13),
                    textAlign: TextAlign.center),
              ],
              const SizedBox(height: VxSpacing.lg),
              VxGradientButton(
                label: 'Evaluate idea',
                onPressed: _submit,
                enabled: !state.isLoading,
                icon: Icons.analytics_outlined,
              ),
              const SizedBox(height: VxSpacing.sm),
              Text(
                'No AI, no internet — just transparent rules you can inspect.',
                textAlign: TextAlign.center,
                style: Theme.of(context)
                    .textTheme
                    .labelSmall
                    ?.copyWith(color: VxColors.muted),
              ),
            ],
          ),
        ),
        const SizedBox(height: VxSpacing.lg),
      ],
    );
  }
}
