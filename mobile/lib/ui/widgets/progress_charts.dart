import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../domain/game_mode.dart';
import '../../domain/game_result.dart';
import '../../domain/performance_summary.dart';

class ProgressCharts extends StatelessWidget {
  const ProgressCharts({
    super.key,
    required this.history,
    required this.summary,
    required this.duration,
  });

  final List<GameResult> history;
  final PerformanceSummary summary;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (history.length >= 2) ...[
          const Text(
            'Score over time',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.xs),
          const Text(
            "Tap a point to see that run's score and date.",
            style: TextStyle(color: AppColors.muted, fontSize: 13),
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            height: 200,
            child: _ScoreOverTime(history: history, duration: duration),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        const Text('By mode', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: AppSpacing.xs),
        const Text(
          'Games played in each mode',
          style: TextStyle(color: AppColors.muted, fontSize: 13),
        ),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          height: 210,
          child: BarChart(
            BarChartData(
              gridData: const FlGridData(show: false),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(),
                rightTitles: const AxisTitles(),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 28,
                    getTitlesWidget: (value, meta) {
                      return Text(
                        value.toInt().toString(),
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.muted,
                        ),
                      );
                    },
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 28,
                    getTitlesWidget: (value, meta) {
                      final index = value.toInt();
                      if (index < 0 || index >= summary.breakdowns.length) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          _shortMode(summary.breakdowns[index].mode),
                          style: const TextStyle(fontSize: 11),
                        ),
                      );
                    },
                  ),
                ),
              ),
              borderData: FlBorderData(show: false),
              barGroups: [
                for (var i = 0; i < summary.breakdowns.length; i++)
                  BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: summary.breakdowns[i].games.toDouble(),
                        color: AppColors.primary,
                        width: 18,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ],
                  ),
              ],
            ),
            duration: duration,
          ),
        ),
      ],
    );
  }

  String _shortMode(GameModeId id) {
    return switch (id) {
      GameModeId.puzzleRush => 'Rush',
      GameModeId.survival => 'Survive',
      GameModeId.practice => 'Practice',
    };
  }
}

class _ScoreOverTime extends StatefulWidget {
  const _ScoreOverTime({required this.history, required this.duration});

  final List<GameResult> history;
  final Duration duration;

  @override
  State<_ScoreOverTime> createState() => _ScoreOverTimeState();
}

class _ScoreOverTimeState extends State<_ScoreOverTime> {
  int? _selected;

  @override
  void didUpdateWidget(covariant _ScoreOverTime oldWidget) {
    super.didUpdateWidget(oldWidget);
    final history = widget.history;
    final previous = oldWidget.history;
    final replaced =
        history.length != previous.length ||
        (history.isNotEmpty &&
            previous.isNotEmpty &&
            history.first.id != previous.first.id);
    if (replaced || (_selected != null && _selected! >= history.length)) {
      _selected = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final history = widget.history;
    final spots = [
      for (var i = 0; i < history.length; i++)
        FlSpot(i.toDouble(), history[i].score.toDouble()),
    ];
    final maxScore = history
        .map((run) => run.score)
        .reduce((a, b) => a > b ? a : b)
        .toDouble();
    final scoreInterval = _scoreInterval(maxScore);
    final bar = LineChartBarData(
      spots: spots,
      color: AppColors.primary,
      isCurved: true,
      preventCurveOverShooting: true,
      dotData: FlDotData(
        show: true,
        getDotPainter: (spot, percent, barData, index) {
          return FlDotCirclePainter(
            radius: index == _selected ? 5 : 3,
            color: AppColors.primary,
            strokeWidth: 0,
          );
        },
      ),
    );
    final selected = _selected;
    return LineChart(
      LineChartData(
        minY: 0,
        maxY:
            scoreInterval * (maxScore / scoreInterval).ceil().clamp(1, 100000),
        gridData: const FlGridData(show: false),
        showingTooltipIndicators: selected == null
            ? const []
            : [
                ShowingTooltipIndicators([
                  LineBarSpot(bar, 0, spots[selected]),
                ]),
              ],
        lineTouchData: LineTouchData(
          handleBuiltInTouches: false,
          touchSpotThreshold: 160,
          touchTooltipData: LineTouchTooltipData(
            fitInsideHorizontally: true,
            fitInsideVertically: true,
            maxContentWidth: 160,
            getTooltipColor: (_) => AppColors.ink,
            getTooltipItems: (touched) {
              return [
                for (final spot in touched)
                  LineTooltipItem(
                    _tooltipText(history[spot.spotIndex]),
                    const TextStyle(
                      color: AppColors.onPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
              ];
            },
          ),
          touchCallback: (event, response) {
            if (event is! FlTapUpEvent) {
              return;
            }
            final touched = response?.lineBarSpots;
            if (touched == null || touched.isEmpty) {
              return;
            }
            final index = touched.first.spotIndex;
            setState(() {
              _selected = _selected == index ? null : index;
            });
          },
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            axisNameWidget: const Text('Score', style: TextStyle(fontSize: 11)),
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              interval: scoreInterval,
              getTitlesWidget: (value, meta) {
                return Text(
                  value.toInt().toString(),
                  style: const TextStyle(fontSize: 10, color: AppColors.muted),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            axisNameWidget: const Text(
              'Recent games',
              style: TextStyle(fontSize: 11),
            ),
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 22,
              interval: _gameLabelStep(history.length).toDouble(),
              getTitlesWidget: (value, meta) {
                if (value != value.roundToDouble()) {
                  return const SizedBox.shrink();
                }
                return Text(
                  '${value.toInt() + 1}',
                  style: const TextStyle(fontSize: 10, color: AppColors.muted),
                );
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [bar],
      ),
      duration: widget.duration,
    );
  }
}

int _gameLabelStep(int count) {
  if (count <= 6) {
    return 1;
  }
  return (count / 5).ceil();
}

double _scoreInterval(double maxScore) {
  if (maxScore <= 0) {
    return 100;
  }
  final rough = maxScore / 4;
  const steps = [50.0, 100.0, 200.0, 250.0, 500.0, 1000.0];
  for (final step in steps) {
    if (rough <= step) {
      return step;
    }
  }
  return (rough / 500).ceil() * 500;
}

String _tooltipText(GameResult run) {
  return '${run.score}\n${_formatRunDate(run.endedAt)}';
}

String _formatRunDate(DateTime endedAt) {
  final local = endedAt.toLocal();
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${local.day} ${months[local.month - 1]} ${local.year}';
}

String progressChartSignature({
  required String ownerKey,
  required List<GameResult> history,
  required PerformanceSummary summary,
}) {
  final scores = history.map((run) => '${run.id}:${run.score}').join(',');
  final modes = summary.breakdowns
      .map((item) => '${item.mode.name}:${item.games}')
      .join(',');
  return '$ownerKey|$scores|$modes';
}
