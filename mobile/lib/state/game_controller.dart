import 'dart:async';

import 'package:flutter/foundation.dart';

import '../domain/game_engine.dart';
import '../domain/game_level.dart';
import '../domain/game_mode.dart';
import '../domain/game_state.dart';
import '../domain/math_puzzle_generator.dart';
import '../domain/owner_keys.dart';
import '../domain/rescue_outcome.dart';

typedef TickerFactory = Timer Function(Duration period, void Function() onTick);

/// Owns the engine, puzzle generator, and one-second clock. UI only renders [state].
class GameController extends ChangeNotifier {
  GameController({
    GameEngine? engine,
    MathPuzzleGenerator? generator,
    TickerFactory? tickerFactory,
  }) : _engine = engine ?? GameEngine(),
       _generator = generator ?? MathPuzzleGenerator(),
       _tickerFactory = tickerFactory ?? _defaultTicker;

  final GameEngine _engine;
  final MathPuzzleGenerator _generator;
  final TickerFactory _tickerFactory;
  Timer? _timer;

  GameState get state => _engine.state;

  /// Captured at [start] so a later login/logout cannot reassign the run.
  String ownerKey = OwnerKeys.guest;

  /// Captured at [start] so a later selection cannot change this run.
  int level = GameLevel.minLevel;

  static Timer _defaultTicker(Duration period, void Function() onTick) {
    return Timer.periodic(period, (_) => onTick());
  }

  void start(GameModeConfig mode, {String? ownerKey, int? level}) {
    this.ownerKey = ownerKey ?? OwnerKeys.guest;
    this.level = GameLevel.clamp(level ?? GameLevel.minLevel);
    _stopTicker();
    _engine.start(
      mode: mode,
      puzzle: _generator.next(round: 1, level: this.level),
      level: this.level,
    );
    _syncTicker();
    notifyListeners();
  }

  void restart() {
    start(state.mode, ownerKey: ownerKey, level: level);
  }

  void selectAnswer(int value) {
    if (state.phase != GamePhase.awaitingAnswer) {
      return;
    }
    _engine.answer(value);
    _syncTicker();
    notifyListeners();
  }

  void continueAfterFeedback() {
    if (state.phase != GamePhase.showingFeedback) {
      return;
    }
    if (_engine.canOfferRescue) {
      _engine.offerRescue();
      _syncTicker();
      notifyListeners();
      return;
    }
    final nextRound = state.round + 1;
    _engine.continueNext(_generator.next(round: nextRound, level: level));
    _syncTicker();
    notifyListeners();
  }

  void resolveRescue(RescueOutcome outcome) {
    if (state.phase != GamePhase.offeringRescue) {
      return;
    }
    _engine.resolveRescue(outcome);
    if (state.phase == GamePhase.showingFeedback) {
      _engine.continueNext(
        _generator.next(round: state.round + 1, level: level),
      );
    }
    _syncTicker();
    notifyListeners();
  }

  void pause() {
    _engine.pause();
    _stopTicker();
    notifyListeners();
  }

  void pauseFromLifecycle() {
    if (state.phase == GamePhase.awaitingAnswer ||
        state.phase == GamePhase.showingFeedback) {
      pause();
    }
  }

  void resume() {
    _engine.resume();
    _syncTicker();
    notifyListeners();
  }

  void handleTick() {
    _engine.tick();
    _syncTicker();
    notifyListeners();
  }

  bool get tickerIsActive => _timer != null;

  void _syncTicker() {
    final shouldRun =
        state.phase == GamePhase.awaitingAnswer &&
        state.remainingSeconds != null;
    if (!shouldRun) {
      _stopTicker();
      return;
    }
    _timer ??= _tickerFactory(const Duration(seconds: 1), handleTick);
  }

  void _stopTicker() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void dispose() {
    _stopTicker();
    super.dispose();
  }
}
