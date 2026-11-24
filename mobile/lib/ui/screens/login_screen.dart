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
import '../widgets/app_header.dart';
import '../widgets/rush_backdrop.dart';
import '../widgets/auth_form_field.dart';
import '../widgets/auth_form_shake.dart';
import '../widgets/primary_button.dart';
import '../widgets/rush_mascot.dart';
import '../widgets/secondary_button.dart';
import '../widgets/staggered_entrance.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password = TextEditingController();
  var _obscure = true;
  var _succeeded = false;
  var _shakeSignal = 0;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final auth = context.read<AuthController>();
    if (_succeeded ||
        auth.busy ||
        !(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final ok = await auth.signIn(_username.text.trim(), _password.text);
    if (!mounted) {
      return;
    }
    if (!ok) {
      setState(() => _shakeSignal++);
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
                    title: 'Sign in',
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
                                const RushMascotHero(),
                                const SizedBox(height: AppSpacing.sm),
                                const StaggeredEntrance(
                                  index: 1,
                                  child: Text(
                                    'Welcome back',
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
                                    'Sign in to upload Survival and Puzzle Rush scores.',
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
                                  index: 4,
                                  child: AuthFormField(
                                    controller: _password,
                                    label: 'Password',
                                    obscure: _obscure,
                                    onToggleObscure: () =>
                                        setState(() => _obscure = !_obscure),
                                    textInputAction: TextInputAction.done,
                                    autofillHints: const [
                                      AutofillHints.password,
                                    ],
                                    validator: (value) =>
                                        validatePassword(value ?? ''),
                                    onSubmitted: (_) => _submit(),
                                  ),
                                ),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                    onPressed: auth.busy
                                        ? null
                                        : () {
                                            Navigator.pushNamed(
                                              context,
                                              AppRoutes.forgotPassword,
                                            );
                                          },
                                    child: const Text('Forgot password?'),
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
                                  index: 5,
                                  child: PrimaryButton(
                                    label: 'Sign in',
                                    busy: auth.busy,
                                    succeeded: _succeeded,
                                    onPressed: auth.busy || _succeeded
                                        ? null
                                        : _submit,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                StaggeredEntrance(
                                  index: 6,
                                  child: SecondaryButton(
                                    label: 'Need an account? Register',
                                    onPressed: auth.busy
                                        ? null
                                        : () {
                                            Navigator.pushReplacementNamed(
                                              context,
                                              AppRoutes.register,
                                            );
                                          },
                                  ),
                                ),
                                TextButton(
                                  onPressed: auth.busy
                                      ? null
                                      : () => Navigator.pop(context),
                                  child: const Text('Continue as guest'),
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
