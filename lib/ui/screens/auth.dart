import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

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
      return;
    }
    setState(() => _loading = true);
    final app = context.read<AppState>();
    final String? error = widget.isRegister
        ? await app.register(
            _nameController.text, _emailController.text, _passwordController.text)
        : await app.login(_emailController.text, _passwordController.text);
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
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: VxSpacing.lg,
                        vertical: VxSpacing.lg,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          VxEnter(
                            child: VxHero(
                              eyebrow: 'VentureX · private workspace',
                              title: widget.isRegister
                                  ? 'Create your account'
                                  : 'Welcome back',
                              subtitle: widget.isRegister
                                  ? 'Your data stays on this device, always.'
                                  : 'Your private founder workspace, ready when you are.',
                              child: Row(
                                children: [
                                  const BrandMark(size: 36),
                                  const SizedBox(width: VxSpacing.sm),
                                  Expanded(
                                    child: Text(
                                      'OFFLINE  •  EXPLAINABLE  •  ON-DEVICE',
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
                                  onSubmitted: _submit,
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
                                  icon: widget.isRegister
                                      ? Icons.person_add_outlined
                                      : Icons.login,
                                ),
                              ],
                            ),
                          ),
                          if (!widget.isRegister) ...[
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
                                      minimumSize: const Size.fromHeight(VxTokens.hitTarget),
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
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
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
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
