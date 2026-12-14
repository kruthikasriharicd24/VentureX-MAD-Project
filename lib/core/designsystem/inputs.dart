import 'package:flutter/material.dart';

import 'package:venturex/core/designsystem/motion.dart';
import 'package:venturex/core/designsystem/shapes.dart';
import 'package:venturex/core/designsystem/tokens.dart';

/// Gradient primary action with a real 48dp hit target and optional busy state.
class VxPrimaryButton extends StatelessWidget {
  const VxPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.expand = true,
    this.brush = VxColors.brandGradient,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final bool expand;
  final Gradient brush;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    final scheme = Theme.of(context).colorScheme;
    final foreground = enabled ? VxTokens.onBrand(context) : scheme.onSurface;
    final content = Container(
      width: expand ? double.infinity : null,
      height: VxTokens.hitTarget,
      decoration: BoxDecoration(
        gradient: enabled
            ? brush
            : const LinearGradient(colors: [VxColors.beige, VxColors.stone]),
        borderRadius: VxRadius.mdAll,
        boxShadow: enabled ? VxElevation.tinted(VxColors.primary) : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: VxRadius.mdAll,
          onTap: enabled ? onPressed : null,
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (loading)
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: foreground,
                    ),
                  )
                else if (icon != null)
                  Icon(icon, color: foreground, size: 19),
                const SizedBox(width: VxTokens.spaceXs),
                Text(
                  label,
                  style: Theme.of(context)
                      .textTheme
                      .labelLarge
                      ?.copyWith(color: foreground, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return Semantics(button: true, enabled: enabled, child: content);
  }
}

class VxSearchField extends StatelessWidget {
  const VxSearchField({
    super.key,
    required this.controller,
    this.hint = 'Search',
    this.onChanged,
    this.onClear,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: const Icon(Icons.search_rounded),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear search',
                icon: const Icon(Icons.close_rounded),
                onPressed: () {
                  controller.clear();
                  onClear?.call();
                },
              ),
        filled: true,
        fillColor: VxTokens.surfaceTonal(context),
        contentPadding: const EdgeInsets.symmetric(horizontal: VxTokens.spaceMd),
        border: OutlineInputBorder(
          borderRadius: VxRadius.mdAll,
          borderSide: BorderSide(color: VxTokens.outline(context)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: VxRadius.mdAll,
          borderSide: BorderSide(color: VxTokens.outline(context)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: VxRadius.mdAll,
          borderSide: BorderSide(color: VxTokens.primary(context), width: 2),
        ),
      ),
    );
  }
}

class VxSegmented<T> extends StatelessWidget {
  const VxSegmented({
    super.key,
    required this.values,
    required this.selected,
    required this.onChanged,
    this.labelBuilder,
  });

  final List<T> values;
  final T selected;
  final ValueChanged<T> onChanged;
  final String Function(T value)? labelBuilder;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<T>(
      segments: [
        for (final value in values)
          ButtonSegment<T>(
            value: value,
            label: Text(labelBuilder?.call(value) ?? value.toString()),
          ),
      ],
      selected: <T>{selected},
      onSelectionChanged: (selection) {
        if (selection.isNotEmpty) onChanged(selection.first);
      },
      style: ButtonStyle(
        minimumSize: WidgetStateProperty.all(const Size(48, 48)),
      ),
    );
  }
}

/// Step indicator used by the evaluator wizard and onboarding.
class VxStepProgress extends StatelessWidget {
  const VxStepProgress({
    super.key,
    required this.steps,
    required this.current,
  });

  final List<String> steps;
  final int current;

  @override
  Widget build(BuildContext context) {
    final accent = VxTokens.primary(context);
    return Semantics(
      label: 'Step ${current + 1} of ${steps.length}: ${steps[current]}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(VxRadius.pill),
            child: TweenAnimationBuilder<double>(
              tween: Tween(
                begin: 0,
                end: (current + 1) / steps.length,
              ),
              duration: VxMotion.medium,
              curve: VxMotion.standard,
              builder: (context, progress, _) => LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                backgroundColor: accent.withValues(alpha: 0.12),
                valueColor: AlwaysStoppedAnimation<Color>(accent),
              ),
            ),
          ),
          const SizedBox(height: VxTokens.spaceXs),
          Wrap(
            spacing: VxTokens.spaceSm,
            children: [
              for (var i = 0; i < steps.length; i++)
                Text(
                  steps[i],
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: i == current
                            ? accent
                            : VxTokens.muted(context).withValues(alpha: 0.65),
                        fontWeight: i == current ? FontWeight.w800 : FontWeight.w500,
                      ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
