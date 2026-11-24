import 'package:flutter_test/flutter_test.dart';
import 'package:puzzlerush/data/stats_repository.dart';
import 'package:puzzlerush/domain/game_mode.dart';
import 'package:puzzlerush/domain/game_result.dart';
import 'package:puzzlerush/domain/game_state.dart';
import 'package:puzzlerush/domain/owner_keys.dart';
import 'package:puzzlerush/state/profile_controller.dart';

GameResult _result({
  required String id,
  required String ownerKey,
  int score = 100,
}) {
  return GameResult(
    id: id,
    mode: GameModeId.survival,
    score: score,
    correct: 1,
    attempted: 1,
    bestCombo: 1,
    endedAt: DateTime.utc(2026, 1, 1),
    ownerKey: ownerKey,
  );
}

GameState _finishedRun() {
  return GameState(
    mode: GameModeConfig.survival,
    phase: GamePhase.gameOver,
    round: 3,
    score: 300,
    comboStreak: 0,
    bestCombo: 2,
    correctCount: 2,
    attemptedCount: 3,
    lives: 0,
    gameOverReason: GameOverReason.livesDepleted,
  );
}

void main() {
  test(
    'profile statistics stay isolated across guest and two accounts',
    () async {
      final profile = ProfileController.memory(
        results: [
          _result(id: 'g', ownerKey: OwnerKeys.guest, score: 50),
          _result(id: 'a', ownerKey: OwnerKeys.account('alice'), score: 400),
          _result(id: 'b', ownerKey: OwnerKeys.account('bob'), score: 900),
        ],
      );

      await profile.load();
      expect(profile.ownerKey, OwnerKeys.guest);
      expect(profile.stats.bestScore, 50);
      expect(profile.stats.gamesPlayed, 1);

      await profile.setActiveOwner(OwnerKeys.account('alice'));
      expect(profile.stats.bestScore, 400);
      expect(profile.summary.highestScore, 400);
      expect(profile.scoreHistory.single.id, 'a');

      await profile.setActiveOwner(OwnerKeys.account('bob'));
      expect(profile.stats.bestScore, 900);
      expect(profile.scoreHistory.single.id, 'b');

      await profile.setActiveOwner(OwnerKeys.guest);
      expect(profile.stats.bestScore, 50);

      await profile.setActiveOwner(OwnerKeys.account('alice'));
      expect(profile.stats.bestScore, 400);
    },
  );

  test(
    'recordRun keeps the captured owner if the active owner later changes',
    () async {
      final repo = MemoryStatsRepository();
      final profile = ProfileController(repo);
      await profile.setActiveOwner(OwnerKeys.guest);

      final saved = await profile.recordRun(
        _finishedRun(),
        ownerKey: OwnerKeys.account('alice'),
      );
      expect(saved.ownerKey, OwnerKeys.account('alice'));
      expect(profile.stats.gamesPlayed, 0);

      await profile.setActiveOwner(OwnerKeys.account('alice'));
      expect(profile.stats.gamesPlayed, 1);
      expect(profile.stats.bestScore, 300);
      expect(profile.isLevelUnlocked(2), isTrue);
      expect(profile.isLevelUnlocked(1), isTrue);
    },
  );

  test('practice does not unlock the next level', () async {
    final profile = ProfileController.memory();
    await profile.load();
    await profile.recordRun(
      GameState(
        mode: GameModeConfig.practice,
        phase: GamePhase.gameOver,
        round: 10,
        score: 1500,
        comboStreak: 0,
        bestCombo: 10,
        correctCount: 10,
        attemptedCount: 10,
        level: 1,
      ),
    );
    expect(profile.isLevelUnlocked(2), isFalse);

    await profile.recordRun(
      GameState(
        mode: GameModeConfig.puzzleRush,
        phase: GamePhase.gameOver,
        round: 10,
        score: 299,
        comboStreak: 0,
        bestCombo: 2,
        correctCount: 2,
        attemptedCount: 10,
        level: 1,
      ),
    );
    expect(profile.isLevelUnlocked(2), isFalse);

    await profile.recordRun(
      const GameState(
        mode: GameModeConfig.puzzleRush,
        phase: GamePhase.gameOver,
        round: 10,
        score: 300,
        comboStreak: 0,
        bestCombo: 2,
        correctCount: 2,
        attemptedCount: 10,
        level: 1,
      ),
    );
    expect(profile.isLevelUnlocked(2), isTrue);
    expect(profile.isLevelUnlocked(3), isFalse);
  });
}
