import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:venturex/core/biometric_service.dart';
import 'package:venturex/core/config.dart';
import 'package:venturex/core/designsystem/components.dart';
import 'package:venturex/core/routes.dart';
import 'package:venturex/core/settings_store.dart';
import 'package:venturex/state/app_state.dart';
import 'package:venturex/ui/widgets/design.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  void _showFailure(BuildContext context, String message) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text(message), backgroundColor: VxTokens.negative(context)),
    );
  }

  Future<void> _openEvaluator(BuildContext context) async {
    context.go(VxRoutes.evaluate);
  }

  Future<void> _logout(BuildContext context) async {
    try {
      await context.read<AppState>().logout();
    } catch (_) {
      if (context.mounted) {
        _showFailure(context, 'Could not sign out. Please try again.');
      }
      return;
    }
    if (context.mounted) context.go(VxRoutes.login);
  }

  String _formatDate(DateTime? value) {
    if (value == null) return 'Not recorded';
    final local = value.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${local.year}-${two(local.month)}-${two(local.day)} '
        '${two(local.hour)}:${two(local.minute)}';
  }

  Future<void> _editProfile(BuildContext context, AppState app) async {
    final profile = app.cloudProfile;
    final name = TextEditingController(text: app.user?.displayName ?? '');
    final country = TextEditingController(text: profile?.country ?? '');
    final state = TextEditingController(text: profile?.stateRegion ?? '');
    final city = TextEditingController(text: profile?.city ?? '');
    final phone = TextEditingController(text: profile?.phone ?? '');
    final bio = TextEditingController(text: profile?.bio ?? '');
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit profile'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  controller: name,
                  decoration: const InputDecoration(labelText: 'Full name')),
              TextField(
                  controller: country,
                  decoration: const InputDecoration(labelText: 'Country')),
              TextField(
                  controller: state,
                  decoration:
                      const InputDecoration(labelText: 'State / Region')),
              TextField(
                  controller: city,
                  decoration: const InputDecoration(labelText: 'City')),
              TextField(
                  controller: phone,
                  decoration: const InputDecoration(labelText: 'Phone number'),
                  keyboardType: TextInputType.phone),
              TextField(
                  controller: bio,
                  decoration: const InputDecoration(labelText: 'Bio')),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Save')),
        ],
      ),
    );
    if (saved != true || !context.mounted) {
      name.dispose();
      country.dispose();
      state.dispose();
      city.dispose();
      phone.dispose();
      bio.dispose();
      return;
    }
    final attempt = await app.updateProfileDetails(
      name: name.text,
      country: country.text,
      stateRegion: state.text,
      city: city.text,
      phone: phone.text,
      bio: bio.text,
    );
    name.dispose();
    country.dispose();
    state.dispose();
    city.dispose();
    phone.dispose();
    bio.dispose();
    if (!context.mounted) return;
    if (attempt.error != null) {
      _showFailure(context, attempt.error!);
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Profile updated.')));
    }
  }

  Future<void> _toggleBiometrics(BuildContext context, bool enabled) async {
    final settings = context.read<SettingsStore>();
    if (enabled) {
      final ok = await context.read<BiometricService>().authenticate(
            reason: 'Confirm it is you before enabling biometric unlock',
          );
      if (!ok && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Biometric confirmation was not completed.')),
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
      (
        'Sentiment',
        'Each review becomes a positive, mixed or negative signal.',
        VxTokens.primary(context)
      ),
      (
        'Aspects',
        'Price, UX, support and reliability are checked separately.',
        VxColors.tertiary
      ),
      (
        'TF-IDF',
        'Your idea text is compared with every company description.',
        VxTokens.warning(context)
      ),
      (
        'Weighted score',
        'Demand, gaps, competition and feasibility form one verdict.',
        VxTokens.positive(context)
      ),
    ];

    return ListView(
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
                  eyebrow:
                      '${(app.cloudProfile?.role ?? 'FOUNDER').toUpperCase()} WORKSPACE',
                  title: user.displayName,
                  subtitle: user.email,
                  child: Wrap(
                    spacing: VxTokens.spaceSm,
                    runSpacing: VxTokens.spaceSm,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const BrandMark(size: 44),
                      VxSentimentPill(
                        label:
                            (app.cloudProfile?.role ?? 'account').toUpperCase(),
                        icon: Icons.verified_outlined,
                        color: VxTokens.onBrand(context),
                      ),
                      VxSentimentPill(
                        label: VxConfig.workspaceLabel.toUpperCase(),
                        icon: VxConfig.isCloudConfigured
                            ? Icons.cloud_done_outlined
                            : Icons.cloud_off_outlined,
                        color: VxTokens.onBrand(context),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: VxTokens.spaceLg),
                LayoutBuilder(
                  builder: (context, constraints) => Wrap(
                    spacing: VxTokens.spaceMd,
                    runSpacing: VxTokens.spaceMd,
                    children: [
                      SizedBox(
                        width: constraints.maxWidth >= 720
                            ? (constraints.maxWidth - VxTokens.spaceMd * 2) / 3
                            : constraints.maxWidth,
                        child: VxMetricTile(
                          value: '${app.companies.length}',
                          label: 'Companies',
                          icon: Icons.business_outlined,
                          color: VxTokens.primary(context),
                        ),
                      ),
                      SizedBox(
                        width: constraints.maxWidth >= 720
                            ? (constraints.maxWidth - VxTokens.spaceMd * 2) / 3
                            : constraints.maxWidth,
                        child: VxMetricTile(
                          value: '${app.reviews.length}',
                          label: 'Reviews',
                          icon: Icons.rate_review_outlined,
                          color: VxTokens.warning(context),
                        ),
                      ),
                      SizedBox(
                        width: constraints.maxWidth >= 720
                            ? (constraints.maxWidth - VxTokens.spaceMd * 2) / 3
                            : constraints.maxWidth,
                        child: VxMetricTile(
                          value: '${app.evaluations.length}',
                          label: 'Evaluations',
                          icon: Icons.analytics_outlined,
                          color: VxTokens.positive(context),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: VxTokens.spaceLg),
                VxTonalCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      VxSectionHeader(
                        title: 'Account',
                        subtitle: VxConfig.isCloudConfigured
                            ? 'Managed by Supabase Auth'
                            : 'Supabase configuration required',
                        icon: Icons.person_outline,
                      ),
                      const SizedBox(height: VxTokens.spaceSm),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.badge_outlined),
                        title: const Text('Full name'),
                        subtitle: Text(user.displayName),
                        trailing: TextButton(
                          onPressed: () => _editProfile(context, app),
                          child: const Text('Edit'),
                        ),
                      ),
                      ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.mail_outline),
                          title: const Text('Email'),
                          subtitle: Text(user.email)),
                      ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.work_outline),
                          title: const Text('Role'),
                          subtitle: Text(
                              (app.cloudProfile?.role ?? 'entrepreneur')
                                  .toUpperCase())),
                      ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.location_on_outlined),
                          title: const Text('Location'),
                          subtitle: Text(
                              app.cloudProfile?.locationLabel.isNotEmpty == true
                                  ? app.cloudProfile!.locationLabel
                                  : 'Not set')),
                      ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.phone_outlined),
                          title: const Text('Phone'),
                          subtitle: Text(
                              (app.cloudProfile?.phone ?? '').isNotEmpty
                                  ? app.cloudProfile!.phone
                                  : 'Not set')),
                      ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.info_outline),
                          title: const Text('Bio'),
                          subtitle: Text(
                              (app.cloudProfile?.bio ?? '').isNotEmpty
                                  ? app.cloudProfile!.bio
                                  : 'No bio yet')),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.fingerprint),
                        title: const Text('User ID'),
                        subtitle: SelectableText(app.accountId,
                            style: VxType.caption(context,
                                    color: VxTokens.muted(context))
                                .copyWith(fontFamily: 'monospace')),
                      ),
                      ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.event_available_outlined),
                          title: const Text('Account created'),
                          subtitle: Text(_formatDate(app.accountCreatedAt))),
                      ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.update),
                          title: const Text('Profile updated'),
                          subtitle: Text(_formatDate(app.profileUpdatedAt))),
                    ],
                  ),
                ),
                const SizedBox(height: VxTokens.spaceMd),
                VxTonalCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      VxSectionHeader(
                        title: 'Workspace',
                        subtitle: VxConfig.workspaceLabel,
                        icon: Icons.space_dashboard_outlined,
                      ),
                      const SizedBox(height: VxTokens.spaceSm),
                      if (app.isReviewer) ...[
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.rate_review_outlined),
                          title: const Text('Reviewer workspace'),
                          subtitle: const Text(
                              'Your structured feedback and review history'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => context.go(VxRoutes.reviewer),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.auto_stories_outlined),
                          title: const Text('Browse startups'),
                          subtitle:
                              const Text('Find ideas that need your feedback'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => context.go(VxRoutes.discover),
                        ),
                      ] else ...[
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.auto_stories_outlined),
                          title: const Text('Publish an idea'),
                          subtitle:
                              const Text('Share your story with the community'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => context.go(VxRoutes.publish),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.dashboard_outlined),
                          title: const Text('Creator dashboard'),
                          subtitle: const Text(
                              'Published ideas, ratings and feedback'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => context.go(VxRoutes.creator),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.analytics_outlined),
                          title: const Text('Feedback analytics'),
                          subtitle: const Text(
                              'Signals calculated from stored reviews'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => context.go(VxRoutes.feedback),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.analytics_outlined),
                          title: const Text('Evaluation workspace'),
                          subtitle: const Text(
                              'Viability scoring and evaluation history'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => context.go(VxRoutes.dashboard),
                        ),
                      ],
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.notifications_none),
                        title: const Text('Notifications'),
                        subtitle: const Text(
                            'Activity from your connected workspace'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => context.go(VxRoutes.notifications),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: VxTokens.spaceMd),
                VxTonalCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: VxTokens.primary(context)
                                  .withValues(alpha: 0.12),
                              borderRadius: VxRadius.smAll,
                            ),
                            child: Icon(Icons.auto_awesome,
                                color: VxTokens.primary(context), size: 22),
                          ),
                          const SizedBox(width: VxTokens.spaceMd),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Evaluate an idea',
                                    style: VxType.cardTitle(context)),
                                const SizedBox(height: 4),
                                Text(
                                    'Open the evaluator and score a startup idea using real review signals.',
                                    style: VxType.caption(context,
                                        color: VxTokens.muted(context))),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: VxTokens.spaceMd),
                      VxPrimaryButton(
                          label: 'Open evaluator',
                          icon: Icons.play_arrow,
                          onPressed: () => _openEvaluator(context)),
                    ],
                  ),
                ),
                const SizedBox(height: VxTokens.spaceMd),
                VxTonalCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      VxSectionHeader(
                        title: 'Appearance & privacy',
                        subtitle: 'Preferences are stored in your workspace',
                        icon: Icons.tune,
                      ),
                      const SizedBox(height: VxTokens.spaceSm),
                      VxSegmented<VxThemeMode>(
                        values: VxThemeMode.values,
                        selected: settings.themeMode.value,
                        onChanged: settings.setThemeMode,
                        labelBuilder: (mode) => switch (mode) {
                          VxThemeMode.system => 'System',
                          VxThemeMode.light => 'Light',
                          VxThemeMode.dark => 'Dark',
                        },
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Material You colors'),
                        subtitle: const Text(
                            'Use the wallpaper palette on Android 12+'),
                        value: settings.dynamicColor.value,
                        onChanged: (value) => settings.setDynamicColor(value),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Biometric unlock'),
                        subtitle:
                            const Text('Optional; the app works without it'),
                        value: settings.biometrics.value,
                        onChanged: (value) => _toggleBiometrics(context, value),
                      ),
                      if (settings.lastUpdated.value != null)
                        Padding(
                          padding: const EdgeInsets.only(top: VxTokens.spaceSm),
                          child: Text(
                            'Analytics last updated: ${settings.lastUpdated.value}',
                            style: VxType.caption(context,
                                color: VxTokens.muted(context)),
                          ),
                        ),
                      const Divider(height: VxTokens.spaceLg),
                      VxSectionHeader(
                        title: 'How it works',
                        subtitle: 'Four steps to an explainable verdict',
                        icon: Icons.route_outlined,
                      ),
                      const SizedBox(height: VxTokens.spaceMd),
                      ...steps.asMap().entries.map(
                            (entry) => Padding(
                              padding: EdgeInsets.only(
                                  bottom: entry.key == steps.length - 1
                                      ? 0
                                      : VxTokens.spaceMd),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  RankBadge(
                                      rank: entry.key + 1,
                                      color: entry.value.$3),
                                  const SizedBox(width: VxTokens.spaceMd),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(entry.value.$1,
                                            style: VxType.cardTitle(context)),
                                        const SizedBox(height: 3),
                                        Text(entry.value.$2,
                                            style: VxType.caption(context,
                                                color:
                                                    VxTokens.muted(context))),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      const SizedBox(height: VxTokens.spaceMd),
                      Text(
                        VxConfig.isCloudConfigured
                            ? 'Scoring runs on-device from stored evidence; ideas and reviews sync through Supabase.'
                            : VxConfig.configErrorMessage,
                        style: VxType.caption(context,
                            color: VxTokens.muted(context)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: VxTokens.spaceLg),
                SizedBox(
                  height: VxTokens.hitTarget,
                  child: OutlinedButton.icon(
                    onPressed: () => _logout(context),
                    icon: const Icon(Icons.logout),
                    label: const Text('Log out'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: VxTokens.primary(context),
                      side: BorderSide(color: VxTokens.outline(context)),
                      shape:
                          RoundedRectangleBorder(borderRadius: VxRadius.mdAll),
                    ),
                  ),
                ),
                const SizedBox(height: VxTokens.spaceLg),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
