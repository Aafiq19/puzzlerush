import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/routing/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../state/auth_controller.dart';
import '../../state/profile_controller.dart';
import '../widgets/app_header.dart';
import '../widgets/primary_button.dart';
import '../widgets/secondary_button.dart';
import '../widgets/stat_card.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final TextEditingController _name;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(
      text: context.read<ProfileController>().stats.displayName,
    );
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stats = context.watch<ProfileController>().stats;
    final auth = context.watch<AuthController>();
    final accountLabel = auth.isSignedIn ? auth.session!.username : 'Guest';
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppHeader(title: 'You', onBack: () => Navigator.pop(context)),
              Expanded(
                child: ListView(
                  children: [
                    Text(
                      stats.displayName,
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      auth.isSignedIn
                          ? 'Signed in as ${auth.session!.username}'
                          : 'Local player',
                      style: const TextStyle(color: AppColors.muted),
                    ),
                    if (auth.reauthRequired) ...[
                      const SizedBox(height: AppSpacing.xs),
                      const Text(
                        'Sign in again to upload results.',
                        style: TextStyle(color: AppColors.lifeLost),
                      ),
                    ],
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
                        StatCard(value: accountLabel, label: 'Account'),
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
                      style: const TextStyle(color: AppColors.onCanvas),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: AppColors.surface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusSm,
                          ),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    PrimaryButton(
                      label: 'Save name',
                      compact: true,
                      onPressed: () async {
                        await context.read<ProfileController>().setDisplayName(
                          _name.text,
                        );
                        if (context.mounted) {
                          _name.text = context
                              .read<ProfileController>()
                              .stats
                              .displayName;
                        }
                      },
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    if (auth.isSignedIn)
                      SecondaryButton(
                        label: 'Sign out',
                        compact: true,
                        onPressed: auth.signOut,
                      )
                    else
                      PrimaryButton(
                        label: 'Sign in / Register',
                        compact: true,
                        onPressed: () {
                          Navigator.pushNamed(context, AppRoutes.signIn);
                        },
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
}
