import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../domain/game_mode.dart';
import '../../state/leaderboard_controller.dart';
import '../widgets/app_header.dart';

class LeaderboardScreen extends StatelessWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final board = context.watch<LeaderboardController>();
    return Scaffold(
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
                'Best score per player. Practice is not listed.',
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
    if (board.loading) {
      return Center(
        child: Semantics(
          label: 'Loading leaderboard',
          child: const CircularProgressIndicator(color: AppColors.rush),
        ),
      );
    }
    if (board.error != null) {
      return Center(
        child: Text(
          board.error!,
          style: const TextStyle(color: AppColors.muted),
          textAlign: TextAlign.center,
        ),
      );
    }
    if (board.entries.isEmpty) {
      return const Center(
        child: Text('No scores yet.', style: TextStyle(color: AppColors.muted)),
      );
    }
    return ListView.separated(
      itemCount: board.entries.length,
      separatorBuilder: (context, index) =>
          const SizedBox(height: AppSpacing.xs),
      itemBuilder: (context, index) {
        final row = board.entries[index];
        return Container(
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 36,
                child: Text(
                  '${row.rank}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                    color: AppColors.rush,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  row.username,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              Text('${row.score}'),
            ],
          ),
        );
      },
    );
  }
}
