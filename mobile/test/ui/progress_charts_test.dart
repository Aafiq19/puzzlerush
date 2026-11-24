import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:puzzlerush/app.dart';
import 'package:puzzlerush/core/theme/app_motion.dart';
import 'package:puzzlerush/domain/game_mode.dart';
import 'package:puzzlerush/domain/game_result.dart';
import 'package:puzzlerush/domain/owner_keys.dart';
import 'package:puzzlerush/domain/performance_summary.dart';
import 'package:puzzlerush/state/profile_controller.dart';
import 'package:puzzlerush/ui/widgets/primary_button.dart';
import 'package:puzzlerush/ui/widgets/progress_charts.dart';

GameResult _run({
  required String id,
  required int score,
  String ownerKey = OwnerKeys.guest,
  GameModeId mode = GameModeId.survival,
}) {
  return GameResult(
    id: id,
    mode: mode,
    score: score,
    correct: 1,
    attempted: 1,
    bestCombo: 1,
    endedAt: DateTime.utc(2026, 1, 1),
    ownerKey: ownerKey,
  );
}

void main() {
  testWidgets('opening Progress remounts charts so they can animate', (
    tester,
  ) async {
    final profile = ProfileController.memory(
      results: [
        _run(id: '1', score: 100),
        _run(id: '2', score: 200, mode: GameModeId.practice),
      ],
    );
    await profile.load();
    addTearDown(profile.dispose);

    await tester.pumpWidget(PuzzleRushApp(profileController: profile));
    await tester.tap(find.text('Progress'));
    await tester.pump();
    expect(find.byKey(const ValueKey('progress-charts-0')), findsOneWidget);
    await tester.pump();
    expect(find.byKey(const ValueKey('progress-charts-1')), findsOneWidget);
    final line = tester.widget<LineChart>(find.byType(LineChart));
    expect(line.duration, AppMotion.enter);
    expect(find.byType(BarChart), findsOneWidget);
  });

  testWidgets('haptics changes do not restart chart animation keys', (
    tester,
  ) async {
    final profile = ProfileController.memory(
      results: [
        _run(id: '1', score: 100),
        _run(id: '2', score: 250),
      ],
    );
    await profile.load();
    addTearDown(profile.dispose);

    await tester.pumpWidget(PuzzleRushApp(profileController: profile));
    await tester.tap(find.text('Progress'));
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const ValueKey('progress-charts-1')), findsOneWidget);

    await profile.setHapticsEnabled(false);
    await tester.pump();
    expect(find.byKey(const ValueKey('progress-charts-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('progress-charts-2')), findsNothing);
  });

  testWidgets('owner changes refresh chart data and remount charts', (
    tester,
  ) async {
    final profile = ProfileController.memory(
      results: [
        _run(id: 'g1', score: 50),
        _run(id: 'g2', score: 75),
        _run(id: 'a1', score: 400, ownerKey: OwnerKeys.account('alice')),
        _run(
          id: 'a2',
          score: 500,
          ownerKey: OwnerKeys.account('alice'),
          mode: GameModeId.practice,
        ),
      ],
    );
    await profile.load();
    addTearDown(profile.dispose);

    await tester.pumpWidget(PuzzleRushApp(profileController: profile));
    await tester.tap(find.text('Progress'));
    await tester.pump();
    await tester.pump();
    expect(find.text('50'), findsWidgets);
    expect(find.text('400'), findsNothing);

    await profile.setActiveOwner(OwnerKeys.account('alice'));
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const ValueKey('progress-charts-2')), findsOneWidget);
    expect(find.text('400'), findsWidgets);
    expect(find.text('50'), findsNothing);
  });

  testWidgets('reduced motion draws charts immediately', (tester) async {
    final profile = ProfileController.memory(
      results: [
        _run(id: '1', score: 100),
        _run(id: '2', score: 200),
      ],
    );
    await profile.setReduceMotion(true);
    addTearDown(profile.dispose);

    await tester.pumpWidget(PuzzleRushApp(profileController: profile));
    await tester.tap(find.text('Progress'));
    await tester.pump();
    await tester.pump();
    final line = tester.widget<LineChart>(find.byType(LineChart));
    expect(line.duration, Duration.zero);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a single game skips the line chart and still shows bars', (
    tester,
  ) async {
    final profile = ProfileController.memory(
      results: [_run(id: '1', score: 80)],
    );
    await profile.load();
    addTearDown(profile.dispose);

    await tester.pumpWidget(PuzzleRushApp(profileController: profile));
    await tester.tap(find.text('Progress'));
    await tester.pumpAndSettle();
    expect(find.text('Score over time'), findsNothing);
    expect(find.byType(LineChart), findsNothing);
    expect(find.byType(BarChart), findsOneWidget);
    expect(find.text('80'), findsWidgets);
  });

  testWidgets('empty progress has no charts', (tester) async {
    await tester.pumpWidget(const PuzzleRushApp());
    await tester.tap(find.text('Progress'));
    await tester.pumpAndSettle();
    expect(find.byType(LineChart), findsNothing);
    expect(find.byType(BarChart), findsNothing);
    expect(find.widgetWithText(PrimaryButton, 'Play'), findsWidgets);
  });

  testWidgets('run scores stay hidden until a chart point is tapped', (
    tester,
  ) async {
    final history = [
      for (var i = 0; i < 12; i++)
        GameResult(
          id: 'run-$i',
          mode: GameModeId.survival,
          score: 137 + i,
          correct: 1,
          attempted: 1,
          bestCombo: 1,
          endedAt: DateTime.utc(2026, 3, i + 1),
        ),
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProgressCharts(
            history: history,
            summary: PerformanceSummary.fromResults(history),
            duration: Duration.zero,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('137'), findsNothing);
    expect(find.textContaining('148'), findsNothing);
    expect(
      tester
          .widget<LineChart>(find.byType(LineChart))
          .data
          .showingTooltipIndicators,
      isEmpty,
    );

    final chart = tester.getRect(find.byType(LineChart));
    await tester.tapAt(chart.center);
    await tester.pump();

    final line = tester.widget<LineChart>(find.byType(LineChart));
    final indicators = line.data.showingTooltipIndicators;
    expect(indicators, hasLength(1));
    expect(indicators.single.showingSpots, hasLength(1));
    final index = indicators.single.showingSpots.single.spotIndex;
    final tooltip = line.data.lineTouchData.touchTooltipData.getTooltipItems(
      indicators.single.showingSpots,
    );
    expect(tooltip, hasLength(1));
    expect(tooltip.single!.text, contains('${history[index].score}'));
    expect(tooltip.single!.text, contains('Mar 2026'));
    for (var i = 0; i < history.length; i++) {
      if (i == index) {
        continue;
      }
      expect(tooltip.single!.text, isNot(contains('${history[i].score}')));
    }
  });
}
