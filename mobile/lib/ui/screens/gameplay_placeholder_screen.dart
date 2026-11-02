import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../domain/game_mode.dart';
import '../widgets/answer_card.dart';
import '../widgets/app_header.dart';
import '../widgets/status_chips.dart';

/// Visual shell only. Timers, answers, and rules arrive in later steps.
class GameplayPlaceholderScreen extends StatelessWidget {
  const GameplayPlaceholderScreen({super.key, required this.mode});

  final GameModeConfig mode;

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
                title: mode.name,
                onBack: () => Navigator.pop(context),
              ),
              const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: ScoreHud(score: 0)),
                  Expanded(child: TimerHud(label: '--:--')),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              const Row(
                children: [
                  LivesHud(current: 3, max: 3),
                  Spacer(),
                  ComboHud(streak: 0),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppSpacing.radius),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Center(
                    child: Text(
                      'Puzzle image\nComing in a later step',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.muted),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              const Text(
                'Choose the correct answer',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: AppSpacing.xs),
              const Row(
                children: [
                  Expanded(child: AnswerCard(label: '6')),
                  SizedBox(width: AppSpacing.xs),
                  Expanded(child: AnswerCard(label: '8')),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              const Row(
                children: [
                  Expanded(child: AnswerCard(label: '10')),
                  SizedBox(width: AppSpacing.xs),
                  Expanded(child: AnswerCard(label: '12')),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                '${mode.name}  ·  Placeholder',
                style: const TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ),
        ),
      ),
    );
  }
}
