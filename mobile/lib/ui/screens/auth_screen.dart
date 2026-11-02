import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../state/auth_controller.dart';
import '../widgets/app_header.dart';
import '../widgets/primary_button.dart';
import '../widgets/secondary_button.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, this.register = false});

  final bool register;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  late bool _register = widget.register;
  final _username = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final auth = context.read<AuthController>();
    final ok = _register
        ? await auth.register(_username.text, _password.text)
        : await auth.signIn(_username.text, _password.text);
    if (ok && mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppHeader(
                title: _register ? 'Create account' : 'Sign in',
                onBack: () => Navigator.pop(context),
              ),
              Expanded(
                child: ListView(
                  children: [
                    Text(
                      _register
                          ? 'Register to upload Survival and Puzzle Rush scores.'
                          : 'Sign in to upload scores and appear on the leaderboard.',
                      style: const TextStyle(
                        color: AppColors.muted,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextField(
                      controller: _username,
                      autocorrect: false,
                      enableSuggestions: false,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.username],
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'[A-Za-z0-9_]'),
                        ),
                      ],
                      style: const TextStyle(color: AppColors.onCanvas),
                      decoration: _field('Username'),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    TextField(
                      controller: _password,
                      obscureText: true,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.password],
                      onSubmitted: (_) {
                        if (!auth.busy) {
                          _submit();
                        }
                      },
                      style: const TextStyle(color: AppColors.onCanvas),
                      decoration: _field('Password'),
                    ),
                    if (auth.error != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        auth.error!,
                        style: const TextStyle(color: AppColors.lifeLost),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    PrimaryButton(
                      label: _register ? 'Create account' : 'Sign in',
                      onPressed: auth.busy ? null : _submit,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    SecondaryButton(
                      label: _register
                          ? 'Already have an account? Sign in'
                          : 'Need an account? Register',
                      onPressed: () => setState(() => _register = !_register),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _field(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: AppColors.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        borderSide: BorderSide.none,
      ),
    );
  }
}
