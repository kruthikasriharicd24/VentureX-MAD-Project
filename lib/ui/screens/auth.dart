import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:venturex/core/config.dart';
import 'package:venturex/core/designsystem/components.dart';
import 'package:venturex/core/routes.dart';
import 'package:venturex/core/validator.dart';
import 'package:venturex/state/app_state.dart';
import 'package:venturex/ui/widgets/design.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.isRegister});

  final bool isRegister;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final Set<String> _touched = {};
  bool _obscure = true;
  bool _loading = false;
  String? _submitError;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String? _error(String field) {
    if (!_touched.contains(field)) return null;
    switch (field) {
      case 'name':
        return Validator.displayName(_nameController.text);
      case 'email':
        return Validator.email(_emailController.text);
      case 'password':
        return Validator.password(_passwordController.text);
      default:
        return null;
    }
  }

  void _touch(String field) {
    setState(() => _touched.add(field));
  }

  Future<void> _submit() async {
    setState(() {
      _touched.addAll(['email', 'password', if (widget.isRegister) 'name']);
      _submitError = null;
    });
    if (_error('email') != null ||
        _error('password') != null ||
        (widget.isRegister && _error('name') != null)) {
      setState(() => _submitError = 'Check the highlighted fields and try again.');
      return;
    }
    setState(() => _loading = true);
    final app = context.read<AppState>();
    String? error;
    try {
      error = widget.isRegister
          ? await app.register(_nameController.text, _emailController.text,
              _passwordController.text)
          : await app.login(_emailController.text, _passwordController.text);
    } catch (_) {
      error = 'Could not sign in right now. Please try again.';
    }
    if (!mounted) return;
    setState(() {
      _loading = false;
      _submitError = error;
    });
    if (error == null) {
      context.go(VxRoutes.home);
    }
  }

  void _fillDemo() {
    setState(() {
      _emailController.text = 'demo@venturex.app';
      _passwordController.text = 'Demo1234';
      _touched.clear();
      _submitError = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 980;
            final form = ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!wide) ...[
                    _AuthBrandPanel(isRegister: widget.isRegister, compact: true),
                    const SizedBox(height: VxSpacing.lg),
                  ],
                  VxEnter(
                    child: VxHero(
                      eyebrow: VxConfig.isCloudConfigured
                          ? 'VENTUREX · CLOUD WORKSPACE'
                          : 'VENTUREX · PRIVATE WORKSPACE',
                      title: widget.isRegister
                          ? 'Create your account'
                          : 'Welcome back',
                      subtitle: widget.isRegister
                          ? (VxConfig.isCloudConfigured
                              ? 'Publish ideas and collect real feedback from the community.'
                              : 'Your data stays on this device, always.')
                          : (VxConfig.isCloudConfigured
                              ? 'Your founder workspace, connected to the community.'
                              : 'Your private founder workspace, ready when you are.'),
                      child: Row(
                        children: [
                          const BrandMark(size: 36),
                          const SizedBox(width: VxSpacing.sm),
                          Expanded(
                            child: Text(
                              VxConfig.isCloudConfigured
                                  ? 'COMMUNITY  •  EXPLAINABLE  •  CONNECTED'
                                  : 'OFFLINE  •  EXPLAINABLE  •  ON-DEVICE',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                    color: Colors.white.withValues(alpha: 0.82),
                                    letterSpacing: 1.2,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: VxSpacing.lg),
                  VxTonalCard(
                    padding: const EdgeInsets.all(VxSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (widget.isRegister) ...[
                          VxTextField(
                            label: 'Full name',
                            controller: _nameController,
                            error: _error('name'),
                            hint: 'Ava Sharma',
                            prefixIcon: Icons.person_outline,
                            textInputAction: TextInputAction.next,
                            onChanged: (_) => _touch('name'),
                            onSubmitted: (_) => FocusScope.of(context).nextFocus(),
                          ),
                          const SizedBox(height: VxSpacing.md),
                        ],
                        VxTextField(
                          label: 'Email',
                          controller: _emailController,
                          error: _error('email'),
                          hint: 'you@example.com',
                          keyboardType: TextInputType.emailAddress,
                          prefixIcon: Icons.mail_outline,
                          textInputAction: TextInputAction.next,
                          onChanged: (_) => _touch('email'),
                          onSubmitted: (_) => FocusScope.of(context).nextFocus(),
                        ),
                        const SizedBox(height: VxSpacing.md),
                        VxTextField(
                          label: 'Password',
                          controller: _passwordController,
                          error: _error('password'),
                          hint: 'At least 8 characters',
                          obscureText: _obscure,
                          prefixIcon: Icons.lock_outline,
                          textInputAction: TextInputAction.done,
                          onChanged: (_) => _touch('password'),
                          onSubmitted: (_) => _submit(),
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: () =>
                                setState(() => _obscure = !_obscure),
                            icon: Icon(
                              _obscure
                                  ? Icons.visibility
                                  : Icons.visibility_off,
                              size: 16,
                            ),
                            label: Text(_obscure
                                ? 'Show password'
                                : 'Hide password'),
                          ),
                        ),
                        if (_submitError != null) ...[
                          const SizedBox(height: VxSpacing.xs),
                          Row(
                            children: [
                              Icon(Icons.error_outline,
                                  size: 16, color: VxTokens.negative(context)),
                              const SizedBox(width: VxSpacing.xs),
                              Expanded(
                                child: Text(
                                  _submitError!,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: VxTokens.negative(context),
                                      ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: VxSpacing.sm),
                        ],
                        VxPrimaryButton(
                          label: widget.isRegister
                              ? 'Create account'
                              : 'Sign in',
                          onPressed: _loading ? null : _submit,
                          loading: _loading,
                          icon: widget.isRegister
                              ? Icons.person_add_outlined
                              : Icons.login,
                        ),
                      ],
                    ),
                  ),
                  if (!widget.isRegister && !VxConfig.isCloudConfigured) ...[
                    const SizedBox(height: VxSpacing.md),
                    VxTonalCard(
                      color: scheme.primaryContainer,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.auto_awesome,
                                  color: VxTokens.primary(context), size: 18),
                              const SizedBox(width: VxSpacing.sm),
                              Text('Demo account',
                                  style: VxType.cardTitle(context)),
                            ],
                          ),
                          const SizedBox(height: VxSpacing.xs),
                          Text(
                            'demo@venturex.app / Demo1234',
                            style: VxType.caption(
                              context,
                              color: VxTokens.muted(context),
                            ),
                          ),
                          const SizedBox(height: VxSpacing.sm),
                          OutlinedButton.icon(
                            onPressed: _fillDemo,
                            icon: const Icon(Icons.auto_fix_high, size: 18),
                            label: const Text('Use demo account'),
                            style: OutlinedButton.styleFrom(
                              minimumSize:
                                  const Size.fromHeight(VxTokens.hitTarget),
                              side: BorderSide(color: VxTokens.primary(context)),
                              foregroundColor: VxTokens.primary(context),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(VxRadius.md),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: VxSpacing.md),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: VxSpacing.xs,
                    children: [
                      Text(
                        widget.isRegister
                            ? 'Already have an account?'
                            : 'New to VentureX?',
                        style: VxType.caption(
                          context,
                          color: VxTokens.muted(context),
                        ),
                      ),
                      TextButton(
                        onPressed: () => context.go(widget.isRegister
                            ? VxRoutes.login
                            : VxRoutes.register),
                        child: Text(widget.isRegister
                            ? 'Sign in'
                            : 'Create account'),
                      ),
                    ],
                  ),
                ],
              ),
            );

            if (wide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _AuthBrandPanel(isRegister: widget.isRegister),
                  ),
                  SizedBox(
                    width: (constraints.maxWidth - 64).clamp(460.0, 560.0),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: VxSpacing.md,
                        vertical: VxSpacing.lg,
                      ),
                      child: form,
                    ),
                  ),
                ],
              );
            }

            return SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: VxSpacing.md,
                  vertical: VxSpacing.md,
                ),
                child: form,
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Editorial split-panel used on wide screens and as a compact masthead on
/// phones. It deliberately reads like a product landing page, not a bare login
/// card, while keeping all interactive controls in the form beside it.
class _AuthBrandPanel extends StatelessWidget {
  const _AuthBrandPanel({required this.isRegister, this.compact = false});

  final bool isRegister;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final features = [
      ('01', 'Signal, not guesswork',
          'Review sentiment and aspects become one explainable score.'),
      ('02',
          VxConfig.isCloudConfigured
              ? 'Connected by design'
              : 'Nothing leaves the device',
          VxConfig.isCloudConfigured
              ? 'Supabase Auth, Storage and Realtime keep every screen in sync.'
              : 'No account sync, no cloud model, no internet permission.'),
      ('03', 'Decisions you can defend',
          'See competitors, sensitivities and confidence before you commit.'),
    ];
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(gradient: VxColors.coolGradient),
      child: Stack(
        children: [
          Positioned(
            right: compact ? -90 : -160,
            top: compact ? -130 : -200,
            child: VxBotanical(
              size: compact ? 280 : 460,
              color: Colors.white,
              opacity: 0.12,
              mirrored: true,
            ),
          ),
          Positioned(
            left: compact ? -100 : -180,
            bottom: compact ? -160 : -240,
            child: VxBotanical(
              size: compact ? 300 : 520,
              color: Colors.white,
              opacity: 0.08,
            ),
          ),
          Padding(
            padding: EdgeInsets.all(compact ? VxSpacing.lg : VxSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
              children: [
                Row(
                  children: [
                    const BrandMark(size: 44),
                    const SizedBox(width: VxSpacing.sm),
                    Text(
                      'VENTUREX',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 2.4,
                          ),
                    ),
                  ],
                ),
                SizedBox(height: compact ? VxSpacing.lg : VxSpacing.xxl),
                Text(
                  isRegister
                      ? 'Build your\nfounder signal.'
                      : 'Know before\nyou build.',
                  style: Theme.of(context)
                      .textTheme
                      .displayMedium
                      ?.copyWith(
                        color: Colors.white,
                        height: 1.05,
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: VxSpacing.md),
                Text(
                  VxConfig.isCloudConfigured
                      ? 'A connected decision desk for founders who would rather show the evidence than trust a black box.'
                      : 'A private decision desk for founders who would rather show the evidence than trust a black box.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.white.withValues(alpha: 0.78),
                      ),
                ),
                if (!compact) ...[
                  const Spacer(),
                  const SizedBox(height: VxSpacing.xl),
                  ...features.map(
                    (feature) => Padding(
                      padding: const EdgeInsets.only(bottom: VxSpacing.md),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            feature.$1,
                            style: Theme.of(context)
                                .textTheme
                                .labelLarge
                                ?.copyWith(
                                  color: VxColors.warningBright,
                                  fontWeight: FontWeight.w900,
                                ),
                          ),
                          const SizedBox(width: VxSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  feature.$2,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  feature.$3,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: Colors.white.withValues(alpha: 0.7),
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: VxSpacing.lg),
                  VxSentimentPill(
                    label: VxConfig.isCloudConfigured
                        ? 'CLOUD WORKSPACE'
                        : '100% ON-DEVICE',
                    icon: Icons.lock_outline,
                    color: Colors.white,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
