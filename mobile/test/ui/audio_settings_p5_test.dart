import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:puzzlerush/app.dart';
import 'package:puzzlerush/core/routing/app_routes.dart';
import 'package:puzzlerush/core/rush_audio.dart';
import 'package:puzzlerush/data/fish/fish_puzzle.dart';
import 'package:puzzlerush/data/fish/rescue_puzzle_repository.dart';
import 'package:puzzlerush/domain/game_mode.dart';
import 'package:puzzlerush/domain/math_puzzle_generator.dart';
import 'package:puzzlerush/state/game_controller.dart';
import 'package:puzzlerush/state/profile_controller.dart';
import 'package:puzzlerush/ui/widgets/answer_card.dart';
import 'package:puzzlerush/ui/widgets/primary_button.dart';

void main() {
  testWidgets('settings switches update the saved preference and the player', (
    tester,
  ) async {
    final profile = ProfileController.memory();
    await profile.load();
    addTearDown(profile.dispose);
    final backend = _RecordingAudio();
    final audio = RushAudio(backend);

    await tester.pumpWidget(
      PuzzleRushApp(profileController: profile, audio: audio),
    );
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    expect(find.text('Music'), findsOneWidget);
    expect(
      find.text('Background music during gameplay and rescue.'),
      findsOneWidget,
    );
    expect(find.text('Sound effects'), findsOneWidget);
    expect(profile.stats.musicEnabled, isTrue);
    expect(profile.stats.sfxEnabled, isTrue);

    audio.beginRun();
    await tester.pump();
    await tester.tap(find.text('Music'));
    await tester.pumpAndSettle();
    expect(profile.stats.musicEnabled, isFalse);
    expect(audio.musicEnabled, isFalse);
    expect(backend.events, contains('stop'));

    await tester.tap(find.text('Sound effects'));
    await tester.pumpAndSettle();
    expect(profile.stats.sfxEnabled, isFalse);
    final before = backend.events.length;
    audio.playCorrect();
    await tester.pump();
    expect(backend.events.length, before);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(profile.stats.musicEnabled, isFalse);
    expect(profile.stats.sfxEnabled, isFalse);
  });

  testWidgets(
    'gameplay starts music, answers play effects, and exit stops it',
    (tester) async {
      final backend = _RecordingAudio();
      final audio = RushAudio(backend);
      final controller = GameController(
        generator: MathPuzzleGenerator(random: Random(1)),
        tickerFactory: _unusedTicker,
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        PuzzleRushApp(gameController: controller, audio: audio),
      );
      await tester.tap(find.widgetWithText(PrimaryButton, 'Play'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Practice'));
      await tester.tap(find.text('Practice'));
      await tester.pump();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Start Game'));
      await tester.pumpAndSettle();

      expect(
        backend.events.where((event) => event.startsWith('play-music')).length,
        1,
      );

      final answer = controller.state.puzzle!.answer;
      await tester.tap(find.widgetWithText(AnswerCard, '$answer'));
      await tester.pump();
      expect(backend.events, contains('sfx:${RushAudio.tapAsset}'));
      expect(backend.events, contains('sfx:${RushAudio.correctAsset}'));

      await tester.tap(find.text('Continue'));
      await tester.pump();
      final wrong = controller.state.puzzle!.options.firstWhere(
        (option) => option != controller.state.puzzle!.answer,
      );
      await tester.tap(find.widgetWithText(AnswerCard, '$wrong'));
      await tester.pump();
      expect(backend.events, contains('sfx:${RushAudio.incorrectAsset}'));

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pumpAndSettle();
      expect(backend.events, contains('pause'));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(backend.events, contains('resume'));

      await tester.tap(find.text('Exit to Home'));
      await tester.pumpAndSettle();
      expect(backend.events, contains('stop'));
      expect(find.text('Choose challenge'), findsOneWidget);
      expect(find.text('Choose the correct answer'), findsNothing);
    },
  );

  testWidgets('rescue keeps the current track and game over stops music', (
    tester,
  ) async {
    final backend = _RecordingAudio();
    final audio = RushAudio(backend);
    final controller = GameController(
      generator: MathPuzzleGenerator(random: Random(2)),
      tickerFactory: _unusedTicker,
    );
    addTearDown(controller.dispose);
    final persisted = <String>[];

    await tester.pumpWidget(
      PuzzleRushApp(
        gameController: controller,
        audio: audio,
        rescueSource: _MissingRescue(),
        rescueTickerFactory: _unusedTicker,
        onRunFinished: (snapshot, {ownerKey = 'guest'}) async {
          persisted.add('persisted');
        },
      ),
    );
    final navContext = tester.element(find.text('Welcome,'));
    Navigator.pushNamed(
      navContext,
      AppRoutes.gameplay,
      arguments: GameModeConfig.survival,
    );
    await tester.pumpAndSettle();
    expect(
      backend.events.where((event) => event.startsWith('play-music')).length,
      1,
    );

    Navigator.pushNamed(navContext, AppRoutes.rescue);
    await tester.pumpAndSettle();
    expect(
      backend.events.where((event) => event.startsWith('play-music')).length,
      1,
    );
    Navigator.pop(navContext);
    await tester.pumpAndSettle();
    expect(backend.events, isNot(contains('stop')));

    for (var i = 0; i < 3; i++) {
      final wrong = controller.state.puzzle!.options.firstWhere(
        (option) => option != controller.state.puzzle!.answer,
      );
      controller.selectAnswer(wrong);
      controller.continueAfterFeedback();
    }
    await tester.pumpAndSettle();
    await tester.tap(find.text('End run'));
    await tester.pumpAndSettle();

    expect(persisted, ['persisted']);
    expect(backend.events, contains('stop'));
    expect(backend.events, isNot(contains('sfx:${RushAudio.victoryAsset}')));
    expect(find.text('Out of lives'), findsOneWidget);
  });

  testWidgets(
    'victory sound follows persistence and does not block celebration',
    (tester) async {
      final backend = _RecordingAudio();
      final audio = RushAudio(backend);
      final order = <String>[];
      final controller = GameController(
        generator: MathPuzzleGenerator(random: Random(4)),
        tickerFactory: _unusedTicker,
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        PuzzleRushApp(
          gameController: controller,
          audio: audio,
          onRunFinished: (snapshot, {ownerKey = 'guest'}) async {
            order.add('persist');
          },
        ),
      );
      final navContext = tester.element(
        find.widgetWithText(PrimaryButton, 'Play'),
      );
      Navigator.pushNamed(
        navContext,
        AppRoutes.gameplay,
        arguments: GameModeConfig.puzzleRush,
      );
      await tester.pumpAndSettle();

      for (var i = 0; i < 10; i++) {
        final answer = controller.state.puzzle!.answer;
        await tester.tap(find.widgetWithText(AnswerCard, '$answer'));
        await tester.pump();
        await tester.tap(find.widgetWithText(PrimaryButton, 'Continue'));
        await tester.pump();
      }
      await tester.pump();

      expect(order, ['persist']);
      expect(
        backend.events.indexOf('stop'),
        lessThan(backend.events.indexOf('sfx:${RushAudio.victoryAsset}')),
      );
      expect(find.text('YOU DID IT!'), findsOneWidget);
    },
  );
}

class _MissingRescue implements RescuePuzzleSource {
  @override
  Future<void> prefetch() async {}

  @override
  Future<FishPuzzle> takePuzzle() => Future<FishPuzzle>.error(StateError('no'));
}

Timer _unusedTicker(Duration period, void Function() onTick) {
  return _IdleTimer();
}

class _IdleTimer implements Timer {
  @override
  void cancel() {}

  @override
  bool get isActive => false;

  @override
  int get tick => 0;
}

class _RecordingAudio implements RushAudioBackend {
  final events = <String>[];

  @override
  Future<void> pauseMusic() async {
    events.add('pause');
  }

  @override
  Future<void> playEffect(String asset) async {
    events.add('sfx:$asset');
  }

  @override
  Future<void> playMusic(String asset, {required double volume}) async {
    events.add('play-music:$asset@$volume');
  }

  @override
  Future<void> resumeMusic() async {
    events.add('resume');
  }

  @override
  Future<void> stopMusic() async {
    events.add('stop');
  }
}
