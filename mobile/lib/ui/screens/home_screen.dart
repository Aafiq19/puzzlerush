import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/routing/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../state/auth_controller.dart';
import '../../state/profile_controller.dart';
import '../widgets/primary_button.dart';
import '../widgets/stat_card.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final stats = context.watch<ProfileController>().stats;
    final auth = context.watch<AuthController>();
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Welcome back,',
                style: TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                stats.displayName,
                style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                auth.isSignedIn
                    ? 'Signed in as ${auth.session!.username}'
                    : 'Local player',
                style: const TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  StatCard(value: '${stats.bestScore}', label: 'Best score'),
                  const SizedBox(width: AppSpacing.xs),
                  StatCard(
                    value: '${stats.gamesPlayed}',
                    label: 'Games played',
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              PrimaryButton(
                label: 'Play',
                onPressed: () =>
                    Navigator.pushNamed(context, AppRoutes.modes),
              ),
              const SizedBox(height: AppSpacing.xs),
              const Text(
                'Choose a mode and start a new game.',
                style: TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: AppSpacing.lg),
              const Text(
                'Explore',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: AppSpacing.xs),
              ExploreTile(
                label: 'Leaderboard',
                onTap: () =>
                    Navigator.pushNamed(context, AppRoutes.leaderboard),
              ),
              const SizedBox(height: AppSpacing.xs),
              ExploreTile(
                label: 'Profile',
                onTap: () => Navigator.pushNamed(context, AppRoutes.profile),
              ),
              const Spacer(),
              const Center(
                child: Text(
                  'Progress is saved on this device.',
                  style: TextStyle(color: AppColors.muted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
