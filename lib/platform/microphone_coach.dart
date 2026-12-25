import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as path;
import 'package:record/record.dart';

import '../app/services.dart';
import '../domain/pronunciation.dart';
import '../domain/syllable.dart';
import 'recording_folder.dart';
import 'speech_listener.dart';

class MicrophoneCoach implements PronunciationCoach {
  MicrophoneCoach({required this.folder, required this.assets});

  static const String _modelAssets = 'assets/speech';
  static const double _speechLevel = 0.02;
  static const double _targetPeak = 0.6;
  static const int _longestWord = 4;
  static const Duration _pauseAfterWord = Duration(milliseconds: 900);
  static const Duration _pauseAfterPhrase = Duration(milliseconds: 1500);
  static const Duration _wordTime = Duration(seconds: 6);
  static const Duration _syllableTime = Duration(milliseconds: 800);

  final Directory folder;
  final AssetBundle assets;
  final AudioRecorder _recorder = AudioRecorder();
  final ValueNotifier<double> _loudness = ValueNotifier(0);
  final BytesBuilder _sound = BytesBuilder();
  late final RecordingFolder _recordings = RecordingFolder(
    Directory(path.join(folder.path, 'voice')),
  );
  StreamSubscription<Uint8List>? _subscription;
  Completer<void> _ended = Completer<void>();

  @override
  ValueListenable<double> get loudness {
    return _loudness;
  }

  @override
  Future<bool> start({
    required int syllables,
    required VoidCallback onSilence,
  }) async {
    await cancel();
    if (!await _recorder.hasPermission()) {
      return false;
    }
    _sound.clear();
    _ended = Completer<void>();
    final stream = await _recorder.startStream(
      const RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: SpeechListener.sampleRate,
        numChannels: 1,
      ),
    );
    final extra = max(0, syllables - _longestWord);
    final silence = _SilenceWatch(
      speechLevel: _speechLevel,
      pause: extra > 0 ? _pauseAfterPhrase : _pauseAfterWord,
      limit: _wordTime + _syllableTime * extra,
      onSilence: onSilence,
    );
    _subscription = stream.listen(
      (bytes) {
        _sound.add(bytes);
        final samples = _toSamples(bytes);
        final level = _levelOf(samples);
        _loudness.value = level;
        silence.add(level, samples.length);
      },
      onDone: () {
        if (!_ended.isCompleted) {
          _ended.complete();
        }
      },
    );
    return true;
  }

  @override
  Future<PronunciationAttempt> finish(List<Syllable> expected) async {
    await _recorder.stop();
    await _ended.future.timeout(const Duration(seconds: 1), onTimeout: () {});
    await _subscription?.cancel();
    _subscription = null;
    _loudness.value = 0;
    final samples = _loudEnough(_toSamples(_sound.takeBytes()));
    final recording = await _recordings.save(WaveFile.encode(samples));
    final heard = await _hear(samples, expected);
    return PronunciationAttempt(
      recording: recording,
      report: heard == null
          ? null
          : PronunciationReport([
              for (var index = 0; index < expected.length; index += 1)
                SyllableScore(expected: expected[index], heard: heard[index]),
            ]),
    );
  }

  @override
  Future<void> cancel() async {
    if (_subscription == null) {
      return;
    }
    await _recorder.stop();
    await _subscription?.cancel();
    _subscription = null;
    _loudness.value = 0;
  }

  Future<List<Syllable?>?> _hear(
    Float32List samples,
    List<Syllable> expected,
  ) async {
    if (_levelOf(samples) == 0) {
      return null;
    }
    final modelFolder = await _unpackModel();
    return Isolate.run(() {
      return SpeechListener(modelFolder: modelFolder).hear(samples, expected);
    });
  }

  Future<String> _unpackModel() async {
    final target = Directory(path.join(folder.path, 'speech'));
    await target.create(recursive: true);
    for (final name in SpeechListener.modelFiles) {
      final data = await assets.load('$_modelAssets/$name');
      final file = File(path.join(target.path, name));
      if (await file.exists() && await file.length() == data.lengthInBytes) {
        continue;
      }
      final bytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
      await file.writeAsBytes(bytes, flush: true);
    }
    return target.path;
  }

  static Float32List _toSamples(Uint8List bytes) {
    final data = ByteData.sublistView(bytes);
    final samples = Float32List(bytes.length ~/ 2);
    for (var index = 0; index < samples.length; index += 1) {
      samples[index] = data.getInt16(index * 2, Endian.little) / 32768;
    }
    return samples;
  }

  static double _levelOf(Float32List samples) {
    if (samples.isEmpty) {
      return 0;
    }
    var sum = 0.0;
    for (final sample in samples) {
      sum += sample * sample;
    }
    return sqrt(sum / samples.length);
  }

  static Float32List _loudEnough(Float32List samples) {
    var peak = 0.0;
    for (final sample in samples) {
      peak = max(peak, sample.abs());
    }
    if (peak == 0) {
      return samples;
    }
    final gain = _targetPeak / peak;
    return Float32List.fromList([for (final sample in samples) sample * gain]);
  }
}

class WaveFile {
  const WaveFile._();

  static const int _headerSize = 44;

  static Uint8List encode(Float32List samples) {
    const rate = SpeechListener.sampleRate;
    final size = samples.length * 2;
    final data = ByteData(_headerSize + size);
    _writeText(data, 0, 'RIFF');
    data.setUint32(4, _headerSize - 8 + size, Endian.little);
    _writeText(data, 8, 'WAVEfmt ');
    data.setUint32(16, 16, Endian.little);
    data.setUint16(20, 1, Endian.little);
    data.setUint16(22, 1, Endian.little);
    data.setUint32(24, rate, Endian.little);
    data.setUint32(28, rate * 2, Endian.little);
    data.setUint16(32, 2, Endian.little);
    data.setUint16(34, 16, Endian.little);
    _writeText(data, 36, 'data');
    data.setUint32(40, size, Endian.little);
    for (var index = 0; index < samples.length; index += 1) {
      final value = (samples[index].clamp(-1, 1) * 32767).round();
      data.setInt16(_headerSize + index * 2, value, Endian.little);
    }
    return data.buffer.asUint8List();
  }

  static void _writeText(ByteData data, int offset, String text) {
    for (var index = 0; index < text.length; index += 1) {
      data.setUint8(offset + index, text.codeUnitAt(index));
    }
  }
}

class _SilenceWatch {
  _SilenceWatch({
    required this.speechLevel,
    required this.pause,
    required this.limit,
    required this.onSilence,
  });

  final double speechLevel;
  final Duration pause;
  final Duration limit;
  final VoidCallback onSilence;

  double _total = 0;
  double _quiet = 0;
  bool _spoke = false;
  bool _reported = false;

  void add(double level, int sampleCount) {
    final milliseconds = sampleCount * 1000 / SpeechListener.sampleRate;
    _total += milliseconds;
    if (level >= speechLevel) {
      _spoke = true;
      _quiet = 0;
    } else {
      _quiet += milliseconds;
    }
    final paused = _spoke && _quiet >= pause.inMilliseconds;
    if (!_reported && (paused || _total >= limit.inMilliseconds)) {
      _reported = true;
      onSilence();
    }
  }
}
