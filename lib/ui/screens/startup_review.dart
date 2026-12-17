import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:venturex/core/designsystem/components.dart';
import 'package:venturex/core/routes.dart';
import 'package:venturex/core/validator.dart';
import 'package:venturex/state/app_state.dart';
import 'package:venturex/state/discovery_state.dart';

/// Structured feedback: rating, strengths, weaknesses and a suggestion.
class StartupReviewScreen extends StatefulWidget {
  const StartupReviewScreen({super.key, required this.ideaId});

  final String ideaId;

  @override
  State<StartupReviewScreen> createState() => _StartupReviewScreenState();
}

class _StartupReviewScreenState extends State<StartupReviewScreen> {
  int _rating = 0;
  final _title = TextEditingController();
  final _body = TextEditingController();
  final _suggestion = TextEditingController();
  final _strengthInput = TextEditingController();
  final _weaknessInput = TextEditingController();
  final _strengths = <String>[];
  final _weaknesses = <String>[];
  String? _error;

  @override
  void dispose() {
    for (final controller in [
      _title,
      _body,
      _suggestion,
      _strengthInput,
      _weaknessInput,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submit(DiscoveryState state) async {
    final titleError = Validator.reviewTitle(_title.text.trim());
    final bodyError = Validator.reviewText(_body.text.trim());
    if (_rating < 1) {
      setState(() => _error = 'Choose a rating from 1 to 5 stars');
      return;
    }
    if (titleError != null || bodyError != null) {
      setState(() => _error = titleError ?? bodyError);
      return;
    }
    final ok = await state.review(
      ideaId: widget.ideaId,
      rating: _rating,
      title: _title.text.trim(),
      body: _body.text.trim(),
      strengths: List.unmodifiable(_strengths),
      weaknesses: List.unmodifiable(_weaknesses),
      suggestion: _suggestion.text.trim(),
    );
    if (!mounted) return;
    if (!ok) {
      setState(() => _error = state.error ?? 'Could not publish your review.');
      return;
    }
    context.go(VxRoutes.startupDetail(widget.ideaId));
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<DiscoveryState>();
    final app = context.watch<AppState>();
    if (!app.isReviewer) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Reviewer feedback'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => context.go(VxRoutes.startupDetail(widget.ideaId)),
          ),
        ),
        body: Center(
          child: VxEmptyState(
            title: 'Reviewer account required',
            message:
                'Structured reviews are submitted by Reviewer accounts. This action is also enforced by database policies.',
            actionLabel: 'Back to idea',
            onAction: () => context.go(VxRoutes.startupDetail(widget.ideaId)),
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Write a review'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go(VxRoutes.startupDetail(widget.ideaId)),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(VxTokens.spaceMd),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: VxTonalCard(
                padding: const EdgeInsets.all(VxTokens.spaceLg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Your feedback shapes what gets built next',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: VxTokens.spaceXs),
                    Text(
                      'Be specific, constructive and honest.',
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(color: VxTokens.muted(context)),
                    ),
                    const SizedBox(height: VxTokens.spaceLg),
                    Text('Overall rating',
                        style: Theme.of(context).textTheme.labelLarge),
                    const SizedBox(height: VxTokens.spaceXs),
                    Row(
                      children: [
                        for (var value = 1; value <= 5; value++)
                          IconButton(
                            tooltip: '$value star${value > 1 ? 's' : ''}',
                            icon: Icon(
                              value <= _rating
                                  ? Icons.star_rounded
                                  : Icons.star_border_rounded,
                              color: VxColors.star,
                              size: 32,
                            ),
                            onPressed: () => setState(() => _rating = value),
                          ),
                      ],
                    ),
                    const SizedBox(height: VxTokens.spaceMd),
                    TextField(
                      controller: _title,
                      decoration: const InputDecoration(
                          labelText: 'Review title',
                          hintText: 'Summarise your verdict'),
                    ),
                    const SizedBox(height: VxTokens.spaceMd),
                    TextField(
                      controller: _body,
                      maxLines: 5,
                      decoration: const InputDecoration(
                          labelText: 'Your review',
                          hintText: 'What worked, what did not and why'),
                    ),
                    const SizedBox(height: VxTokens.spaceLg),
                    _chipInput(
                      label: 'Strengths',
                      hint: 'Add a strength',
                      controller: _strengthInput,
                      values: _strengths,
                      icon: Icons.plus_one,
                    ),
                    const SizedBox(height: VxTokens.spaceMd),
                    _chipInput(
                      label: 'Weaknesses',
                      hint: 'Add a weakness',
                      controller: _weaknessInput,
                      values: _weaknesses,
                      icon: Icons.remove,
                    ),
                    const SizedBox(height: VxTokens.spaceMd),
                    TextField(
                      controller: _suggestion,
                      maxLines: 3,
                      decoration: const InputDecoration(
                          labelText: 'Suggestion',
                          hintText: 'What should the founder change next?'),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: VxTokens.spaceMd),
                      Text(_error!,
                          style: TextStyle(
                              color: Theme.of(context).colorScheme.error)),
                    ],
                    const SizedBox(height: VxTokens.spaceLg),
                    VxPrimaryButton(
                      label: 'Publish review',
                      loading: state.busy,
                      onPressed: () => _submit(state),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chipInput({
    required String label,
    required String hint,
    required TextEditingController controller,
    required List<String> values,
    required IconData icon,
  }) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: VxTokens.spaceXs),
          TextField(
            controller: controller,
            decoration: InputDecoration(
              hintText: hint,
              suffixIcon: IconButton(
                tooltip: 'Add',
                icon: Icon(icon),
                onPressed: () {
                  final value = controller.text.trim();
                  if (value.isEmpty) return;
                  setState(() {
                    values.add(value);
                    controller.clear();
                  });
                },
              ),
            ),
            onSubmitted: (_) {
              final value = controller.text.trim();
              if (value.isEmpty) return;
              setState(() {
                values.add(value);
                controller.clear();
              });
            },
          ),
          const SizedBox(height: VxTokens.spaceXs),
          Wrap(
            spacing: VxTokens.spaceXs,
            children: [
              for (final value in values)
                Chip(
                  label: Text(value),
                  onDeleted: () => setState(() => values.remove(value)),
                ),
            ],
          ),
        ],
      );
}
