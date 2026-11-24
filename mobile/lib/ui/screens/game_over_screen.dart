import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/routing/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../domain/game_level.dart';
import '../../domain/game_mode.dart';
import '../../domain/game_state.dart';
import '../../state/profile_controller.dart';
import '../widgets/app_header.dart';
import '../widgets/rush_backdrop.dart';
import '../widgets/primary_button.dart';
import '../widgets/rush_card.dart';
import '../widgets/secondary_button.dart';
import '../widgets/stat_card.dart';

class GameOverScreen extends StatelessWidget {
  const GameOverScreen({super.key, this.run});

  final GameState? run;

  @override
  Widget build(BuildContext context) {
    final state = run;
    final attempted = state?.attemptedCount ?? 0;
    final correct = state?.correctCount ?? 0;
    final accuracy = attempted == 0 ? 0 : ((correct / attempted) * 100).round();
    final mode = state?.mode ?? GameModeConfig.puzzleRush;
    final heading = _heading(state?.gameOverReason);
    final highest = context.watch<ProfileController>().stats.bestScore;
    final isPersonalBest =
        state != null && state.score > 0 && state.score >= highest;

    return RushScaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppHeader(
                title: 'Game over',
                onBack: () => Navigator.popUntil(
                  context,
                  (route) =>
                      route.settings.name == AppRoutes.home || route.isFirst,
                ),
              ),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.96, end: 1),
                duration: AppMotion.of(context, AppMotion.enter),
                curve: AppMotion.curve,
                builder: (context, value, child) {
                  return Transform.scale(scale: value, child: child);
                },
                child: Text(
                  heading,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                '${state?.mode.name ?? 'PuzzleRush'} · ${GameLevel.label(state?.level ?? 1)}',
                style: const TextStyle(color: AppColors.muted),
              ),
              if (isPersonalBest) ...[
                const SizedBox(height: AppSpacing.xs),
                const RushCard(
                  tone: RushCardTone.reward,
                  padding: EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  child: Text(
                    'Personal best!',
                    style: TextStyle(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              Expanded(
                child: ListView(
                  children: [
                    Row(
                      children: [
                        StatCard(
                          value: '${state?.score ?? 0}',
                          label: 'Final score',
                          tone: isPersonalBest
                              ? RushCardTone.reward
                              : RushCardTone.surface,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        StatCard(
                          value: '${state?.bestCombo ?? 0}',
                          label: 'Best combo',
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      children: [
                        StatCard(value: '$correct', label: 'Correct'),
                        const SizedBox(width: AppSpacing.xs),
                        StatCard(value: '$attempted', label: 'Attempted'),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      children: [
                        StatCard(value: '$accuracy%', label: 'Accuracy'),
                        const SizedBox(width: AppSpacing.xs),
                        StatCard(value: '$highest', label: 'Highest score'),
                      ],
                    ),
                  ],
                ),
              ),
              PrimaryButton(
                label: 'Play Again',
                onPressed: () {
                  Navigator.pushNamedAndRemoveUntil(
                    context,
                    AppRoutes.gameplay,
                    (route) =>
                        route.settings.name == AppRoutes.home || route.isFirst,
                    arguments: PlaySelection(
                      mode: mode,
                      level: state?.level ?? GameLevel.minLevel,
                    ),
                  );
                },
              ),
              const SizedBox(height: AppSpacing.xs),
              SecondaryButton(
                label: 'Return Home',
                onPressed: () {
                  Navigator.popUntil(
                    context,
                    (route) =>
                        route.settings.name == AppRoutes.home || route.isFirst,
                  );
                },
              ),
              const SizedBox(height: AppSpacing.xs),
              SecondaryButton(
                label: 'View Leaderboard',
                onPressed: () {
                  Navigator.pushNamed(context, AppRoutes.leaderboard);
                },
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ),
        ),
      ),
    );
  }

  String _heading(GameOverReason? reason) {
    return switch (reason) {
      GameOverReason.roundsCompleted => 'Puzzle Rush complete',
      GameOverReason.livesDepleted => 'Out of lives',
      GameOverReason.timeExpired => 'Time is up',
      null => 'Run complete',
    };
  }
}
