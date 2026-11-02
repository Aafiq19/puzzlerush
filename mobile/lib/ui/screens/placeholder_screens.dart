import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../widgets/app_header.dart';
import '../widgets/stat_card.dart';

class GameOverPlaceholderScreen extends StatelessWidget {
  const GameOverPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const _PlaceholderScaffold(
      title: 'Game over',
      heading: 'Run complete',
      body: 'A full summary will appear once gameplay is implemented.',
    );
  }
}

class LeaderboardPlaceholderScreen extends StatelessWidget {
  const LeaderboardPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const _PlaceholderScaffold(
      title: 'Leaderboard',
      heading: 'Ranks',
      body: 'Online rankings connect in a later step.',
    );
  }
}

class ProfilePlaceholderScreen extends StatelessWidget {
  const ProfilePlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppHeader(
                title: 'You',
                onBack: () => Navigator.pop(context),
              ),
              const Text(
                'Guest',
                style: TextStyle(fontSize: 32, fontWeight: FontWeight.w700),
              ),
              const Text(
                'Local player',
                style: TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: AppSpacing.md),
              const Row(
                children: [
                  StatCard(value: '0', label: 'Best score'),
                  SizedBox(width: AppSpacing.xs),
                  StatCard(value: '0', label: 'Best combo'),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              const Text(
                'Saved statistics and account status arrive in later steps.',
                style: TextStyle(color: AppColors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlaceholderScaffold extends StatelessWidget {
  const _PlaceholderScaffold({
    required this.title,
    required this.heading,
    required this.body,
  });

  final String title;
  final String heading;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppHeader(
                title: title,
                onBack: () => Navigator.pop(context),
              ),
              Text(
                heading,
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(body, style: const TextStyle(color: AppColors.muted)),
            ],
          ),
        ),
      ),
    );
  }
}
