import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/routing/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/rush_tokens.dart';
import '../../state/auth_controller.dart';
import '../../state/hub_tab_controller.dart';
import '../../state/profile_controller.dart';
import '../widgets/player_avatar.dart';
import '../widgets/rush_backdrop.dart';
import '../widgets/primary_button.dart';
import '../widgets/rush_card.dart';
import '../widgets/rush_nav_card.dart';
import '../widgets/stat_card.dart';
import '../widgets/wrapping_name.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final stats = context.watch<ProfileController>().stats;
    final auth = context.watch<AuthController>();
    final tokens = RushTokens.of(context);
    final heading = stats.displayName;
    return RushScaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  auth.isSignedIn ? 'Welcome back,' : 'Welcome,',
                  style: const TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: AppSpacing.xxs),
                WrappingName(
                  text: heading,
                  textAlign: TextAlign.start,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  auth.isSignedIn
                      ? 'Signed in as ${auth.accountLabel}'
                      : 'Playing as a guest',
                  style: const TextStyle(color: AppColors.muted),
                ),
                if (auth.reauthRequired) ...[
                  const SizedBox(height: AppSpacing.xxs),
                  const Text(
                    'Session expired. Sign in again to upload results.',
                    style: TextStyle(color: AppColors.error),
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
                if (auth.isSignedIn) ...[
                  Row(
                    children: [
                      PlayerAvatar(seed: auth.accountLabel, size: 64),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(AppSpacing.sm),
                          decoration: BoxDecoration(
                            color: AppColors.primarySoft,
                            borderRadius: BorderRadius.circular(
                              AppSpacing.radius,
                            ),
                          ),
                          child: Text(
                            stats.gamesPlayed == 0
                                ? 'Play your first run on this device.'
                                : 'Best ${stats.bestScore} · ${stats.gamesPlayed} games on this device',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                    ],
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
                        value: '${stats.gamesPlayed}',
                        label: 'Games played',
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  const Text(
                    'Personal stats from games on this device.',
                    style: TextStyle(color: AppColors.muted, fontSize: 13),
                  ),
                ] else ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(AppSpacing.radius),
                    ),
                    child: const Text(
                      'Sign in to save Survival and Puzzle Rush scores to your account. Guest play stays on this device.',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                PrimaryButton(
                  label: 'Play',
                  onPressed: () => context.read<HubTabController>().goTo(1),
                ),
                const SizedBox(height: AppSpacing.xs),
                const Text(
                  'Choose a mode and start a new game.',
                  style: TextStyle(color: AppColors.muted),
                ),
                if (!auth.isSignedIn) ...[
                  const SizedBox(height: AppSpacing.xs),
                  TextButton(
                    onPressed: () =>
                        Navigator.pushNamed(context, AppRoutes.signIn),
                    child: const Text('Sign in / Register'),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Quick look',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: tokens.info,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                RushNavCard(
                  title: 'Leaderboard',
                  subtitle: 'See global ranks',
                  icon: Icons.emoji_events_rounded,
                  tone: RushCardTone.reward,
                  onTap: () =>
                      Navigator.pushNamed(context, AppRoutes.leaderboard),
                ),
                const SizedBox(height: AppSpacing.xs),
                RushNavCard(
                  title: 'My Progress',
                  subtitle: 'Your scores on this device',
                  icon: Icons.insights_rounded,
                  tone: RushCardTone.info,
                  onTap: () => context.read<HubTabController>().goTo(
                    HubTabController.progress,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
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
      ),
    );
  }
}
