import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:venturex/core/biometric_service.dart';
import 'package:venturex/core/routes.dart';
import 'package:venturex/core/settings_store.dart';
import 'package:venturex/core/theme.dart';
import 'package:venturex/data/models.dart';
import 'package:venturex/state/app_state.dart';
import 'package:venturex/state/evaluation_state.dart';
import 'package:venturex/ui/widgets/design.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _runDemo(BuildContext context) async {
    final app = context.read<AppState>();
    final evaluator = context.read<EvaluationState>();
    evaluator.loadDemoIdea();
    await app.setDemoMode(true);
    if (!context.mounted) return;
    final form = IdeaFormState.demo;
    final id = await app.evaluate(
      ideaName: form.ideaName,
      category: form.category,
      problemStatement: form.problemStatement,
      targetAudience: form.targetAudience,
      revenueModel: form.revenueModel,
      budget: 85000,
      teamSize: 3,
    );
    if (!context.mounted) return;
    if (id != null) {
      context.go(VxRoutes.ideaResult(id));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not run the demo evaluation.'),
          backgroundColor: VxColors.negative,
        ),
      );
    }
  }

  Future<void> _openSample(BuildContext context) async {
    final app = context.read<AppState>();
    final evaluator = context.read<EvaluationState>();
    evaluator.loadDemoIdea();
    await app.setDemoMode(true);
    if (!context.mounted) return;
    context.go(VxRoutes.evaluate);
  }

  Future<void> _logout(BuildContext context) async {
    await context.read<AppState>().logout();
    if (!context.mounted) return;
    context.go(VxRoutes.login);
  }

  Future<void> _toggleBiometrics(BuildContext context, bool enabled) async {
    final settings = context.read<SettingsStore>();
    if (enabled) {
      final ok = await context.read<BiometricService>().authenticate(
            reason: 'Confirm it is you before enabling biometric unlock',
          );
      if (!ok && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Biometric confirmation was not completed.')),
        );
        return;
      }
    }
    await settings.setBiometrics(enabled);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final settings = context.watch<SettingsStore>();
    final user = app.user;
    if (user == null) return const SizedBox();

    final steps = [
      ('Sentiment', 'Each review becomes a positive, mixed or negative signal.', VxColors.primary),
      ('Aspects', 'Price, UX, support and reliability are checked separately.', VxColors.tertiary),
      ('TF-IDF', 'Your idea text is compared with every company description.', VxColors.secondary),
      ('Weighted score', 'Demand, gaps, competition and feasibility form one verdict.', VxColors.brandEnd),
    ];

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
                      shape: BoxShape.circle,
                    ),
                    child: const BrandMark(size: 44),
                  ),
                  const SizedBox(width: VxSpacing.md),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('VentureX',
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(color: Colors.white)),
                      Text('FOUNDER WORKSPACE',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: Colors.white.withValues(alpha: 0.75),
                              )),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: VxSpacing.lg),
              Text('Signed in as',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: Colors.white.withValues(alpha: 0.75),
                      )),
              Text(user.displayName,
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(color: Colors.white)),
              const SizedBox(height: 3),
              Text(user.email,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.9),
                      )),
              const SizedBox(height: VxSpacing.md),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(50),
                ),
                child: Text('Founder account',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        )),
              ),
            ],
          ),
        ),
        const SizedBox(height: VxSpacing.md),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: VxColors.secondary.withValues(alpha: 0.13),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Icon(Icons.auto_awesome,
                        color: VxColors.secondary, size: 22),
                  ),
                  const SizedBox(width: VxSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Run demo evaluation',
                            style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 4),
                        Text(
                          'Loads a pre-filled idea and runs the evaluator instantly. '
                          'The 25 seeded companies and 150 reviews are always available.',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: VxColors.muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: VxSpacing.md),
              VxGradientButton(
                label: 'Run demo evaluation',
                icon: Icons.play_arrow,
                onPressed: () => _runDemo(context),
              ),
            ],
          ),
        ),
        const SizedBox(height: VxSpacing.md),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: VxColors.primary.withValues(alpha: 0.13),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Icon(Icons.play_arrow,
                        color: VxColors.primary, size: 22),
                  ),
                  const SizedBox(width: VxSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Explore the sample idea',
                            style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 4),
                        Text(
                          'Open the pre-filled idea in the editor, tweak the inputs, '
                          'then evaluate it yourself.',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: VxColors.muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: VxSpacing.md),
              VxGradientButton(
                label: 'Open sample idea in form',
                icon: Icons.edit_note,
                brush: VxColors.coolGradient,
                onPressed: () => _openSample(context),
              ),
            ],
          ),
        ),
        const SizedBox(height: VxSpacing.md),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Demo mode',
                    style: Theme.of(context).textTheme.titleSmall),
                subtitle: Text(
                  'Highlight the pre-filled sample idea in the evaluator.',
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: VxColors.muted),
                ),
                value: app.demoMode,
                onChanged: (value) => app.setDemoMode(value),
              ),
              const Divider(height: VxSpacing.lg),
              SectionHeading(
                  title: 'Appearance & privacy',
                  subtitle: 'Preferences are stored only on this device'),
              const SizedBox(height: VxSpacing.sm),
              DropdownButtonFormField<VxThemeMode>(
                initialValue: settings.themeMode.value,
                decoration: const InputDecoration(labelText: 'Theme'),
                items: const [
                  DropdownMenuItem(value: VxThemeMode.system, child: Text('System')),
                  DropdownMenuItem(value: VxThemeMode.light, child: Text('Light')),
                  DropdownMenuItem(value: VxThemeMode.dark, child: Text('Dark')),
                ],
                onChanged: (value) {
                  if (value != null) settings.setThemeMode(value);
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Material You colors'),
                subtitle: const Text('Use the wallpaper palette on Android 12+'),
                value: settings.dynamicColor.value,
                onChanged: (value) => settings.setDynamicColor(value),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Biometric unlock'),
                subtitle: const Text('Optional; the app works without it'),
                value: settings.biometrics.value,
                onChanged: (value) => _toggleBiometrics(context, value),
              ),
              if (settings.lastUpdated.value != null)
                Padding(
                  padding: const EdgeInsets.only(top: VxSpacing.sm),
                  child: Text(
                    'Analytics last updated: ${settings.lastUpdated.value}',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ),
              const Divider(height: VxSpacing.lg),
              SectionHeading(
                  title: 'How it works',
                  subtitle: 'Four steps to an explainable verdict'),
              const SizedBox(height: VxSpacing.md),
              ...steps.asMap().entries.map(
                    (entry) => Padding(
                      padding: EdgeInsets.only(
                          bottom: entry.key == steps.length - 1 ? 0 : VxSpacing.md),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          RankBadge(rank: entry.key + 1, color: entry.value.$3),
                          const SizedBox(width: VxSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(entry.value.$1,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall
                                        ?.copyWith(fontWeight: FontWeight.w700)),
                                const SizedBox(height: 3),
                                Text(entry.value.$2,
                                    style: Theme.of(context).textTheme.bodySmall),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              const SizedBox(height: VxSpacing.md),
              Text(
                'Everything runs on-device: no internet connection or AI service is used.',
                style: Theme.of(context)
                    .textTheme
                    .labelSmall
                    ?.copyWith(color: VxColors.muted),
              ),
            ],
          ),
        ),
        const SizedBox(height: VxSpacing.md),
        OutlinedButton.icon(
          onPressed: () => _logout(context),
          icon: const Icon(Icons.logout),
          label: const Text('Log out'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            side: const BorderSide(color: VxColors.primary),
            foregroundColor: VxColors.primary,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
        ),
        const SizedBox(height: VxSpacing.lg),
      ],
    );
  }
}
