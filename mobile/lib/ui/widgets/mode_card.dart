import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../domain/game_mode.dart';
import 'rush_card.dart';

class ModeCard extends StatelessWidget {
  const ModeCard({
    super.key,
    required this.mode,
    required this.selected,
    required this.onTap,
  });

  final GameModeConfig mode;
  final bool selected;
  final VoidCallback onTap;

  IconData get _icon {
    return switch (mode.id) {
      GameModeId.puzzleRush => Icons.timer_rounded,
      GameModeId.survival => Icons.favorite_rounded,
      GameModeId.practice => Icons.school_rounded,
    };
  }

  @override
  Widget build(BuildContext context) {
    final label = selected
        ? '${mode.name}. Selected. ${mode.shortDescription}'
        : '${mode.name}. ${mode.shortDescription}';
    return RushCard(
      tone: RushCardTone.surface,
      selected: selected,
      onTap: onTap,
      semanticLabel: label,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _icon,
                size: 24,
                color: selected ? AppColors.primary : AppColors.muted,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  mode.name,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
              ),
              if (selected)
                const Text(
                  'Selected',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            mode.shortDescription,
            style: const TextStyle(color: AppColors.muted, height: 1.4),
          ),
        ],
      ),
    );
  }
}
