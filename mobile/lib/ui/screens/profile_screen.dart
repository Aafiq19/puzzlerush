import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/auth_validation.dart';
import '../../core/routing/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../state/auth_controller.dart';
import '../../state/hub_tab_controller.dart';
import '../../state/profile_controller.dart';
import '../widgets/app_header.dart';
import '../widgets/rush_backdrop.dart';
import '../widgets/danger_button.dart';
import '../widgets/player_avatar.dart';
import '../widgets/primary_button.dart';
import '../widgets/rush_card.dart';
import '../widgets/secondary_button.dart';
import '../widgets/stat_card.dart';
import '../widgets/wrapping_name.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final TextEditingController _name;
  late final TextEditingController _recoveryEmail;
  late final TextEditingController _recoveryCode;
  late final ProfileController _profile;
  String? _recoveryNotice;
  var _recoveryFailed = false;
  var _changingEmail = false;

  @override
  void initState() {
    super.initState();
    _profile = context.read<ProfileController>();
    _name = TextEditingController(text: _profile.stats.displayName);
    _recoveryEmail = TextEditingController();
    _recoveryCode = TextEditingController();
    _profile.addListener(_syncName);
  }

  void _syncName() {
    final next = _profile.stats.displayName;
    if (_name.text != next) {
      _name.text = next;
    }
  }

  @override
  void dispose() {
    _profile.removeListener(_syncName);
    _name.dispose();
    _recoveryEmail.dispose();
    _recoveryCode.dispose();
    super.dispose();
  }

  Future<void> _sendRecoveryCode() async {
    final emailError = validateEmail(_recoveryEmail.text, required: true);
    if (emailError != null) {
      setState(() {
        _recoveryFailed = true;
        _recoveryNotice = emailError;
      });
      return;
    }
    final result = await context.read<AuthController>().addRecoveryEmail(
      _recoveryEmail.text.trim(),
    );
    if (!mounted) {
      return;
    }
    setState(() {
      _recoveryFailed = !result.ok;
      _recoveryNotice = result.message;
    });
  }

  Future<void> _confirmRecoveryEmail() async {
    final emailError = validateEmail(_recoveryEmail.text, required: true);
    final code = _recoveryCode.text.trim();
    if (emailError != null || !RegExp(r'^\d{6}$').hasMatch(code)) {
      setState(() {
        _recoveryFailed = true;
        _recoveryNotice =
            emailError ?? 'Enter the 6-digit code from your email.';
      });
      return;
    }
    final result = await context.read<AuthController>().verifyEmail(
      email: _recoveryEmail.text.trim(),
      code: _recoveryCode.text.trim(),
    );
    if (!mounted) {
      return;
    }
    setState(() {
      _recoveryFailed = !result.ok;
      _recoveryNotice = result.message;
      if (result.ok) {
        _changingEmail = false;
      }
    });
  }

  Future<void> _signOut() async {
    await context.read<AuthController>().signOut();
    if (!mounted) {
      return;
    }
    context.read<HubTabController>().goTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final stats = context.watch<ProfileController>().stats;
    final auth = context.watch<AuthController>();
    final identity = stats.displayName;
    return RushScaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppHeader(
                title: 'You',
                onBack: widget.embedded ? null : () => Navigator.pop(context),
              ),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(child: PlayerAvatar(seed: identity, size: 108)),
                      const SizedBox(height: AppSpacing.sm),
                      WrappingName(
                        text: identity,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        auth.isSignedIn
                            ? 'Signed in as ${auth.accountLabel}'
                            : 'Playing as a guest',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.muted),
                      ),
                      if (auth.reauthRequired) ...[
                        const SizedBox(height: AppSpacing.xs),
                        const Text(
                          'Sign in again to upload results.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.error),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.md),
                      if (auth.isSignedIn)
                        DangerButton(
                          label: 'Sign out',
                          compact: true,
                          icon: Icons.logout_rounded,
                          onPressed: _signOut,
                        )
                      else
                        PrimaryButton(
                          label: 'Sign in / Register',
                          compact: true,
                          onPressed: () {
                            Navigator.pushNamed(context, AppRoutes.signIn);
                          },
                        ),
                      const SizedBox(height: AppSpacing.xs),
                      SecondaryButton(
                        label: 'Settings',
                        compact: true,
                        onPressed: () {
                          Navigator.pushNamed(context, AppRoutes.settings);
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: [
                          StatCard(
                            value: '${stats.bestScore}',
                            label: 'Best score',
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          StatCard(
                            value: '${stats.bestCombo}',
                            label: 'Best combo',
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Row(
                        children: [
                          StatCard(
                            value: '${stats.gamesPlayed}',
                            label: 'Games played',
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          StatCard(
                            value: auth.accountLabel,
                            label: 'Account',
                            wrapValue: true,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      const Text(
                        'Display name',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      TextField(
                        controller: _name,
                        maxLines: null,
                        decoration: const InputDecoration(
                          hintText: 'Enter your display name',
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      PrimaryButton(
                        label: 'Save name',
                        compact: true,
                        onPressed: () async {
                          await context
                              .read<ProfileController>()
                              .setDisplayName(_name.text);
                          if (context.mounted) {
                            _name.text = context
                                .read<ProfileController>()
                                .stats
                                .displayName;
                          }
                        },
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      if (auth.isSignedIn) _recoverySection(auth),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _recoverySection(AuthController auth) {
    final verified = auth.recoveryEmailVerified;
    final showForm = !verified || _changingEmail;
    final status = auth.recoveryEmail == null
        ? 'No verified recovery email yet.'
        : 'Recovery email pending verification.';
    return RushCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Recovery email',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: AppSpacing.xxs),
          const Text(
            'Used only for password recovery. This is not your display name.',
            style: TextStyle(color: AppColors.muted, height: 1.4),
          ),
          const SizedBox(height: AppSpacing.xs),
          if (verified)
            const Row(
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.success,
                  size: 20,
                ),
                SizedBox(width: AppSpacing.xxs),
                Text(
                  'Email verified',
                  style: TextStyle(
                    color: AppColors.success,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            )
          else
            Text(status, style: const TextStyle(fontWeight: FontWeight.w600)),
          if (auth.recoveryEmail != null) ...[
            const SizedBox(height: AppSpacing.xxs),
            Text(
              auth.recoveryEmail!,
              style: const TextStyle(color: AppColors.muted),
            ),
          ],
          if (_recoveryNotice != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              _recoveryNotice!,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _recoveryFailed ? AppColors.error : AppColors.success,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (showForm) ...[
            const SizedBox(height: AppSpacing.xs),
            TextField(
              controller: _recoveryEmail,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              decoration: const InputDecoration(hintText: 'Recovery email'),
            ),
            const SizedBox(height: AppSpacing.xs),
            PrimaryButton(
              label: 'Send code',
              compact: true,
              busy: auth.busy,
              onPressed: auth.busy ? null : _sendRecoveryCode,
            ),
            const SizedBox(height: AppSpacing.xs),
            TextField(
              controller: _recoveryCode,
              keyboardType: TextInputType.number,
              maxLength: 6,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                hintText: 'Verification code',
                counterText: '',
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            SecondaryButton(
              label: 'Confirm email',
              compact: true,
              busy: auth.busy,
              onPressed: auth.busy ? null : _confirmRecoveryEmail,
            ),
          ] else
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => setState(() => _changingEmail = true),
                child: const Text('Use a different email'),
              ),
            ),
        ],
      ),
    );
  }
}
