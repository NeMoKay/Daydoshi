import 'dart:async';
import 'dart:convert';

import 'package:shilao/app/services.dart';
import 'package:shilao/domain/pronunciation.dart';
import 'package:shilao/domain/syllable.dart';
import 'package:flutter/foundation.dart';

class SilentSpeaker implements Speaker {
  final List<String> played = [];
  final ValueNotifier<String?> _playing = ValueNotifier(null);
  bool lasts = false;
  Completer<bool>? _sounding;

  void sound(String? asset) {
    _playing.value = asset;
  }

  void finish({bool completed = true}) {
    final sounding = _sounding;
    _sounding = null;
    _playing.value = null;
    sounding?.complete(completed);
  }

  @override
  ValueListenable<String?> get playing {
    return _playing;
  }

  @override
  double rate = 1;

  @override
  Future<bool> play(String asset, {double? rate}) async {
    played.add(asset);
    if (!lasts) {
      return true;
    }
    finish(completed: false);
    final sounding = Completer<bool>();
    _sounding = sounding;
    _playing.value = asset;
    return sounding.future;
  }

  @override
  Future<bool> playFile(String path) async {
    played.add(path);
    return true;
  }

  @override
  Future<void> stop() async {
    if (_sounding != null) {
      finish(completed: false);
    }
  }
}

class MemoryFiles implements FileExchange {
  final List<SavedFile> saved = [];
  String? nextText;

  @override
  Future<bool> save(SavedFile file) async {
    saved.add(file);
    return true;
  }

  @override
  Future<String?> openText({
    required String description,
    required List<String> extensions,
  }) async {
    return nextText;
  }

  String get lastText {
    return utf8.decode(saved.last.bytes);
  }
}

class BrokenCoach extends ScriptedCoach {
  @override
  Future<PronunciationAttempt> finish(List<Syllable> expected) async {
    throw ArgumentError('библиотека не нашлась');
  }
}

class ScriptedCoach implements PronunciationCoach {
  ScriptedCoach({this.allowed = true, this.hear});

  final bool allowed;
  final List<Syllable?>? Function(List<Syllable> expected)? hear;
  final ValueNotifier<double> _loudness = ValueNotifier(0);

  @override
  ValueListenable<double> get loudness {
    return _loudness;
  }

  @override
  Future<bool> start({
    required int syllables,
    required VoidCallback onSilence,
  }) async {
    return allowed;
  }

  @override
  Future<PronunciationAttempt> finish(List<Syllable> expected) async {
    final answer = hear;
    final heard = answer == null ? expected : answer(expected);
    return PronunciationAttempt(
      recording: 'запись.wav',
      report: heard == null
          ? null
          : PronunciationReport([
              for (var index = 0; index < expected.length; index += 1)
                SyllableScore(expected: expected[index], heard: heard[index]),
            ]),
    );
  }

  @override
  Future<void> cancel() async {}
}

class ScriptedTranslator implements Translator {
  final List<String> asked = [];
  bool works = true;
  bool finds = true;

  @override
  Future<String?> translate(String chinese) async {
    asked.add(chinese);
    if (!works) {
      return null;
    }
    return finds ? 'Перевод: $chinese' : '';
  }
}

class TestServices {
  TestServices({PronunciationCoach? coach}) : coach = coach ?? ScriptedCoach();

  final SilentSpeaker speaker = SilentSpeaker();
  final MemoryFiles files = MemoryFiles();
  final ScriptedTranslator translator = ScriptedTranslator();
  final PronunciationCoach coach;

  AppServices get services {
    return AppServices(
      speaker: speaker,
      files: files,
      coach: coach,
      translator: translator,
    );
  }
}
