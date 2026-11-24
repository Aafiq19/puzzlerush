import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/routing/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../domain/game_mode.dart';
import '../../state/hub_tab_controller.dart';
import '../../state/profile_controller.dart';
import '../widgets/app_header.dart';
import '../widgets/rush_backdrop.dart';
import '../widgets/empty_state.dart';
import '../widgets/primary_button.dart';
import '../widgets/progress_charts.dart';
import '../widgets/rush_card.dart';
import '../widgets/stat_card.dart';

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  var _visibleOnce = false;
  var _chartNonce = 0;
  var _animatedSignature = '';

  @override
  Widget build(BuildContext context) {
    final visible =
        context.watch<HubTabController>().index == HubTabController.progress;
    final profile = context.watch<ProfileController>();
    final signature = progressChartSignature(
      ownerKey: profile.ownerKey,
      history: profile.scoreHistory,
      summary: profile.summary,
    );
    if (visible && (!_visibleOnce || signature != _animatedSignature)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        final stillVisible =
            context.read<HubTabController>().index == HubTabController.progress;
        if (!stillVisible) {
          return;
        }
        final latest = progressChartSignature(
          ownerKey: context.read<ProfileController>().ownerKey,
          history: context.read<ProfileController>().scoreHistory,
          summary: context.read<ProfileController>().summary,
        );
        if (_visibleOnce && latest == _animatedSignature) {
          return;
        }
        setState(() {
          _visibleOnce = true;
          _animatedSignature = latest;
          _chartNonce += 1;
        });
      });
    }

    final summary = profile.summary;
    final history = profile.scoreHistory;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final animateCharts = _chartNonce > 0 && !reduceMotion;
    return RushScaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: Column(
            children: [
              const AppHeader(title: 'My Progress'),
              Expanded(
                child: summary.gamesPlayed == 0
                    ? EmptyState(
                        title: 'No games yet',
                        body: 'Play a game to see your progress.',
                        action: PrimaryButton(
                          label: 'Play',
                          compact: true,
                          onPressed: () => context
                              .read<HubTabController>()
                              .goTo(HubTabController.play),
                        ),
                      )
                    : SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _StatRow(
                              leftValue: '${summary.gamesPlayed}',
                              leftLabel: 'Games played',
                              rightValue: '${summary.highestScore}',
                              rightLabel: 'Highest score',
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            _StatRow(
                              leftValue: '${summary.averageScore}',
                              leftLabel: 'Average score',
                              rightValue: '${summary.accuracy}%',
                              rightLabel: 'Accuracy',
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            _StatRow(
                              leftValue: '${summary.totalCorrect}',
                              leftLabel: 'Correct answers',
                              rightValue: '${summary.bestCombo}',
                              rightLabel: 'Best combo',
                            ),
                            if (summary.bestMode != null) ...[
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                'Strongest mode: ${_modeName(summary.bestMode!)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                            const SizedBox(height: AppSpacing.md),
                            RushCard(
                              tone: RushCardTone.surface,
                              child: KeyedSubtree(
                                key: ValueKey('progress-charts-$_chartNonce'),
                                child: ProgressCharts(
                                  history: history,
                                  summary: summary,
                                  duration: animateCharts
                                      ? AppMotion.enter
                                      : Duration.zero,
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            RushCard(
                              tone: RushCardTone.surface,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Recent games',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.ink,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.xs),
                                  for (
                                    var i = 0;
                                    i < profile.recentResults.length;
                                    i++
                                  ) ...[
                                    if (i > 0)
                                      const Divider(
                                        height: AppSpacing.md,
                                        thickness: 1,
                                        color: AppColors.border,
                                      ),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            _modeName(
                                              profile.recentResults[i].mode,
                                            ),
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                        Flexible(
                                          child: Text(
                                            '${profile.recentResults[i].correct}/${profile.recentResults[i].attempted} correct',
                                            textAlign: TextAlign.right,
                                            style: const TextStyle(
                                              color: AppColors.muted,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: AppSpacing.xs),
                                        FittedBox(
                                          child: Text(
                                            '${profile.recentResults[i].score}',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                Navigator.pushNamed(
                                  context,
                                  AppRoutes.leaderboard,
                                );
                              },
                              child: const Text('See global ranks'),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                          ],
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _modeName(GameModeId id) {
    return switch (id) {
      GameModeId.puzzleRush => 'Puzzle Rush',
      GameModeId.survival => 'Survival',
      GameModeId.practice => 'Practice',
    };
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({
    required this.leftValue,
    required this.leftLabel,
    required this.rightValue,
    required this.rightLabel,
  });

  final String leftValue;
  final String leftLabel;
  final String rightValue;
  final String rightLabel;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StatCard(value: leftValue, label: leftLabel),
        const SizedBox(width: AppSpacing.xs),
        StatCard(value: rightValue, label: rightLabel),
      ],
    );
  }
}
