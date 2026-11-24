import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../domain/game_level.dart';
import '../../domain/game_mode.dart';
import '../../domain/leaderboard_entry.dart';
import '../../state/auth_controller.dart';
import '../../state/leaderboard_controller.dart';
import '../widgets/app_header.dart';
import '../widgets/rush_backdrop.dart';
import '../widgets/empty_state.dart';
import '../widgets/player_avatar.dart';
import '../widgets/rush_card.dart';
import '../widgets/wrapping_name.dart';

class LeaderboardScreen extends StatelessWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final board = context.watch<LeaderboardController>();
    return RushScaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppHeader(
                title: 'Leaderboard',
                onBack: () => Navigator.pop(context),
              ),
              const Text(
                'Ranks',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: AppSpacing.xxs),
              const Text(
                'Best score per player, for the selected level. Practice is not listed.',
                style: TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: AppSpacing.sm),
              SegmentedButton<GameModeId>(
                segments: const [
                  ButtonSegment(
                    value: GameModeId.survival,
                    label: Text('Survival'),
                  ),
                  ButtonSegment(
                    value: GameModeId.puzzleRush,
                    label: Text('Puzzle Rush'),
                  ),
                ],
                selected: {board.mode},
                onSelectionChanged: (selected) {
                  context.read<LeaderboardController>().setMode(selected.first);
                },
              ),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  for (var itemLevel = 1;
                      itemLevel <= GameLevel.maxLevel;
                      itemLevel++)
                    _LevelChip(
                      level: itemLevel,
                      selected: board.level == itemLevel,
                      onTap: () => context.read<LeaderboardController>().setLevel(
                        itemLevel,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Expanded(child: _BoardBody(board: board)),
            ],
          ),
        ),
      ),
    );
  }
}

class _BoardBody extends StatelessWidget {
  const _BoardBody({required this.board});

  final LeaderboardController board;

  @override
  Widget build(BuildContext context) {
    if (board.loading && board.entries.isEmpty) {
      return Center(
        child: Semantics(
          label: 'Loading leaderboard',
          child: const Text('Loading leaderboard'),
        ),
      );
    }
    if (board.error != null && board.entries.isEmpty) {
      return EmptyState(
        title: 'Could not load ranks',
        body: board.error!,
        action: TextButton(onPressed: board.load, child: const Text('Retry')),
      );
    }
    if (board.entries.isEmpty) {
      return EmptyState(
        title: 'No scores yet',
        body:
            'Finish a signed-in Survival or Puzzle Rush run on ${GameLevel.label(board.level)} to appear here.',
      );
    }
    final me = context.watch<AuthController>().username;
    final top = board.entries.take(3).toList();
    final rest = board.entries.skip(3).toList();
    return RefreshIndicator(
      onRefresh: board.load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          _Podium(entries: top, currentUsername: me),
          const SizedBox(height: AppSpacing.md),
          for (var i = 0; i < rest.length; i++)
            _RankCard(
              entry: rest[i],
              highlighted: rest[i].username == me,
              index: i,
            ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ),
    );
  }
}

class _Podium extends StatelessWidget {
  const _Podium({required this.entries, required this.currentUsername});

  final List<LeaderboardEntry> entries;
  final String? currentUsername;

  LeaderboardEntry? _at(int rank) {
    for (final entry in entries) {
      if (entry.rank == rank) {
        return entry;
      }
    }
    return entries.length >= rank ? entries[rank - 1] : null;
  }

  @override
  Widget build(BuildContext context) {
    final first = _at(1);
    final second = _at(2);
    final third = _at(3);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: _PodiumSlot(
            entry: second,
            accent: AppColors.silver,
            height: 92,
            medal: Icons.workspace_premium_rounded,
            currentUsername: currentUsername,
            delay: 1,
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: _PodiumSlot(
            entry: first,
            accent: AppColors.gold,
            height: 128,
            medal: Icons.emoji_events_rounded,
            currentUsername: currentUsername,
            delay: 0,
            featured: true,
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: _PodiumSlot(
            entry: third,
            accent: AppColors.bronze,
            height: 76,
            medal: Icons.military_tech_rounded,
            currentUsername: currentUsername,
            delay: 2,
          ),
        ),
      ],
    );
  }
}

class _PodiumSlot extends StatelessWidget {
  const _PodiumSlot({
    required this.entry,
    required this.accent,
    required this.height,
    required this.medal,
    required this.currentUsername,
    required this.delay,
    this.featured = false,
  });

  final LeaderboardEntry? entry;
  final Color accent;
  final double height;
  final IconData medal;
  final String? currentUsername;
  final int delay;
  final bool featured;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final player = entry;
    final body = Column(
      children: [
        if (player != null) ...[
          TweenAnimationBuilder<double>(
            tween: Tween(begin: reduce ? 1 : 0.7, end: 1),
            duration: reduce
                ? Duration.zero
                : AppMotion.enter + Duration(milliseconds: 80 * delay),
            curve: AppMotion.curve,
            builder: (context, value, child) {
              return Opacity(
                opacity: value,
                child: Transform.scale(scale: value, child: child),
              );
            },
            child: Column(
              children: [
                Icon(medal, color: accent, size: featured ? 36 : 28),
                const SizedBox(height: 6),
                PlayerAvatar(
                  seed: player.username,
                  size: featured ? 72 : 56,
                  idle: featured,
                ),
                const SizedBox(height: 6),
                WrappingName(
                  text: player.username,
                  maxLines: 2,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: featured ? 14 : 12,
                    color: player.username == currentUsername
                        ? AppColors.primary
                        : AppColors.ink,
                  ),
                ),
                _ScoreText(score: player.score, featured: featured),
              ],
            ),
          ),
        ] else
          const SizedBox(height: 96),
        const SizedBox(height: AppSpacing.xs),
        AnimatedContainer(
          duration: AppMotion.of(context, AppMotion.enter),
          height: height,
          width: double.infinity,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.18),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            border: Border.all(color: accent.withValues(alpha: 0.5)),
          ),
          alignment: Alignment.center,
          child: Text(
            player == null ? '—' : '#${player.rank}',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: featured ? 22 : 18,
              color: accent,
            ),
          ),
        ),
      ],
    );
    return body;
  }
}

class _ScoreText extends StatelessWidget {
  const _ScoreText({required this.score, required this.featured});

  final int score;
  final bool featured;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    if (reduce) {
      return Text(
        '$score',
        style: TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: featured ? 18 : 14,
        ),
      );
    }
    return TweenAnimationBuilder<int>(
      tween: IntTween(begin: 0, end: score),
      duration: AppMotion.enter,
      builder: (context, value, _) {
        return Text(
          '$value',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: featured ? 18 : 14,
          ),
        );
      },
    );
  }
}

class _RankCard extends StatelessWidget {
  const _RankCard({
    required this.entry,
    required this.highlighted,
    required this.index,
  });

  final LeaderboardEntry entry;
  final bool highlighted;
  final int index;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final card = Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: RushCard(
        selected: highlighted,
        child: Row(
          children: [
            SizedBox(
              width: 48,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  '${entry.rank}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
            PlayerAvatar(seed: entry.username, size: 40, idle: false),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: WrappingName(
                text: entry.username,
                textAlign: TextAlign.start,
                maxLines: 2,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
            ),
            FittedBox(
              child: Text(
                '${entry.score}',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (reduce) {
      return card;
    }
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: AppMotion.enter + Duration(milliseconds: 40 * index),
      curve: AppMotion.curve,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 12 * (1 - value)),
            child: child,
          ),
        );
      },
      child: card,
    );
  }
}

class _LevelChip extends StatelessWidget {
  const _LevelChip({
    required this.level,
    required this.selected,
    required this.onTap,
  });

  final int level;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: GameLevel.label(level),
      child: Material(
        color: selected ? AppColors.primarySoft : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
          side: BorderSide(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            child: Text(
              GameLevel.label(level),
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: selected ? AppColors.ink : AppColors.muted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
