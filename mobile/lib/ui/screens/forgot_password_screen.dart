import 'package:flutter/material.dart';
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

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  String? _notice;
  var _failed = false;
  var _shakeSignal = 0;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final auth = context.read<AuthController>();
    if (auth.busy || !(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final result = await auth.requestPasswordReset(_email.text.trim());
    if (!mounted) {
      return;
    }
    setState(() {
      _notice = result.message;
      _failed = !result.ok;
      if (!result.ok) {
        _shakeSignal++;
      }
    });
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
                    title: 'Forgot password',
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
                                  'Reset your password',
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
                                  'Use the verified recovery email on your account.',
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
                                  textInputAction: TextInputAction.done,
                                  autofillHints: const [AutofillHints.email],
                                  validator: (value) => validateEmail(
                                    value ?? '',
                                    required: true,
                                  ),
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
                                index: 4,
                                child: PrimaryButton(
                                  label: 'Send reset code',
                                  busy: auth.busy,
                                  onPressed: auth.busy ? null : _submit,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              StaggeredEntrance(
                                index: 5,
                                child: SecondaryButton(
                                  label: 'I have a reset code',
                                  onPressed: auth.busy
                                      ? null
                                      : () {
                                          Navigator.pushNamed(
                                            context,
                                            AppRoutes.resetPassword,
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
