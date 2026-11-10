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
            'Each point is a finished run on this device.',
            style: TextStyle(color: AppColors.muted, fontSize: 13),
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            height: 200,
            child: LineChart(
              LineChartData(
                minY: 0,
                gridData: const FlGridData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(),
                  rightTitles: const AxisTitles(),
                  leftTitles: AxisTitles(
                    axisNameWidget: const Text(
                      'Score',
                      style: TextStyle(fontSize: 11),
                    ),
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 40,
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
                    axisNameWidget: const Text(
                      'Recent games',
                      style: TextStyle(fontSize: 11),
                    ),
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 22,
                      interval: 1,
                      getTitlesWidget: (value, meta) {
                        return Text(
                          '${value.toInt() + 1}',
                          style: const TextStyle(
                            fontSize: 10,
                            color: AppColors.muted,
                          ),
                        );
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: [
                      for (var i = 0; i < history.length; i++)
                        FlSpot(i.toDouble(), history[i].score.toDouble()),
                    ],
                    color: AppColors.primary,
                    isCurved: true,
                    preventCurveOverShooting: true,
                    dotData: const FlDotData(show: false),
                  ),
                ],
              ),
              duration: duration,
            ),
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
