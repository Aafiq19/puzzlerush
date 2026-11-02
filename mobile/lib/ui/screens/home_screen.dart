import 'package:flutter/material.dart';

import '../../core/routing/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../widgets/primary_button.dart';
import '../widgets/stat_card.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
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
              const Text(
                'Guest',
                style: TextStyle(fontSize: 32, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: AppSpacing.xxs),
              const Text(
                'Local player',
                style: TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: AppSpacing.md),
              const Row(
                children: [
                  StatCard(value: '0', label: 'Best score'),
                  SizedBox(width: AppSpacing.xs),
                  StatCard(value: '0', label: 'Games played'),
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
