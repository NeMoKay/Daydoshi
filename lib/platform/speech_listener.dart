import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

import '../domain/pronunciation.dart';
import '../domain/syllable.dart';

class SpeechListener {
  const SpeechListener({required this.modelFolder, this.libraryFolder});

  static const int sampleRate = 16000;
  static const List<String> modelFiles = [
    'encoder.onnx',
    'decoder.onnx',
    'joiner.onnx',
    'tokens.txt',
  ];
  static const double _leadSeconds = 0.4;
  static const double _tailSeconds = 0.8;
  static const double _threshold = 0.02;

  final String modelFolder;
  final String? libraryFolder;

  List<Syllable>? hear(Float32List samples, List<Syllable> expected) {
    if (expected.isEmpty) {
      return null;
    }
    sherpa.initBindings(libraryFolder);
    final previousFolder = Directory.current;
    Directory.current = modelFolder;
    try {
      return _compare(samples, expected);
    } finally {
      Directory.current = previousFolder;
    }
  }

  List<Syllable>? _compare(Float32List samples, List<Syllable> expected) {
    final tokens = _loadTokens();
    final sound = _padded(samples);
    final byTone = _choose(sound, PronunciationOptions.tones(expected), tokens);
    var current = byTone ?? expected;
    var recognized = byTone != null;
    for (var index = 0; index < expected.length; index += 1) {
      final better = _choose(
        sound,
        PronunciationOptions.sounds(current, index),
        tokens,
      );
      if (better != null) {
        current = better;
        recognized = true;
      }
    }
    return recognized ? current : null;
  }

  Set<String> _loadTokens() {
    final lines = File('tokens.txt').readAsLinesSync();
    return {for (final line in lines) line.split(' ').first};
  }

  static Float32List _padded(Float32List samples) {
    final lead = (_leadSeconds * sampleRate).round();
    final tail = (_tailSeconds * sampleRate).round();
    final result = Float32List(lead + samples.length + tail);
    result.setAll(lead, samples);
    return result;
  }

  static List<String> _phones(List<Syllable> syllables) {
    return [
      for (final syllable in syllables) ...[
        if (syllable.initial.isNotEmpty) syllable.initial,
        syllable.markedFinale,
      ],
    ];
  }

  List<Syllable>? _choose(
    Float32List sound,
    List<List<Syllable>> variants,
    Set<String> tokens,
  ) {
    final lines = <String>[];
    for (var index = 0; index < variants.length; index += 1) {
      final phones = _phones(variants[index]);
      if (phones.every(tokens.contains)) {
        lines.add('${phones.join(' ')} @$index');
      }
    }
    if (lines.isEmpty) {
      return null;
    }
    final keywords = '${lines.join('\n')}\n';
    final spotter = sherpa.KeywordSpotter(_config(keywords));
    final stream = spotter.createStream();
    try {
      stream.acceptWaveform(samples: sound, sampleRate: sampleRate);
      stream.inputFinished();
      while (spotter.isReady(stream)) {
        spotter.decode(stream);
        final keyword = spotter.getResult(stream).keyword;
        if (keyword.isNotEmpty) {
          return variants[int.parse(keyword)];
        }
      }
      return null;
    } finally {
      stream.free();
      spotter.free();
    }
  }

  sherpa.KeywordSpotterConfig _config(String keywords) {
    return sherpa.KeywordSpotterConfig(
      model: sherpa.OnlineModelConfig(
        transducer: sherpa.OnlineTransducerModelConfig(
          encoder: 'encoder.onnx',
          decoder: 'decoder.onnx',
          joiner: 'joiner.onnx',
        ),
        tokens: 'tokens.txt',
        debug: false,
      ),
      maxActivePaths: 16,
      keywordsScore: 1,
      keywordsThreshold: _threshold,
      keywordsBuf: keywords,
      keywordsBufSize: utf8.encode(keywords).length,
    );
  }
}
