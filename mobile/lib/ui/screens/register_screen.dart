import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/auth_validation.dart';
import '../../core/routing/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../state/auth_controller.dart';
import '../../state/hub_tab_controller.dart';
import '../../state/profile_controller.dart';
import '../widgets/app_header.dart';
import '../widgets/rush_backdrop.dart';
import '../widgets/auth_form_field.dart';
import '../widgets/auth_form_shake.dart';
import '../widgets/primary_button.dart';
import '../widgets/rush_mascot.dart';
import '../widgets/secondary_button.dart';
import '../widgets/staggered_entrance.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _email = TextEditingController();
  var _obscure = true;
  var _succeeded = false;
  var _shakeSignal = 0;

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _password.dispose();
    _confirm.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final auth = context.read<AuthController>();
    if (_succeeded ||
        auth.busy ||
        !(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final email = _email.text.trim();
    final ok = await auth.register(
      _username.text.trim(),
      _password.text,
      email: email.isEmpty ? null : email,
    );
    if (!mounted) {
      return;
    }
    if (!ok) {
      setState(() => _shakeSignal++);
      return;
    }
    final display = _name.text.trim();
    if (display.isNotEmpty) {
      await context.read<ProfileController>().setDisplayName(
        display,
        ownerKey: auth.ownerKey,
      );
    }
    if (!mounted) {
      return;
    }
    setState(() => _succeeded = true);
    final reduce = MediaQuery.disableAnimationsOf(context);
    if (!reduce) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
    if (!mounted) {
      return;
    }
    context.read<HubTabController>().goTo(0);
    Navigator.popUntil(
      context,
      (route) => route.settings.name == AppRoutes.home || route.isFirst,
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    return RushScaffold(
      body: Stack(
        children: [
          const AuthDecorations(),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              child: Column(
                children: [
                  AppHeader(
                    title: 'Create account',
                    onBack: () => Navigator.pop(context),
                  ),
                  Expanded(
                    child: AutofillGroup(
                      child: Form(
                        key: _formKey,
                        child: AuthFormShake(
                          error: auth.error,
                          signal: _shakeSignal,
                          child: SingleChildScrollView(
                            child: Column(
                              children: [
                                const RushMascotHero(size: 120),
                                const SizedBox(height: AppSpacing.sm),
                                const StaggeredEntrance(
                                  index: 1,
                                  child: Text(
                                    'Join PuzzleRush',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 32,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xxs),
                                const StaggeredEntrance(
                                  index: 2,
                                  child: Text(
                                    'Pick a local display name, then a username and password for the leaderboard.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: AppColors.muted,
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.md),
                                StaggeredEntrance(
                                  index: 3,
                                  child: AuthFormField(
                                    controller: _name,
                                    label: 'Display name',
                                    textInputAction: TextInputAction.next,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                StaggeredEntrance(
                                  index: 4,
                                  child: AuthFormField(
                                    controller: _username,
                                    label: 'Username',
                                    textInputAction: TextInputAction.next,
                                    autofillHints: const [
                                      AutofillHints.username,
                                    ],
                                    formatters: [
                                      FilteringTextInputFormatter.allow(
                                        RegExp(r'[A-Za-z0-9_]'),
                                      ),
                                    ],
                                    validator: (value) =>
                                        validateUsername(value ?? ''),
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                StaggeredEntrance(
                                  index: 5,
                                  child: AuthFormField(
                                    controller: _password,
                                    label: 'Password',
                                    obscure: _obscure,
                                    onToggleObscure: () =>
                                        setState(() => _obscure = !_obscure),
                                    textInputAction: TextInputAction.next,
                                    autofillHints: const [
                                      AutofillHints.newPassword,
                                    ],
                                    validator: (value) =>
                                        validatePassword(value ?? ''),
                                    onChanged: (_) => setState(() {}),
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                StaggeredEntrance(
                                  index: 6,
                                  child: AuthFormField(
                                    controller: _confirm,
                                    label: 'Confirm password',
                                    obscure: _obscure,
                                    textInputAction: TextInputAction.done,
                                    validator: (value) {
                                      if (value != _password.text) {
                                        return 'Passwords must match.';
                                      }
                                      return validatePassword(value ?? '');
                                    },
                                    onSubmitted: (_) => _submit(),
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                StaggeredEntrance(
                                  index: 7,
                                  child: AuthFormField(
                                    controller: _email,
                                    label: 'Recovery email',
                                    textInputAction: TextInputAction.done,
                                    autofillHints: const [AutofillHints.email],
                                    validator: (value) =>
                                        validateEmail(value ?? ''),
                                    onSubmitted: (_) => _submit(),
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xxs),
                                const Text(
                                  'Optional. Verify it later to recover a forgotten password. You can still sign in if the email is delayed.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: AppColors.muted,
                                    fontSize: 13,
                                    height: 1.4,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                Text(
                                  _password.text.length >= 8
                                      ? 'Password length looks good.'
                                      : 'Password must be 8–72 characters.',
                                  style: TextStyle(
                                    color: _password.text.length >= 8
                                        ? AppColors.success
                                        : AppColors.muted,
                                    fontSize: 13,
                                  ),
                                ),
                                AnimatedSwitcher(
                                  duration: AppMotion.of(
                                    context,
                                    AppMotion.enter,
                                  ),
                                  child: auth.error == null
                                      ? const SizedBox(height: AppSpacing.sm)
                                      : Padding(
                                          key: ValueKey(auth.error),
                                          padding: const EdgeInsets.symmetric(
                                            vertical: AppSpacing.sm,
                                          ),
                                          child: Text(
                                            auth.error!,
                                            textAlign: TextAlign.center,
                                            style: const TextStyle(
                                              color: AppColors.error,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                ),
                                StaggeredEntrance(
                                  index: 8,
                                  child: PrimaryButton(
                                    label: 'Create account',
                                    busy: auth.busy,
                                    succeeded: _succeeded,
                                    onPressed: auth.busy || _succeeded
                                        ? null
                                        : _submit,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                StaggeredEntrance(
                                  index: 9,
                                  child: SecondaryButton(
                                    label: 'Already have an account? Sign in',
                                    onPressed: auth.busy
                                        ? null
                                        : () {
                                            Navigator.pushReplacementNamed(
                                              context,
                                              AppRoutes.signIn,
                                            );
                                          },
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.sm),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
