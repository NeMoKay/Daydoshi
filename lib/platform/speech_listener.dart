import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

import '../domain/heard_speech.dart';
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
  static const double _pieceLead = 0.12;
  static const double _pieceTail = 0.05;
  static const double _trust = 1.75;
  static const int _longestWord = 4;

  final String modelFolder;
  final String? libraryFolder;

  List<Syllable?>? hear(Float32List samples, List<Syllable> expected) {
    if (expected.isEmpty) {
      return null;
    }
    return _besideModel(() {
      final sound = _padded(samples);
      final spotter = _VariantSpotter();
      try {
        if (expected.length > _longestWord) {
          return _hearPhrase(spotter, sound, expected);
        }
        return _hearWord(spotter, sound, expected) ??
            _hearPhrase(spotter, sound, expected);
      } finally {
        spotter.free();
      }
    });
  }

  T _besideModel<T>(T Function() work) {
    sherpa.initBindings(libraryFolder);
    final previousFolder = Directory.current;
    Directory.current = modelFolder;
    try {
      return work();
    } finally {
      Directory.current = previousFolder;
    }
  }

  static List<Syllable>? _hearWord(
    _VariantSpotter spotter,
    Float32List sound,
    List<Syllable> expected,
  ) {
    final byTone = spotter.choose(sound, PronunciationOptions.tones(expected));
    var current = byTone ?? expected;
    var recognized = byTone != null;
    for (var index = 0; index < expected.length; index += 1) {
      final better = spotter.choose(
        sound,
        PronunciationOptions.sounds(current, index),
      );
      if (better != null) {
        current = better;
        recognized = true;
      }
    }
    return recognized ? current : null;
  }

  static List<Syllable?>? _hearPhrase(
    _VariantSpotter spotter,
    Float32List sound,
    List<Syllable> expected,
  ) {
    final speech = _recognize(sound);
    final places = speech.match(expected);
    if (places == null) {
      return null;
    }
    return [
      for (var index = 0; index < expected.length; index += 1)
        _settle(spotter, sound, speech, places[index], expected[index]),
    ];
  }

  static HeardSpeech _recognize(Float32List sound) {
    final recognizer = sherpa.OnlineRecognizer(
      sherpa.OnlineRecognizerConfig(
        model: _model,
        decodingMethod: 'greedy_search',
        enableEndpoint: false,
      ),
    );
    final stream = recognizer.createStream();
    try {
      stream.acceptWaveform(samples: sound, sampleRate: sampleRate);
      stream.inputFinished();
      while (recognizer.isReady(stream)) {
        recognizer.decode(stream);
      }
      final result = recognizer.getResult(stream);
      return HeardSpeech.fromPhones(result.tokens, result.timestamps);
    } finally {
      stream.free();
      recognizer.free();
    }
  }

  static Syllable? _settle(
    _VariantSpotter spotter,
    Float32List sound,
    HeardSpeech speech,
    int? place,
    Syllable expected,
  ) {
    if (place == null) {
      return null;
    }
    final heard = speech.syllables[place].syllable;
    if (SyllableScore(expected: expected, heard: heard).isExact) {
      return heard;
    }
    final before = speech.before(place);
    final after = speech.after(place);
    final end = speech.startOf(place + 2);
    final chosen = spotter.choose(
      _padded(
        _cut(
          sound,
          from: speech.startOf(place - 1)! - _pieceLead,
          to: end == null ? null : end + _pieceTail,
        ),
      ),
      [
        for (final syllable in [expected, heard]) [?before, syllable, ?after],
      ],
      trust: _trust,
    );
    final trusted = chosen != null && chosen.contains(expected);
    return trusted ? expected : heard;
  }

  static Float32List _cut(
    Float32List sound, {
    required double from,
    double? to,
  }) {
    final start = max(0, (from * sampleRate).round());
    final end = to == null
        ? sound.length
        : min(sound.length, (to * sampleRate).round());
    return Float32List.sublistView(sound, start, end);
  }

  static Float32List _padded(Float32List samples) {
    final lead = (_leadSeconds * sampleRate).round();
    final tail = (_tailSeconds * sampleRate).round();
    final result = Float32List(lead + samples.length + tail);
    result.setAll(lead, samples);
    return result;
  }

  static sherpa.OnlineModelConfig get _model {
    return const sherpa.OnlineModelConfig(
      transducer: sherpa.OnlineTransducerModelConfig(
        encoder: 'encoder.onnx',
        decoder: 'decoder.onnx',
        joiner: 'joiner.onnx',
      ),
      tokens: 'tokens.txt',
      debug: false,
    );
  }
}

class _VariantSpotter {
  static const String _neverSaid = 'zh uāng zh uāng zh uāng @никогда\n';
  static const double _threshold = 0.02;

  final sherpa.KeywordSpotter _spotter = sherpa.KeywordSpotter(
    sherpa.KeywordSpotterConfig(
      model: SpeechListener._model,
      maxActivePaths: 16,
      keywordsScore: 1,
      keywordsThreshold: _threshold,
      keywordsBuf: _neverSaid,
      keywordsBufSize: utf8.encode(_neverSaid).length,
    ),
  );
  final Set<String> _tokens = {
    for (final line in File('tokens.txt').readAsLinesSync())
      line.split(' ').first,
  };

  static List<String> _phones(List<Syllable> syllables) {
    return [
      for (final syllable in syllables) ...[
        if (syllable.initial.isNotEmpty) syllable.initial,
        syllable.markedFinale,
      ],
    ];
  }

  List<Syllable>? choose(
    Float32List sound,
    List<List<Syllable>> variants, {
    double trust = 1,
  }) {
    final keywords = <String>[];
    for (var index = 0; index < variants.length; index += 1) {
      final phones = _phones(variants[index]);
      if (phones.every(_tokens.contains)) {
        final score = index == 0 ? trust : 1.0;
        keywords.add('${phones.join(' ')} :$score @$index');
      }
    }
    if (keywords.isEmpty) {
      return null;
    }
    final stream = _spotter.createStream(keywords: keywords.join('/'));
    try {
      stream.acceptWaveform(
        samples: sound,
        sampleRate: SpeechListener.sampleRate,
      );
      stream.inputFinished();
      while (_spotter.isReady(stream)) {
        _spotter.decode(stream);
        final keyword = _spotter.getResult(stream).keyword;
        if (keyword.isNotEmpty) {
          return variants[int.parse(keyword)];
        }
      }
      return null;
    } finally {
      stream.free();
    }
  }

  void free() {
    _spotter.free();
  }
}
