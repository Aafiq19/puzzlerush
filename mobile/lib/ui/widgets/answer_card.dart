import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';

enum AnswerCardState { idle, correct, incorrect }

class AnswerCard extends StatelessWidget {
  const AnswerCard({
    super.key,
    required this.label,
    this.state = AnswerCardState.idle,
    this.onPressed,
  });

  final String label;
  final AnswerCardState state;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final Color border;
    final IconData? icon;
    final String? status;
    switch (state) {
      case AnswerCardState.correct:
        border = AppColors.rush;
        icon = Icons.check_rounded;
        status = 'Correct';
      case AnswerCardState.incorrect:
        border = AppColors.lifeLost;
        icon = Icons.close_rounded;
        status = 'Incorrect';
      case AnswerCardState.idle:
        border = AppColors.border;
        icon = null;
        status = null;
    }

    return Semantics(
      button: onPressed != null,
      enabled: onPressed != null,
      label: [label, ?status].join(', '),
      child: ExcludeSemantics(
        child: Material(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            child: AnimatedContainer(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 180),
              constraints: const BoxConstraints(minHeight: 56),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                border: Border.all(color: border, width: 1.5),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 18, color: border),
                    const SizedBox(width: AppSpacing.xs),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
