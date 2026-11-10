import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/routing/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../state/auth_controller.dart';
import '../../state/hub_tab_controller.dart';
import '../../state/profile_controller.dart';
import '../widgets/app_header.dart';
import '../widgets/danger_button.dart';
import '../widgets/player_avatar.dart';
import '../widgets/primary_button.dart';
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
  late final ProfileController _profile;

  @override
  void initState() {
    super.initState();
    _profile = context.read<ProfileController>();
    _name = TextEditingController(text: _profile.stats.displayName);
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
    super.dispose();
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
    return Scaffold(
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
}
