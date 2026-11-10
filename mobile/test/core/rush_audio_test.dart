import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:puzzlerush/core/rush_audio.dart';
import 'package:puzzlerush/data/stats_repository.dart';

void main() {
  test('music and sound effects default to enabled and persist', () async {
    final repo = MemoryStatsRepository();
    expect(await repo.musicEnabled(), isTrue);
    expect(await repo.sfxEnabled(), isTrue);
    await repo.setMusicEnabled(false);
    await repo.setSfxEnabled(false);
    expect(await repo.musicEnabled(), isFalse);
    expect(await repo.sfxEnabled(), isFalse);
  });

  test(
    'disabled music does not start and disabled effects do not play',
    () async {
      final backend = _RecordingAudio();
      final audio = RushAudio(backend);
      audio.setMusicEnabled(false);
      audio.setSfxEnabled(false);
      audio.beginRun();
      audio.playTap();
      audio.playCorrect();
      await _flush();
      expect(backend.events, isEmpty);
    },
  );

  test('a run starts music once and rescue does not restart it', () async {
    final backend = _RecordingAudio();
    final audio = RushAudio(backend);
    audio.beginRun();
    await _flush();
    audio.continueRun();
    await _flush();
    expect(backend.events.where((event) => event.startsWith('play-music')), [
      'play-music:${RushAudio.musicAsset}@${RushAudio.musicVolume}',
    ]);
  });

  test(
    'background pauses music and foreground resumes only an active run',
    () async {
      final backend = _RecordingAudio();
      final audio = RushAudio(backend);
      audio.beginRun();
      await _flush();
      audio.pauseForBackground();
      await _flush();
      audio.resumeFromForeground();
      await _flush();
      audio.endRun();
      await _flush();
      audio.resumeFromForeground();
      await _flush();
      expect(backend.events, [
        'play-music:${RushAudio.musicAsset}@${RushAudio.musicVolume}',
        'pause',
        'resume',
        'stop',
      ]);
    },
  );

  test('turning music off during a run stops it immediately', () async {
    final backend = _RecordingAudio();
    final audio = RushAudio(backend);
    audio.beginRun();
    await _flush();
    audio.setMusicEnabled(false);
    await _flush();
    expect(backend.events.last, 'stop');
    audio.beginRun();
    await _flush();
    expect(
      backend.events.where((event) => event.startsWith('play-music')).length,
      1,
    );
  });

  test('playback errors do not escape the audio service', () async {
    final backend = _RecordingAudio()..fail = true;
    final audio = RushAudio(backend);
    audio.beginRun();
    audio.playCorrect();
    audio.playVictory();
    audio.pauseForBackground();
    audio.endRun();
    await _flush();
    expect(audio.musicEnabled, isTrue);
  });

  test('playback paths are iOS-readable AAC and PCM files', () {
    expect(RushAudio.musicAsset, endsWith('.m4a'));
    expect(RushAudio.tapAsset, endsWith('.wav'));
    expect(RushAudio.correctAsset, endsWith('.wav'));
    expect(RushAudio.incorrectAsset, endsWith('.wav'));
    expect(RushAudio.victoryAsset, endsWith('.wav'));
    for (final asset in [
      RushAudio.musicAsset,
      RushAudio.tapAsset,
      RushAudio.correctAsset,
      RushAudio.incorrectAsset,
      RushAudio.victoryAsset,
    ]) {
      expect(asset.startsWith('assets/'), isFalse);
    }

    final music = File('assets/${RushAudio.musicAsset}').readAsBytesSync();
    expect(String.fromCharCodes(music.sublist(4, 8)), 'ftyp');
    expect(String.fromCharCodes(music.sublist(8, 12)), 'M4A ');
    expect(_containsAscii(music, 'mp4a'), isTrue);

    for (final asset in [
      RushAudio.tapAsset,
      RushAudio.correctAsset,
      RushAudio.incorrectAsset,
      RushAudio.victoryAsset,
    ]) {
      final bytes = File('assets/$asset').readAsBytesSync();
      expect(String.fromCharCodes(bytes.sublist(0, 4)), 'RIFF');
      expect(String.fromCharCodes(bytes.sublist(8, 12)), 'WAVE');
      expect(bytes[20], 1);
      expect(bytes[21], 0);
    }
  });

  test('iOS session plays in the foreground and ignores the silent switch', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() {
      debugDefaultTargetPlatformOverride = null;
    });

    expect(rushAudioSession.respectSilence, isFalse);
    expect(rushAudioSession.stayAwake, isFalse);
    final session = rushAudioSession.build();
    expect(session.iOS.category, AVAudioSessionCategory.playback);
    expect(session.iOS.options, isEmpty);
  });

  testWidgets('the device player reports startup failure without escaping', (
    tester,
  ) async {
    final audio = RushAudio(AudioplayersBackend());
    audio.beginRun();
    audio.playTap();
    await tester.pump();
    audio.endRun();
    await tester.pump();
    expect(audio.musicEnabled, isTrue);
    expect(audio.sfxEnabled, isTrue);
  });

  test('answer and victory effects use the selected assets', () async {
    final backend = _RecordingAudio();
    final audio = RushAudio(backend);
    audio.playTap();
    audio.playCorrect();
    audio.playIncorrect();
    audio.playVictory();
    await _flush();
    expect(backend.events, [
      'sfx:${RushAudio.tapAsset}',
      'sfx:${RushAudio.correctAsset}',
      'sfx:${RushAudio.incorrectAsset}',
      'sfx:${RushAudio.victoryAsset}',
    ]);
  });
}

Future<void> _flush() => Future<void>.delayed(Duration.zero);

bool _containsAscii(List<int> bytes, String text) {
  final needle = text.codeUnits;
  for (var i = 0; i <= bytes.length - needle.length; i++) {
    var matches = true;
    for (var j = 0; j < needle.length; j++) {
      if (bytes[i + j] != needle[j]) {
        matches = false;
        break;
      }
    }
    if (matches) {
      return true;
    }
  }
  return false;
}

class _RecordingAudio implements RushAudioBackend {
  final events = <String>[];
  var fail = false;

  @override
  Future<void> pauseMusic() async {
    if (fail) {
      throw StateError('pause');
    }
    events.add('pause');
  }

  @override
  Future<void> playEffect(String asset) async {
    if (fail) {
      throw StateError('effect');
    }
    events.add('sfx:$asset');
  }

  @override
  Future<void> playMusic(String asset, {required double volume}) async {
    if (fail) {
      throw StateError('music');
    }
    events.add('play-music:$asset@$volume');
  }

  @override
  Future<void> resumeMusic() async {
    if (fail) {
      throw StateError('resume');
    }
    events.add('resume');
  }

  @override
  Future<void> stopMusic() async {
    if (fail) {
      throw StateError('stop');
    }
    events.add('stop');
  }
}
