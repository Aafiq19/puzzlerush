import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/fish/fish_puzzle.dart';
import '../data/fish/rescue_puzzle_repository.dart';
import '../domain/rescue_outcome.dart';
import '../domain/rescue_question.dart';
import '../domain/rescue_question_generator.dart';
import 'game_controller.dart';

enum RescueViewStatus { loading, ready, unavailable, answered, timedOut }

const rescueCountdown = Duration(seconds: 6);

class RescueController extends ChangeNotifier {
  RescueController({
    RescuePuzzleSource? source,
    RescueQuestionGenerator? generator,
    TickerFactory? tickerFactory,
    DateTime Function()? clock,
  }) : _source = source,
       _generator = generator ?? RescueQuestionGenerator(),
       _tickerFactory = tickerFactory ?? _defaultTicker,
       _clock = clock ?? DateTime.now;

  final RescuePuzzleSource? _source;
  final RescueQuestionGenerator _generator;
  final TickerFactory _tickerFactory;
  final DateTime Function() _clock;

  RescueViewStatus status = RescueViewStatus.loading;
  FishPuzzle? puzzle;
  RescueQuestion? question;
  int? selected;
  DateTime? deadline;

  Timer? _timer;
  var _settled = false;
  var _disposed = false;

  static Timer _defaultTicker(Duration period, void Function() onTick) {
    return Timer.periodic(period, (_) => onTick());
  }

  bool get isSettled => _settled;

  int get remainingSeconds {
    final end = deadline;
    if (end == null) {
      return rescueCountdown.inSeconds;
    }
    final ms = end.difference(_clock()).inMilliseconds;
    if (ms <= 0) {
      return 0;
    }
    return ((ms + 999) ~/ 1000).clamp(0, rescueCountdown.inSeconds);
  }

  double get progress {
    final end = deadline;
    if (end == null) {
      return 1;
    }
    final ms = end.difference(_clock()).inMilliseconds;
    return (ms / rescueCountdown.inMilliseconds).clamp(0.0, 1.0);
  }

  RescueOutcome get outcome {
    if (status == RescueViewStatus.unavailable) {
      return RescueOutcome.unavailable;
    }
    if (status == RescueViewStatus.timedOut) {
      return RescueOutcome.failed;
    }
    if (status == RescueViewStatus.answered &&
        question != null &&
        selected != null &&
        question!.isCorrect(selected!)) {
      return RescueOutcome.succeeded;
    }
    if (status == RescueViewStatus.answered) {
      return RescueOutcome.failed;
    }
    return RescueOutcome.declined;
  }

  Future<void> load() async {
    final source = _source;
    if (source == null) {
      status = RescueViewStatus.unavailable;
      _settled = true;
      notifyListeners();
      return;
    }
    try {
      final fetched = await source.takePuzzle();
      if (_disposed || _settled) {
        return;
      }
      puzzle = fetched;
      question = _generator.next(fetched.counts);
      status = RescueViewStatus.loading;
    } catch (_) {
      if (_disposed) {
        return;
      }
      status = RescueViewStatus.unavailable;
      _settled = true;
    }
    notifyListeners();
  }

  void markImageReady() {
    if (_disposed || _settled || puzzle == null || question == null) {
      return;
    }
    if (status != RescueViewStatus.loading) {
      return;
    }
    status = RescueViewStatus.ready;
    deadline = _clock().add(rescueCountdown);
    _syncTicker();
    notifyListeners();
  }

  void markImageFailed() {
    if (_disposed || _settled) {
      return;
    }
    _settle(RescueViewStatus.unavailable);
  }

  void selectAnswer(int value) {
    if (_settled || status != RescueViewStatus.ready || question == null) {
      return;
    }
    selected = value;
    _settle(RescueViewStatus.answered);
  }

  void onAppBackgrounded() {
    syncDeadline();
  }

  void syncDeadline() {
    if (_settled || status != RescueViewStatus.ready || deadline == null) {
      return;
    }
    if (!_clock().isBefore(deadline!)) {
      _settle(RescueViewStatus.timedOut);
    }
  }

  void _onTick() {
    if (_settled) {
      return;
    }
    syncDeadline();
    if (!_settled) {
      notifyListeners();
    }
  }

  void _syncTicker() {
    if (_settled || status != RescueViewStatus.ready) {
      _stopTicker();
      return;
    }
    _timer ??= _tickerFactory(const Duration(milliseconds: 200), _onTick);
  }

  void _stopTicker() {
    _timer?.cancel();
    _timer = null;
  }

  void _settle(RescueViewStatus next) {
    if (_settled) {
      return;
    }
    _settled = true;
    status = next;
    _stopTicker();
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    if (!_settled && status != RescueViewStatus.unavailable) {
      _settled = true;
      status = RescueViewStatus.timedOut;
    }
    _stopTicker();
    super.dispose();
  }
}
