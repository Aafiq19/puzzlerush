import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Device audio for gameplay music and short effects.
///
/// Playback is fire-and-forget. Failures are swallowed so a missing
/// decoder or plugin cannot stop a run, a rescue timer, or navigation.
class RushAudio {
  RushAudio(this._backend);

  final RushAudioBackend _backend;

  static const musicAsset = 'audio/music/relax_background1.m4a';
  static const tapAsset = 'audio/sfx/click_001.wav';
  static const correctAsset = 'audio/sfx/confirmation_001.wav';
  static const incorrectAsset = 'audio/sfx/error_001.wav';
  static const victoryAsset = 'audio/sfx/jingles_HIT00.wav';
  static const musicVolume = 0.22;

  var musicEnabled = true;
  var sfxEnabled = true;
  var _runActive = false;
  var _musicStarted = false;
  var _pausedByLifecycle = false;

  void beginRun() {
    _runActive = true;
    _pausedByLifecycle = false;
    unawaited(_startMusic());
  }

  /// Rescue keeps the track that gameplay already started.
  void continueRun() {
    _runActive = true;
    if (_musicStarted || _pausedByLifecycle) {
      return;
    }
    unawaited(_startMusic());
  }

  void endRun() {
    _runActive = false;
    _musicStarted = false;
    _pausedByLifecycle = false;
    unawaited(_safe(_backend.stopMusic));
  }

  void pauseForBackground() {
    if (!_runActive || !_musicStarted) {
      return;
    }
    _pausedByLifecycle = true;
    unawaited(_safe(_backend.pauseMusic));
  }

  void resumeFromForeground() {
    if (!_runActive || !_pausedByLifecycle || !musicEnabled) {
      return;
    }
    _pausedByLifecycle = false;
    unawaited(_safe(_backend.resumeMusic));
  }

  void setMusicEnabled(bool value) {
    musicEnabled = value;
    if (!value) {
      final wasStarted = _musicStarted;
      _musicStarted = false;
      _pausedByLifecycle = false;
      if (wasStarted) {
        unawaited(_safe(_backend.stopMusic));
      }
      return;
    }
    if (_runActive) {
      unawaited(_startMusic());
    }
  }

  void setSfxEnabled(bool value) {
    sfxEnabled = value;
  }

  void playTap() => _effect(tapAsset);

  void playCorrect() => _effect(correctAsset);

  void playIncorrect() => _effect(incorrectAsset);

  void playVictory() => _effect(victoryAsset);

  Future<void> _startMusic() async {
    if (!_runActive || !musicEnabled || _pausedByLifecycle) {
      return;
    }
    _musicStarted = true;
    await _safe(() => _backend.playMusic(musicAsset, volume: musicVolume));
  }

  void _effect(String asset) {
    if (!sfxEnabled) {
      return;
    }
    unawaited(_safe(() => _backend.playEffect(asset)));
  }

  Future<void> _safe(Future<void> Function() action) async {
    try {
      await action();
    } catch (error, stack) {
      _logPlaybackFailure(error, stack);
    }
  }
}

void _logPlaybackFailure(Object error, StackTrace stack) {
  if (kDebugMode) {
    debugPrint('RushAudio playback failed: $error\n$stack');
  }
}

/// Foreground game audio.
///
/// `respectSilence` is false, so iOS uses `AVAudioSessionCategory.playback`
/// and the Ring/Silent switch does not mute music or effects. `stayAwake`
/// stays false, and the app does not request background audio. Music is
/// paused when the app leaves the foreground.
final AudioContextConfig rushAudioSession = AudioContextConfig(
  respectSilence: false,
  stayAwake: false,
);

abstract class RushAudioBackend {
  Future<void> playMusic(String asset, {required double volume});
  Future<void> pauseMusic();
  Future<void> resumeMusic();
  Future<void> stopMusic();
  Future<void> playEffect(String asset);
}

class AudioplayersBackend implements RushAudioBackend {
  AudioPlayer? _music;
  AudioPlayer? _effects;
  var _sessionConfigured = false;

  AudioPlayer get _musicPlayer => _music ??= AudioPlayer();

  AudioPlayer get _effectPlayer => _effects ??= AudioPlayer();

  Future<void> _ensureSession() async {
    if (_sessionConfigured) {
      return;
    }
    _sessionConfigured = true;
    try {
      await AudioPlayer.global.setAudioContext(rushAudioSession.build());
    } catch (error, stack) {
      _logPlaybackFailure(error, stack);
    }
  }

  @override
  Future<void> playMusic(String asset, {required double volume}) async {
    await _ensureSession();
    final player = _musicPlayer;
    await player.setReleaseMode(ReleaseMode.loop);
    await player.setVolume(volume);
    await player.play(AssetSource(asset));
  }

  @override
  Future<void> pauseMusic() => _musicPlayer.pause();

  @override
  Future<void> resumeMusic() => _musicPlayer.resume();

  @override
  Future<void> stopMusic() async {
    final player = _music;
    if (player == null) {
      return;
    }
    await player.stop();
  }

  @override
  Future<void> playEffect(String asset) async {
    await _ensureSession();
    final player = _effectPlayer;
    await player.stop();
    await player.play(AssetSource(asset));
  }

  Future<void> dispose() async {
    await _music?.dispose();
    await _effects?.dispose();
    _music = null;
    _effects = null;
  }
}
