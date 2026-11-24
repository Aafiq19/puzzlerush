import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:puzzlerush/app.dart';
import 'package:puzzlerush/core/config.dart';
import 'package:puzzlerush/core/routing/app_routes.dart';
import 'package:puzzlerush/core/theme/app_colors.dart';
import 'package:puzzlerush/data/api/auth_repository.dart';
import 'package:puzzlerush/data/api/backend_api_client.dart';
import 'package:puzzlerush/data/api/token_store.dart';
import 'package:puzzlerush/domain/game_mode.dart';
import 'package:puzzlerush/domain/game_result.dart';
import 'package:puzzlerush/domain/game_state.dart';
import 'package:puzzlerush/state/auth_controller.dart';
import 'package:puzzlerush/state/profile_controller.dart';
import 'package:puzzlerush/ui/screens/game_over_screen.dart';
import 'package:puzzlerush/ui/screens/leaderboard_screen.dart';
import 'package:puzzlerush/ui/screens/mode_select_screen.dart';
import 'package:puzzlerush/ui/widgets/mode_card.dart';
import 'package:puzzlerush/ui/widgets/primary_button.dart';
import 'package:puzzlerush/ui/widgets/rush_card.dart';
import 'package:puzzlerush/ui/widgets/stat_card.dart';

void _phone(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

GameState _run(int score) {
  return GameState(
    mode: GameModeConfig.survival,
    phase: GamePhase.gameOver,
    round: 3,
    score: score,
    comboStreak: 0,
    bestCombo: 4,
    correctCount: 3,
    attemptedCount: 5,
    gameOverReason: GameOverReason.livesDepleted,
  );
}

StatCard _stat(WidgetTester tester, String label) {
  return tester.widget<StatCard>(
    find.descendant(
      of: find.byType(GameOverScreen),
      matching: find.byWidgetPredicate(
        (widget) => widget is StatCard && widget.label == label,
      ),
    ),
  );
}

Finder get _modeCards {
  return find.descendant(
    of: find.byType(ModeSelectScreen),
    matching: find.byType(RushCard),
  );
}

Future<void> _openGameOver(WidgetTester tester, GameState run) async {
  final context = tester.element(find.widgetWithText(PrimaryButton, 'Play'));
  Navigator.pushNamed(context, AppRoutes.gameOver, arguments: run);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('settings groups preferences, account, and about', (
    tester,
  ) async {
    final profile = ProfileController.memory();
    await profile.load();
    addTearDown(profile.dispose);
    await tester.pumpWidget(PuzzleRushApp(profileController: profile));
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    expect(find.text('Game preferences'), findsOneWidget);
    expect(find.text('Account'), findsOneWidget);
    expect(find.text('About'), findsOneWidget);
    expect(find.text('Haptic feedback'), findsOneWidget);
    expect(find.text('Reduce motion'), findsOneWidget);
    expect(find.text('Guest — scores stay on this device'), findsOneWidget);
    expect(find.text('Version $appVersion'), findsOneWidget);
    expect(find.text('Sign out'), findsNothing);
    expect(find.byType(RushCard), findsWidgets);
    expect(profile.stats.hapticsEnabled, isTrue);

    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    expect(profile.stats.hapticsEnabled, isFalse);
    await tester.tap(find.byType(Switch).at(1));
    await tester.pumpAndSettle();
    expect(profile.stats.reduceMotion, isTrue);
  });

  testWidgets('mode cards select on RushCard and Continue keeps the mode', (
    tester,
  ) async {
    _phone(tester, const Size(320, 720));
    await tester.pumpWidget(const PuzzleRushApp());
    final play = find.widgetWithText(PrimaryButton, 'Play');
    await tester.ensureVisible(play);
    await tester.tap(play);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final before = tester.widgetList<RushCard>(_modeCards).toList();
    expect(before.where((card) => card.selected), hasLength(1));
    expect(before.where((card) => card.tone != RushCardTone.surface), isEmpty);
    final modeScroll = find.descendant(
      of: find.byType(ModeSelectScreen),
      matching: find.byType(Scrollable),
    );
    for (final icon in [
      Icons.timer_rounded,
      Icons.favorite_rounded,
      Icons.school_rounded,
    ]) {
      await tester.scrollUntilVisible(
        find.byIcon(icon),
        120,
        scrollable: modeScroll,
      );
      expect(find.byIcon(icon), findsOneWidget);
    }
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.text('Survival'));
    await tester.tap(find.text('Survival'));
    await tester.pump();
    expect(find.text('Selected: Level 1 · Survival'), findsOneWidget);
    final selected = tester
        .widgetList<RushCard>(_modeCards)
        .where((card) => card.selected)
        .single;
    expect(selected.tone, RushCardTone.surface);
    final semantics = tester.getSemantics(
      find.descendant(
        of: find.widgetWithText(ModeCard, 'Survival'),
        matching: find.byType(RushCard),
      ),
    );
    expect(semantics.flagsCollection.isSelected, Tristate.isTrue);
    expect(semantics.label, contains('Selected'));

    await tester.ensureVisible(find.text('Continue'));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('20s / puzzle'), findsOneWidget);
    expect(find.text('Read the question'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('How scoring works'), 200);
    expect(find.text('How scoring works'), findsOneWidget);
    expect(find.widgetWithText(PrimaryButton, 'Start Game'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('mode select fits 360 and 390 widths', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final size in const [Size(360, 800), Size(390, 844)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(const PuzzleRushApp());
      await tester.tap(find.widgetWithText(PrimaryButton, 'Play'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Practice'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    }
  });

  testWidgets('personal best uses reward styling and other runs stay neutral', (
    tester,
  ) async {
    final profile = ProfileController.memory(
      results: [
        GameResult(
          id: 'best',
          mode: GameModeId.survival,
          score: 200,
          correct: 2,
          attempted: 2,
          bestCombo: 2,
          endedAt: DateTime.utc(2026, 1, 1),
        ),
      ],
    );
    await profile.load();
    addTearDown(profile.dispose);
    await tester.pumpWidget(PuzzleRushApp(profileController: profile));

    await _openGameOver(tester, _run(50));
    expect(find.text('Personal best!'), findsNothing);
    expect(_stat(tester, 'Final score').tone, RushCardTone.surface);
    expect(_stat(tester, 'Final score').value, '50');
    expect(_stat(tester, 'Best combo').value, '4');
    expect(_stat(tester, 'Accuracy').value, '60%');
    expect(find.text('Play Again'), findsOneWidget);
    expect(find.text('Return Home'), findsOneWidget);
    expect(find.text('View Leaderboard'), findsOneWidget);

    await tester.tap(find.text('Return Home'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome,'), findsOneWidget);

    await _openGameOver(tester, _run(250));
    expect(find.text('Personal best!'), findsOneWidget);
    final banner = tester.widget<Text>(find.text('Personal best!'));
    expect(banner.style?.color, AppColors.ink);
    expect(
      tester
          .widget<RushCard>(
            find.ancestor(
              of: find.text('Personal best!'),
              matching: find.byType(RushCard),
            ),
          )
          .tone,
      RushCardTone.reward,
    );
    expect(_stat(tester, 'Final score').tone, RushCardTone.reward);
    expect(_stat(tester, 'Final score').value, '250');
    expect(_stat(tester, 'Highest score').tone, RushCardTone.surface);
    expect(_stat(tester, 'Accuracy').value, '60%');
    expect(_stat(tester, 'Best combo').value, '4');
  });

  testWidgets('leaderboard rows select the current user and fit rank 100', (
    tester,
  ) async {
    _phone(tester, const Size(320, 720));
    final store = MemoryTokenStore();
    await store.write('jwt', 'tok');
    await store.write('username', 'hundred');
    final api = BackendApiClient(
      httpClient: MockClient((request) async {
        if (request.url.path == '/me') {
          return http.Response(
            '{"id":"11111111-1111-1111-1111-111111111111","username":"hundred"}',
            200,
          );
        }
        return http.Response(
          '{"mode":"survival","entries":['
          '{"rank":1,"username":"alpha","score":900,"correct":8,"rescue_used":false},'
          '{"rank":2,"username":"bravo","score":700,"correct":6,"rescue_used":false},'
          '{"rank":3,"username":"charlie","score":500,"correct":4,"rescue_used":false},'
          '{"rank":10,"username":"ten","score":120,"correct":2,"rescue_used":false},'
          '{"rank":100,"username":"hundred","score":40,"correct":1,"rescue_used":false}'
          ']}',
          200,
        );
      }),
    );
    final auth = AuthController(AuthRepository(api: api, store: store));
    await auth.load();
    await auth.verifyRestoredSession();
    await tester.pumpWidget(
      PuzzleRushApp(authController: auth, backendClient: api),
    );
    await tester.ensureVisible(find.text('Leaderboard'));
    await tester.tap(find.text('Leaderboard'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('#1'), findsOneWidget);
    final boardScroll = find.descendant(
      of: find.byType(LeaderboardScreen),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      find.text('10'),
      200,
      scrollable: boardScroll,
    );
    expect(find.text('10'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('100'),
      200,
      scrollable: boardScroll,
    );
    expect(find.text('100'), findsOneWidget);
    final rows = tester
        .widgetList<RushCard>(
          find.descendant(
            of: find.byType(LeaderboardScreen),
            matching: find.byType(RushCard),
          ),
        )
        .toList();
    expect(rows.where((card) => card.selected), hasLength(1));
    expect(rows.where((card) => !card.selected).length, greaterThan(0));
  });
}
