import 'package:flutter/material.dart';

import '../../core/routing/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../domain/game_level.dart';
import '../../domain/game_mode.dart';
import '../widgets/app_header.dart';
import '../widgets/rush_backdrop.dart';
import '../widgets/primary_button.dart';
import '../widgets/rush_card.dart';
import '../widgets/stat_card.dart';

class InstructionsScreen extends StatelessWidget {
  const InstructionsScreen({
    super.key,
    required this.mode,
    this.level = GameLevel.minLevel,
  });

  final GameModeConfig mode;
  final int level;

  @override
  Widget build(BuildContext context) {
    return RushScaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: Column(
            children: [
              AppHeader(
                title: 'Get ready',
                onBack: () => Navigator.pop(context),
              ),
              Expanded(
                child: ListView(
                  children: [
                    const Text(
                      'SELECTED MODE',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 11,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      mode.name,
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      GameLevel.label(level),
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      GameLevel.summary(level),
                      style: const TextStyle(color: AppColors.muted, height: 1.4),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        StatCard(
                          value: mode.livesDisplay,
                          label: 'Starting lives',
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        StatCard(value: mode.timeDisplay, label: 'Time limit'),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _RuleCard(
                      title: 'Read the question',
                      body: mode.inspectHint,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    _RuleCard(title: 'Keep your lives', body: mode.livesHint),
                    const SizedBox(height: AppSpacing.xs),
                    _RuleCard(title: 'Beat the clock', body: mode.clockHint),
                    const SizedBox(height: AppSpacing.xs),
                    if (mode.startingLives != null) ...[
                      const _RuleCard(
                        title: 'Last-life rescue',
                        body:
                            'If you lose your last life, you can attempt one Fish API rescue. A correct answer restores 1 life. Decline, fail, or an unavailable puzzle ends the run. Rescue is never offered when the total clock expires.',
                      ),
                      const SizedBox(height: AppSpacing.xs),
                    ],
                    const SizedBox(height: AppSpacing.sm),
                    const _RuleCard(
                      title: 'How scoring works',
                      body:
                          '100 points per correct answer. Combo bonus: +25 on the second in a row, +50 on the third or later.',
                    ),
                  ],
                ),
              ),
              PrimaryButton(
                label: 'Start Game',
                onPressed: () {
                  Navigator.pushNamed(
                    context,
                    AppRoutes.gameplay,
                    arguments: PlaySelection(mode: mode, level: level),
                  );
                },
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ),
        ),
      ),
    );
  }
}

class _RuleCard extends StatelessWidget {
  const _RuleCard({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return RushCard(
      tone: RushCardTone.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            body,
            style: const TextStyle(color: AppColors.muted, height: 1.4),
          ),
        ],
      ),
    );
  }
}
