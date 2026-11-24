import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/routing/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../domain/game_level.dart';
import '../../domain/game_mode.dart';
import '../../state/profile_controller.dart';
import '../widgets/app_header.dart';
import '../widgets/rush_backdrop.dart';
import '../widgets/mode_card.dart';
import '../widgets/primary_button.dart';

class ModeSelectScreen extends StatefulWidget {
  const ModeSelectScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<ModeSelectScreen> createState() => _ModeSelectScreenState();
}

class _ModeSelectScreenState extends State<ModeSelectScreen> {
  GameModeConfig _selected = GameModeConfig.puzzleRush;
  var _level = GameLevel.minLevel;

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileController>();
    final level = profile.isLevelUnlocked(_level) ? _level : GameLevel.minLevel;
    return RushScaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppHeader(
                title: 'Choose challenge',
                onBack: widget.embedded ? null : () => Navigator.pop(context),
              ),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'How would you like to play?',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: [
                          for (var itemLevel = 1;
                              itemLevel <= GameLevel.maxLevel;
                              itemLevel++)
                            _LevelChip(
                              level: itemLevel,
                              unlocked: profile.isLevelUnlocked(itemLevel),
                              selected: itemLevel == level,
                              onTap: () => setState(() => _level = itemLevel),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        GameLevel.summary(level),
                        style: const TextStyle(
                          color: AppColors.muted,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      for (var i = 0; i < GameModeConfig.all.length; i++) ...[
                        if (i > 0) const SizedBox(height: AppSpacing.xs),
                        ModeCard(
                          mode: GameModeConfig.all[i],
                          selected: GameModeConfig.all[i].id == _selected.id,
                          onTap: () => setState(
                            () => _selected = GameModeConfig.all[i],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Text(
                'Selected: ${GameLevel.label(level)} · ${_selected.name}',
                style: const TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: AppSpacing.xs),
              PrimaryButton(
                label: 'Continue',
                onPressed: () {
                  Navigator.pushNamed(
                    context,
                    AppRoutes.instructions,
                    arguments: PlaySelection(mode: _selected, level: level),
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

class _LevelChip extends StatelessWidget {
  const _LevelChip({
    required this.level,
    required this.unlocked,
    required this.selected,
    required this.onTap,
  });

  final int level;
  final bool unlocked;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = unlocked
        ? '${GameLevel.label(level)}. ${GameLevel.summary(level)}'
        : '${GameLevel.label(level)}. Locked. Clear ${GameLevel.label(level - 1)} first.';
    return Semantics(
      button: true,
      selected: selected,
      enabled: unlocked,
      label: label,
      child: Material(
        color: selected ? AppColors.primarySoft : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
          side: BorderSide(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: InkWell(
          onTap: unlocked ? onTap : null,
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!unlocked) ...[
                  const Icon(
                    Icons.lock_rounded,
                    size: 16,
                    color: AppColors.muted,
                  ),
                  const SizedBox(width: AppSpacing.xxs),
                ],
                Text(
                  GameLevel.label(level),
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: unlocked ? AppColors.ink : AppColors.muted,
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
