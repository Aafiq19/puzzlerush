import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/rush_tokens.dart';
import '../../domain/math_puzzle.dart';
import 'math_prompt_text.dart';

class QuestionCard extends StatelessWidget {
  const QuestionCard({super.key, required this.puzzle});

  final MathPuzzle? puzzle;

  @override
  Widget build(BuildContext context) {
    final tokens = RushTokens.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        boxShadow: tokens.cardShadow,
      ),
      child: Center(
        child: puzzle == null
            ? const SizedBox.shrink()
            : MathPromptText(puzzle: puzzle!),
      ),
    );
  }
}
