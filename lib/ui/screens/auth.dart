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
  final _confirmController = TextEditingController();
  final _countryController = TextEditingController();
  final _stateController = TextEditingController();
  final _cityController = TextEditingController();
  final _phoneController = TextEditingController();
  final Set<String> _touched = {};
  String _role = 'entrepreneur';
  bool _obscure = true;
  bool _loading = false;
  String? _submitError;
  String? _notice;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    _countryController.dispose();
    _stateController.dispose();
    _cityController.dispose();
    _phoneController.dispose();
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
      case 'confirm':
        return Validator.confirmPassword(
          _passwordController.text,
          _confirmController.text,
        );
      case 'role':
        return Validator.role(_role);
      case 'country':
        return Validator.locationField(_countryController.text, 'Country');
      case 'state':
        return Validator.locationField(_stateController.text, 'State/Region');
      case 'city':
        return Validator.locationField(_cityController.text, 'City');
      case 'phone':
        return Validator.phone(_phoneController.text);
      default:
        return null;
    }
  }

  void _touch(String field) {
    setState(() => _touched.add(field));
  }

  Future<void> _submit() async {
    final fields = <String>[
      'email',
      'password',
      if (widget.isRegister) ...[
        'name',
        'confirm',
        'role',
        'country',
        'state',
        'city',
        'phone'
      ],
    ];
    setState(() {
      _touched.addAll(fields);
      _submitError = null;
      _notice = null;
    });
    if (fields.any((field) => _error(field) != null)) {
      setState(
          () => _submitError = 'Check the highlighted fields and try again.');
      return;
    }
    setState(() => _loading = true);
    final app = context.read<AppState>();
    AuthAttempt attempt;
    try {
      attempt = widget.isRegister
          ? await app.register(
              name: _nameController.text,
              email: _emailController.text,
              password: _passwordController.text,
              confirmPassword: _confirmController.text,
              role: _role,
              country: _countryController.text,
              stateRegion: _stateController.text,
              city: _cityController.text,
              phone: _phoneController.text,
            )
          : await app.login(_emailController.text, _passwordController.text);
    } catch (_) {
      attempt = const AuthAttempt.failure(
        'Could not complete the request. Check your connection and try again.',
      );
    }
    if (!mounted) return;
    setState(() {
      _loading = false;
      _submitError = attempt.error;
      _notice = attempt.notice;
    });
    if (attempt.isSuccess && attempt.notice == null) {
      context.go(VxRoutes.home);
    }
  }

  Future<void> _forgotPassword() async {
    final result = await showDialog<AuthAttempt>(
      context: context,
      builder: (_) => _ForgotPasswordDialog(
        initialEmail: _emailController.text,
      ),
    );
    if (!mounted || result == null) return;
    setState(() {
      _submitError = result.error;
      _notice = result.notice;
    });
    if (result.notice != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.notice!)),
      );
    }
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
                    _AuthBrandPanel(
                        isRegister: widget.isRegister, compact: true),
                    const SizedBox(height: VxTokens.spaceLg),
                  ],
                  VxEnter(
                    child: VxHero(
                      eyebrow: 'VENTUREX',
                      title: widget.isRegister
                          ? 'Create your account'
                          : 'Welcome back',
                      subtitle: widget.isRegister
                          ? (VxConfig.isCloudConfigured
                              ? 'Publish ideas and collect real feedback from the community.'
                              : 'Configure Supabase to create an account and sync your workspace.')
                          : (VxConfig.isCloudConfigured
                              ? 'Your workspace, connected to the community.'
                              : 'Configure Supabase to sign in and load your workspace.'),
                      child: Row(
                        children: [
                          const BrandMark(size: 36),
                          const SizedBox(width: VxTokens.spaceSm),
                          Expanded(
                            child: Text(
                              'From bold ideas to informed decisions.',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelMedium
                                  ?.copyWith(
                                    color: Colors.white.withValues(alpha: 0.88),
                                    letterSpacing: 0.3,
                                    fontWeight: FontWeight.w500,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: VxTokens.spaceLg),
                  VxTonalCard(
                    padding: const EdgeInsets.all(VxTokens.spaceLg),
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
                            onSubmitted: (_) =>
                                FocusScope.of(context).nextFocus(),
                          ),
                          const SizedBox(height: VxTokens.spaceMd),
                          DropdownButtonFormField<String>(
                            value: _role,
                            decoration: InputDecoration(
                              labelText: 'Role',
                              prefixIcon: const Icon(Icons.badge_outlined),
                              errorText: _error('role'),
                            ),
                            items: const [
                              DropdownMenuItem(
                                  value: 'entrepreneur',
                                  child: Text('Entrepreneur')),
                              DropdownMenuItem(
                                  value: 'reviewer', child: Text('Reviewer')),
                            ],
                            onChanged: _loading
                                ? null
                                : (v) => setState(() {
                                      _role = v ?? 'entrepreneur';
                                      _touch('role');
                                    }),
                          ),
                          const SizedBox(height: VxTokens.spaceMd),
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
                          onSubmitted: (_) =>
                              FocusScope.of(context).nextFocus(),
                        ),
                        const SizedBox(height: VxTokens.spaceMd),
                        VxTextField(
                          label: 'Password',
                          controller: _passwordController,
                          error: _error('password'),
                          hint: 'At least 8 characters',
                          obscureText: _obscure,
                          prefixIcon: Icons.lock_outline,
                          textInputAction: widget.isRegister
                              ? TextInputAction.next
                              : TextInputAction.done,
                          onChanged: (_) {
                            _touch('password');
                            if (_touched.contains('confirm')) _touch('confirm');
                          },
                          onSubmitted: (_) => widget.isRegister
                              ? FocusScope.of(context).nextFocus()
                              : _submit(),
                        ),
                        if (widget.isRegister) ...[
                          const SizedBox(height: VxTokens.spaceMd),
                          VxTextField(
                            label: 'Confirm password',
                            controller: _confirmController,
                            error: _error('confirm'),
                            hint: 'Repeat your password',
                            obscureText: _obscure,
                            prefixIcon: Icons.lock_reset_outlined,
                            textInputAction: TextInputAction.next,
                            onChanged: (_) => _touch('confirm'),
                            onSubmitted: (_) =>
                                FocusScope.of(context).nextFocus(),
                          ),
                          const SizedBox(height: VxTokens.spaceMd),
                          VxTextField(
                            label: 'Country',
                            controller: _countryController,
                            error: _error('country'),
                            hint: 'India',
                            prefixIcon: Icons.public_outlined,
                            textInputAction: TextInputAction.next,
                            onChanged: (_) => _touch('country'),
                            onSubmitted: (_) =>
                                FocusScope.of(context).nextFocus(),
                          ),
                          const SizedBox(height: VxTokens.spaceMd),
                          VxTextField(
                            label: 'State / Region',
                            controller: _stateController,
                            error: _error('state'),
                            hint: 'Karnataka',
                            prefixIcon: Icons.map_outlined,
                            textInputAction: TextInputAction.next,
                            onChanged: (_) => _touch('state'),
                            onSubmitted: (_) =>
                                FocusScope.of(context).nextFocus(),
                          ),
                          const SizedBox(height: VxTokens.spaceMd),
                          VxTextField(
                            label: 'City',
                            controller: _cityController,
                            error: _error('city'),
                            hint: 'Bengaluru',
                            prefixIcon: Icons.location_city_outlined,
                            textInputAction: TextInputAction.next,
                            onChanged: (_) => _touch('city'),
                            onSubmitted: (_) =>
                                FocusScope.of(context).nextFocus(),
                          ),
                          const SizedBox(height: VxTokens.spaceMd),
                          VxTextField(
                            label: 'Phone number',
                            controller: _phoneController,
                            error: _error('phone'),
                            hint: '+91 98765 43210',
                            keyboardType: TextInputType.phone,
                            prefixIcon: Icons.phone_outlined,
                            textInputAction: TextInputAction.done,
                            onChanged: (_) => _touch('phone'),
                            onSubmitted: (_) => _submit(),
                          ),
                        ],
                        Row(
                          children: [
                            if (!widget.isRegister)
                              Expanded(
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: TextButton(
                                    onPressed:
                                        _loading ? null : _forgotPassword,
                                    child: const Text('Forgot password?'),
                                  ),
                                ),
                              )
                            else
                              const Spacer(),
                            TextButton.icon(
                              onPressed: () =>
                                  setState(() => _obscure = !_obscure),
                              icon: Icon(
                                _obscure
                                    ? Icons.visibility
                                    : Icons.visibility_off,
                                size: 16,
                              ),
                              label: Text(_obscure
                                  ? (widget.isRegister
                                      ? 'Show passwords'
                                      : 'Show password')
                                  : (widget.isRegister
                                      ? 'Hide passwords'
                                      : 'Hide password')),
                            ),
                          ],
                        ),
                        if (_notice != null) ...[
                          const SizedBox(height: VxTokens.spaceXs),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.info_outline,
                                  size: 16, color: VxTokens.primary(context)),
                              const SizedBox(width: VxTokens.spaceXs),
                              Expanded(
                                child: Text(
                                  _notice!,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: VxTokens.primary(context),
                                      ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: VxTokens.spaceSm),
                        ],
                        if (_submitError != null) ...[
                          const SizedBox(height: VxTokens.spaceXs),
                          Row(
                            children: [
                              Icon(Icons.error_outline,
                                  size: 16, color: VxTokens.negative(context)),
                              const SizedBox(width: VxTokens.spaceXs),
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
                          const SizedBox(height: VxTokens.spaceSm),
                        ],
                        VxPrimaryButton(
                          label:
                              widget.isRegister ? 'Create account' : 'Sign in',
                          onPressed: _loading ? null : _submit,
                          loading: _loading,
                          icon: widget.isRegister
                              ? Icons.person_add_outlined
                              : Icons.login,
                        ),
                      ],
                    ),
                  ),
                  if (!VxConfig.isCloudConfigured) ...[
                    const SizedBox(height: VxTokens.spaceMd),
                    VxTonalCard(
                      color: scheme.errorContainer.withValues(alpha: 0.35),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.cloud_off_outlined,
                              color: VxTokens.negative(context), size: 18),
                          const SizedBox(width: VxTokens.spaceSm),
                          Expanded(
                            child: Text(
                              VxConfig.configErrorMessage,
                              style: VxType.caption(context,
                                  color: VxTokens.muted(context)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: VxTokens.spaceMd),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: VxTokens.spaceXs,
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
                        child: Text(
                            widget.isRegister ? 'Sign in' : 'Create account'),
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
                        horizontal: VxTokens.spaceMd,
                        vertical: VxTokens.spaceLg,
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
                  horizontal: VxTokens.spaceMd,
                  vertical: VxTokens.spaceMd,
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
      (
        '01',
        'Signal, not guesswork',
        'Review sentiment and aspects become one explainable score.'
      ),
      (
        '02',
        VxConfig.isCloudConfigured
            ? 'Connected by design'
            : 'Connection required',
        VxConfig.isCloudConfigured
            ? 'Supabase Auth, Storage and Realtime keep every screen in sync.'
            : 'Configure Supabase Auth and the database before signing in.'
      ),
      (
        '03',
        'Decisions you can defend',
        'See competitors, sensitivities and confidence before you commit.'
      ),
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
            padding:
                EdgeInsets.all(compact ? VxTokens.spaceLg : VxTokens.spaceXl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
              children: [
                Row(
                  children: [
                    const BrandMark(size: 44),
                    const SizedBox(width: VxTokens.spaceSm),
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
                SizedBox(
                    height: compact ? VxTokens.spaceLg : VxTokens.spaceXxl),
                Text(
                  isRegister
                      ? 'Build your\nfounder signal.'
                      : 'Know before\nyou build.',
                  style: Theme.of(context).textTheme.displayMedium?.copyWith(
                        color: Colors.white,
                        height: 1.05,
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: VxTokens.spaceMd),
                Text(
                  VxConfig.isCloudConfigured
                      ? 'A connected decision desk for founders who would rather show the evidence than trust a black box.'
                      : 'A decision desk for founders who would rather show the evidence than trust a black box. Connect Supabase to enable accounts and shared data.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.white.withValues(alpha: 0.78),
                      ),
                ),
                if (!compact) ...[
                  const Spacer(),
                  const SizedBox(height: VxTokens.spaceXl),
                  ...features.map(
                    (feature) => Padding(
                      padding: const EdgeInsets.only(bottom: VxTokens.spaceMd),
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
                          const SizedBox(width: VxTokens.spaceMd),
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
                                        color:
                                            Colors.white.withValues(alpha: 0.7),
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: VxTokens.spaceLg),
                  VxSentimentPill(
                    label: VxConfig.isCloudConfigured
                        ? 'SUPABASE CONNECTED'
                        : 'SUPABASE SETUP REQUIRED',
                    icon: VxConfig.isCloudConfigured
                        ? Icons.cloud_done_outlined
                        : Icons.cloud_off_outlined,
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

/// Small modal that sends a Supabase recovery email. It reports its result to
/// the caller so the sign-in screen can show the notice inline afterwards.
class _ForgotPasswordDialog extends StatefulWidget {
  const _ForgotPasswordDialog({required this.initialEmail});

  final String initialEmail;

  @override
  State<_ForgotPasswordDialog> createState() => _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends State<_ForgotPasswordDialog> {
  late final TextEditingController _email =
      TextEditingController(text: widget.initialEmail);
  String? _error;
  bool _loading = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final emailError = Validator.email(_email.text);
    if (emailError != null) {
      setState(() => _error = emailError);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    final result =
        await context.read<AppState>().requestPasswordReset(_email.text);
    if (!mounted) return;
    setState(() => _loading = false);
    if (result.error != null) {
      setState(() => _error = result.error);
      return;
    }
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Reset your password'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Enter the email on your account. We will send a one-time link '
            'that lets you choose a new password.',
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: VxTokens.muted(context)),
          ),
          const SizedBox(height: VxTokens.spaceMd),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: InputDecoration(
              labelText: 'Email',
              hintText: 'you@example.com',
              errorText: _error,
              prefixIcon: const Icon(Icons.mail_outline),
            ),
            onSubmitted: (_) => _loading ? null : _send(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _loading ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _loading ? null : _send,
          child: Text(_loading ? 'Sending...' : 'Send reset link'),
        ),
      ],
    );
  }
}

/// Opened by the Supabase recovery deep link. The link signs the person in
/// with a short-lived recovery session, so this screen only needs the new
/// password and its confirmation.
class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  final Set<String> _touched = {};
  bool _obscure = true;
  bool _loading = false;
  String? _errorText;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  String? _error(String field) {
    if (!_touched.contains(field)) return null;
    return field == 'password'
        ? Validator.password(_passwordController.text)
        : Validator.confirmPassword(
            _passwordController.text,
            _confirmController.text,
          );
  }

  Future<void> _submit() async {
    setState(() {
      _touched.addAll(['password', 'confirm']);
      _errorText = null;
    });
    if (_error('password') != null || _error('confirm') != null) {
      setState(
          () => _errorText = 'Check the highlighted fields and try again.');
      return;
    }
    setState(() => _loading = true);
    final app = context.read<AppState>();
    final attempt = await app.updatePassword(_passwordController.text);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _errorText = attempt.error;
    });
    if (attempt.isSuccess) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password updated. You are signed in.')),
      );
      context.go(VxRoutes.home);
    }
  }

  Future<void> _cancel() async {
    await context.read<AppState>().logout();
    if (mounted) context.go(VxRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(VxTokens.spaceMd),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  VxHero(
                    eyebrow: 'SECURE RECOVERY',
                    title: 'Choose a new password',
                    subtitle:
                        'Your recovery link worked. Set a new password to '
                        'finish signing in.',
                    child: const Row(
                      children: [
                        BrandMark(size: 36),
                        SizedBox(width: VxTokens.spaceSm),
                        VxSentimentPill(
                          label: 'ENCRYPTED SESSION',
                          icon: Icons.lock_outline,
                          color: Colors.white,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: VxTokens.spaceLg),
                  VxTonalCard(
                    padding: const EdgeInsets.all(VxTokens.spaceLg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        VxTextField(
                          label: 'New password',
                          controller: _passwordController,
                          error: _error('password'),
                          hint: 'At least 8 characters',
                          obscureText: _obscure,
                          prefixIcon: Icons.lock_outline,
                          textInputAction: TextInputAction.next,
                          onChanged: (_) {
                            setState(() => _touched.add('password'));
                          },
                        ),
                        const SizedBox(height: VxTokens.spaceMd),
                        VxTextField(
                          label: 'Confirm new password',
                          controller: _confirmController,
                          error: _error('confirm'),
                          hint: 'Repeat the new password',
                          obscureText: _obscure,
                          prefixIcon: Icons.lock_reset_outlined,
                          textInputAction: TextInputAction.done,
                          onChanged: (_) {
                            setState(() => _touched.add('confirm'));
                          },
                          onSubmitted: (_) => _submit(),
                        ),
                        Row(
                          children: [
                            TextButton.icon(
                              onPressed: () =>
                                  setState(() => _obscure = !_obscure),
                              icon: Icon(
                                _obscure
                                    ? Icons.visibility
                                    : Icons.visibility_off,
                                size: 16,
                              ),
                              label: Text(
                                _obscure ? 'Show passwords' : 'Hide passwords',
                              ),
                            ),
                          ],
                        ),
                        if (_errorText != null) ...[
                          Row(
                            children: [
                              Icon(Icons.error_outline,
                                  size: 16, color: VxTokens.negative(context)),
                              const SizedBox(width: VxTokens.spaceXs),
                              Expanded(
                                child: Text(
                                  _errorText!,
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
                          const SizedBox(height: VxTokens.spaceSm),
                        ],
                        VxPrimaryButton(
                          label: 'Update password',
                          onPressed: _loading ? null : _submit,
                          loading: _loading,
                          icon: Icons.check_circle_outline,
                        ),
                        const SizedBox(height: VxTokens.spaceSm),
                        TextButton(
                          onPressed: _loading ? null : _cancel,
                          child: const Text('Cancel and sign out'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
