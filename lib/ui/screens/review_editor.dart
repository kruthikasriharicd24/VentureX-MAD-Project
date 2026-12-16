import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:venturex/core/designsystem/components.dart';
import 'package:venturex/data/models.dart';
import 'package:venturex/logic/aspects.dart';
import 'package:venturex/logic/sentiment.dart';
import 'package:venturex/state/app_state.dart';
import 'package:venturex/state/review_state.dart';
import 'package:venturex/ui/widgets/design.dart';

class ReviewEditorScreen extends StatefulWidget {
  const ReviewEditorScreen({
    super.key,
    required this.companyId,
    required this.reviewId,
  });

  final int companyId;
  final int reviewId;

  @override
  State<ReviewEditorScreen> createState() => _ReviewEditorScreenState();
}

class _ReviewEditorScreenState extends State<ReviewEditorScreen> {
  final _titleController = TextEditingController();
  final _textController = TextEditingController();

  @override
  void dispose() {
    _titleController.dispose();
    _textController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final app = context.read<AppState>();
      ReviewEntity? existing;
      for (final review in app.reviews) {
        if (review.id == widget.reviewId) {
          existing = review;
          break;
        }
      }
      context.read<ReviewState>().load(
            companyId: widget.companyId,
            review: existing,
          );
    });
  }

  Future<void> _submit() async {
    final state = context.read<ReviewState>();
    state.revealAllErrors();
    if (!state.isValid) {
      state.setSubmitError('Check the highlighted fields and try again.');
      return;
    }
    state.setLoading(true);
    state.setSubmitError(null);
    String? error;
    try {
      error = await context.read<AppState>().saveReview(
            reviewId: state.reviewId,
            companyId: state.companyId,
            rating: state.rating,
            title: state.title,
            text: state.text,
            aspects: state.aspects,
          );
    } catch (_) {
      error = 'Could not save the review right now. Please try again.';
    }
    if (!mounted) return;
    state.setLoading(false);
    if (error != null) {
      state.setSubmitError(error);
      return;
    }
    context.pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content:
            Text(widget.reviewId == 0 ? 'Review published' : 'Review updated'),
        backgroundColor: VxColors.positive,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final state = context.watch<ReviewState>();
    final company = app.companies
        .where((company) => company.id == widget.companyId)
        .toList();
    final liveScore = SentimentScorer.score(state.text);
    if (_titleController.text != state.title) {
      _titleController.text = state.title;
    }
    if (_textController.text != state.text) {
      _textController.text = state.text;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.reviewId == 0 ? 'Write a review' : 'Edit review'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(VxSpacing.md),
        children: [
          VxHero(
            eyebrow: 'COMMUNITY REVIEW',
            title: company.isEmpty ? 'Company' : company.first.name,
            subtitle: 'Your feedback helps other founders.',
            child: Row(
              children: [
                CompanyAvatar(
                  name: company.isEmpty ? 'Company' : company.first.name,
                  category: company.isEmpty ? 'SaaS' : company.first.category,
                ),
                const SizedBox(width: VxSpacing.sm),
                const VxSentimentPill(
                  label: 'PUBLISHED',
                  icon: Icons.lock_outline,
                  color: Colors.white,
                ),
              ],
            ),
          ),
          const SizedBox(height: VxSpacing.md),
          VxTonalCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Overall rating',
                    style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: VxSpacing.sm),
                Row(
                  children: List.generate(5, (index) {
                    final value = index + 1;
                    return IconButton(
                      onPressed: () => state.setRating(value),
                      icon: Icon(
                        value <= state.rating ? Icons.star : Icons.star_border,
                        color: value <= state.rating
                            ? VxColors.star
                            : VxTokens.muted(context).withValues(alpha: 0.45),
                        size: 34,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                    );
                  }),
                ),
                if (state.visibleError('rating') != null)
                  Text(state.visibleError('rating')!,
                      style: const TextStyle(
                          color: VxColors.negative, fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(height: VxSpacing.md),
          VxTonalCard(
            child: Column(
              children: [
                VxTextField(
                  label: 'Review title',
                  controller: _titleController,
                  onChanged: state.setTitle,
                  onSubmitted: (_) => FocusScope.of(context).nextFocus(),
                  error: state.visibleError('title'),
                  hint: 'Sum up your experience',
                  maxLength: 80,
                ),
                const SizedBox(height: VxSpacing.md),
                VxTextField(
                  label: 'Your review',
                  controller: _textController,
                  onChanged: state.setText,
                  error: state.visibleError('text'),
                  hint: 'What worked, what did not, and what should improve?',
                  maxLength: 500,
                  maxLines: 6,
                ),
              ],
            ),
          ),
          const SizedBox(height: VxSpacing.sm),
          Row(
            children: [
              const Icon(Icons.auto_awesome,
                  size: 15, color: VxColors.secondary),
              const SizedBox(width: 6),
              Text('Feedback tone preview: ',
                  style: Theme.of(context).textTheme.bodySmall),
              VxSentimentPill(
                  label: SentimentScorer.label(liveScore), score: liveScore),
            ],
          ),
          const SizedBox(height: VxSpacing.md),
          VxTonalCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                VxSectionHeader(
                  title: 'Common topics',
                  subtitle: 'Optional — helps explain what your review covers',
                ),
                const SizedBox(height: VxSpacing.sm),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final aspect in AspectExtractor.all)
                      FilterChip(
                        label: Text(AspectExtractor.label(aspect)),
                        selected: state.aspects.contains(aspect),
                        onSelected: (_) => state.toggleAspect(aspect),
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: state.aspects.contains(aspect)
                              ? Colors.white
                              : VxColors.muted,
                        ),
                        selectedColor: VxColors.primary,
                        backgroundColor: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHighest,
                        showCheckmark: false,
                      ),
                  ],
                ),
                if (state.detectedAspects.isNotEmpty) ...[
                  const SizedBox(height: VxSpacing.sm),
                  Text(
                    'Found in your review: ${state.detectedAspects.map(AspectExtractor.label).join(', ')}',
                    style: Theme.of(context)
                        .textTheme
                        .labelSmall
                        ?.copyWith(color: VxColors.muted),
                  ),
                ],
              ],
            ),
          ),
          if (state.submitError != null) ...[
            const SizedBox(height: VxSpacing.md),
            Text(state.submitError!,
                style: const TextStyle(color: VxColors.negative, fontSize: 13),
                textAlign: TextAlign.center),
          ],
          const SizedBox(height: VxSpacing.lg),
          VxGradientButton(
            label: widget.reviewId == 0 ? 'Publish review' : 'Save changes',
            onPressed: _submit,
            enabled: !state.isLoading,
            loading: state.isLoading,
            icon: Icons.save,
          ),
          const SizedBox(height: VxSpacing.lg),
        ],
      ),
    );
  }
}
