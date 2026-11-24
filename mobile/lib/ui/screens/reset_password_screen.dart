import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/auth_validation.dart';
import '../../core/routing/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../state/auth_controller.dart';
import '../widgets/app_header.dart';
import '../widgets/rush_backdrop.dart';
import '../widgets/auth_form_field.dart';
import '../widgets/auth_form_shake.dart';
import '../widgets/primary_button.dart';
import '../widgets/rush_mascot.dart';
import '../widgets/secondary_button.dart';
import '../widgets/staggered_entrance.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  String? _notice;
  var _failed = false;
  var _obscure = true;
  var _succeeded = false;
  var _shakeSignal = 0;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final auth = context.read<AuthController>();
    if (_succeeded ||
        auth.busy ||
        !(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    if (_password.text != _confirm.text) {
      setState(() {
        _failed = true;
        _notice = 'Passwords must match.';
        _shakeSignal++;
      });
      return;
    }
    final result = await auth.confirmPasswordReset(
      email: _email.text.trim(),
      code: _code.text.trim(),
      password: _password.text,
    );
    if (!mounted) {
      return;
    }
    if (!result.ok) {
      setState(() {
        _failed = true;
        _notice = result.message;
        _shakeSignal++;
      });
      return;
    }
    setState(() {
      _succeeded = true;
      _failed = false;
      _notice = result.message;
    });
    final reduce = MediaQuery.disableAnimationsOf(context);
    if (!reduce) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
    if (!mounted) {
      return;
    }
    var foundSignIn = false;
    Navigator.popUntil(context, (route) {
      if (route.settings.name == AppRoutes.signIn) {
        foundSignIn = true;
        return true;
      }
      return route.isFirst;
    });
    if (!foundSignIn && mounted) {
      await Navigator.pushNamed(context, AppRoutes.signIn);
    }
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
                    title: 'New password',
                    onBack: () => Navigator.pop(context),
                  ),
                  Expanded(
                    child: Form(
                      key: _formKey,
                      child: AuthFormShake(
                        error: _failed ? _notice : null,
                        signal: _shakeSignal,
                        child: SingleChildScrollView(
                          child: Column(
                            children: [
                              const RushMascotHero(),
                              const SizedBox(height: AppSpacing.sm),
                              const StaggeredEntrance(
                                index: 1,
                                child: Text(
                                  'Choose a new password',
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
                                  'Sign in again after the password changes.',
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
                                  controller: _email,
                                  label: 'Email',
                                  textInputAction: TextInputAction.next,
                                  autofillHints: const [AutofillHints.email],
                                  validator: (value) => validateEmail(
                                    value ?? '',
                                    required: true,
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              StaggeredEntrance(
                                index: 4,
                                child: AuthFormField(
                                  controller: _code,
                                  label: 'Reset code',
                                  keyboardType: TextInputType.number,
                                  maxLength: 6,
                                  formatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                  textInputAction: TextInputAction.next,
                                  validator: (value) {
                                    if (!RegExp(
                                      r'^\d{6}$',
                                    ).hasMatch((value ?? '').trim())) {
                                      return 'Enter the 6-digit code from your email.';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              StaggeredEntrance(
                                index: 5,
                                child: AuthFormField(
                                  controller: _password,
                                  label: 'New password',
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
                              AnimatedSwitcher(
                                duration: AppMotion.of(
                                  context,
                                  AppMotion.enter,
                                ),
                                child: _notice == null
                                    ? const SizedBox(height: AppSpacing.sm)
                                    : Padding(
                                        key: ValueKey(_notice),
                                        padding: const EdgeInsets.symmetric(
                                          vertical: AppSpacing.sm,
                                        ),
                                        child: Text(
                                          _notice!,
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: _failed
                                                ? AppColors.error
                                                : AppColors.success,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                              ),
                              StaggeredEntrance(
                                index: 7,
                                child: PrimaryButton(
                                  label: 'Update password',
                                  busy: auth.busy,
                                  succeeded: _succeeded,
                                  onPressed: auth.busy || _succeeded
                                      ? null
                                      : _submit,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              StaggeredEntrance(
                                index: 8,
                                child: SecondaryButton(
                                  label: 'Back to sign in',
                                  onPressed: auth.busy
                                      ? null
                                      : () {
                                          Navigator.popUntil(
                                            context,
                                            (route) =>
                                                route.settings.name ==
                                                    AppRoutes.signIn ||
                                                route.isFirst,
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
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
