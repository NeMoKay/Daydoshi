import 'package:flutter/foundation.dart';

import '../domain/pronunciation.dart';
import '../domain/syllable.dart';
import '../domain/story.dart';
import '../domain/word.dart';
import '../domain/word_example.dart';

class SpeechAssets {
  const SpeechAssets._();

  static String? word(Word word) {
    if (word.isOwn) {
      return null;
    }
    return 'assets/audio/words/${word.id}.m4a';
  }

  static String storyLine(StoryLine line) {
    return _story(line.code);
  }

  static String _story(String code) {
    return 'assets/audio/stories/$code.m4a';
  }

  static String example(WordExample example) {
    if (example.storyLine.isNotEmpty) {
      return _story(example.storyLine);
    }
    return 'assets/audio/examples/${example.wordId}.m4a';
  }
}

abstract interface class Speaker {
  static const double slowRate = 0.7;

  ValueListenable<String?> get playing;

  double get rate;

  set rate(double value);

  Future<bool> play(String asset, {double? rate});

  Future<bool> playFile(String path);

  Future<void> stop();
}

class PronunciationAttempt {
  const PronunciationAttempt({required this.report, required this.recording});

  final PronunciationReport? report;
  final String recording;
}

abstract interface class PronunciationCoach {
  ValueListenable<double> get loudness;

  Future<bool> start({required int syllables, required VoidCallback onSilence});

  Future<PronunciationAttempt> finish(List<Syllable> expected);

  Future<void> cancel();
}

class SavedFile {
  const SavedFile({
    required this.name,
    required this.extension,
    required this.description,
    required this.bytes,
  });

  final String name;
  final String extension;
  final String description;
  final Uint8List bytes;
}

abstract interface class FileExchange {
  Future<bool> save(SavedFile file);

  Future<String?> openText({
    required String description,
    required List<String> extensions,
  });
}

abstract interface class Translator {
  Future<String?> translate(String chinese);
}

class AppServices {
  const AppServices({
    required this.speaker,
    required this.files,
    this.coach,
    this.translator,
  });

  final Speaker speaker;
  final FileExchange files;
  final PronunciationCoach? coach;
  final Translator? translator;
}
