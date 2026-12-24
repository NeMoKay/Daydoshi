import 'dart:async';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../app/services.dart';
import '../domain/translation/text_translation.dart';
import '../domain/translation/token_dictionary.dart';
import 'onnx_runtime.dart';

class _ModelFiles {
  const _ModelFiles({
    required this.encoder,
    required this.decoder,
    required this.tokens,
  });

  final TransferableTypedData encoder;
  final TransferableTypedData decoder;
  final String tokens;
}

class _Startup {
  const _Startup({
    required this.answers,
    required this.toEnglish,
    required this.toRussian,
  });

  final SendPort answers;
  final _ModelFiles toEnglish;
  final _ModelFiles toRussian;
}

class NeuralTranslator implements Translator {
  NeuralTranslator({required this.assets, this.rest = _defaultRest});

  static const Duration _defaultRest = Duration(minutes: 3);
  static const String _folder = 'assets/translation';

  final AssetBundle assets;
  final Duration rest;
  Future<_Worker?>? _worker;
  Timer? _timer;
  int _active = 0;
  bool _broken = false;

  @override
  Future<String?> translate(String chinese) async {
    if (_broken) {
      return null;
    }
    _timer?.cancel();
    _active += 1;
    try {
      final worker = await _opened();
      return await worker?.ask(chinese);
    } on OnnxException catch (error) {
      debugPrint('Предложение не перевелось: $error');
      _worker = null;
      return null;
    } finally {
      _active -= 1;
      if (_active == 0) {
        _timer = Timer(rest, close);
      }
    }
  }

  Future<void> close() async {
    _timer?.cancel();
    final worker = _worker;
    _worker = null;
    (await worker)?.stop();
  }

  Future<_Worker?> _opened() async {
    final worker = await (_worker ??= _start());
    _broken = worker == null;
    return worker;
  }

  Future<_Worker?> _start() async {
    try {
      final toEnglish = await _load('zh_en');
      final toRussian = await _load('en_ru');
      return await _Worker.start(toEnglish, toRussian);
    } catch (error) {
      debugPrint('Переводчик не запустился: $error');
      return null;
    }
  }

  Future<_ModelFiles> _load(String pair) async {
    return _ModelFiles(
      encoder: await _bytes('$_folder/$pair/encoder.onnx'),
      decoder: await _bytes('$_folder/$pair/decoder.onnx'),
      tokens: await assets.loadString('$_folder/$pair/tokens.txt'),
    );
  }

  Future<TransferableTypedData> _bytes(String asset) async {
    return TransferableTypedData.fromList([await assets.load(asset)]);
  }
}

class _Worker {
  _Worker._(this._answers);

  final ReceivePort _answers;
  final Completer<SendPort> _questions = Completer();
  final Map<int, Completer<String>> _waiting = {};
  int _last = 0;

  static Future<_Worker> start(
    _ModelFiles toEnglish,
    _ModelFiles toRussian,
  ) async {
    final answers = ReceivePort();
    await Isolate.spawn(
      _work,
      _Startup(
        answers: answers.sendPort,
        toEnglish: toEnglish,
        toRussian: toRussian,
      ),
      onError: answers.sendPort,
      debugName: 'translator',
    );
    final worker = _Worker._(answers);
    answers.listen(worker._receive);
    await worker._questions.future;
    return worker;
  }

  Future<String> ask(String text) async {
    final questions = await _questions.future;
    _last += 1;
    final answer = _waiting[_last] = Completer<String>();
    questions.send((_last, text));
    return answer.future;
  }

  Future<void> stop() async {
    final questions = await _questions.future;
    questions.send(null);
    _answers.close();
  }

  void _receive(dynamic message) {
    switch (message) {
      case final SendPort questions:
        _questions.complete(questions);
      case (final int number, final String text):
        _waiting.remove(number)?.complete(text);
      default:
        _fail(message is List ? '${message.first}' : '$message');
    }
  }

  void _fail(String reason) {
    final error = OnnxException(reason);
    if (!_questions.isCompleted) {
      _questions.completeError(error);
    }
    for (final answer in _waiting.values) {
      answer.completeError(error);
    }
    _waiting.clear();
  }

  static Future<void> _work(_Startup startup) async {
    final runtime = OnnxRuntime.open();
    final sessions = <OnnxSession>[];
    final translation = TextTranslation(
      toEnglish: _open(runtime, startup.toEnglish, sessions),
      toRussian: _open(runtime, startup.toRussian, sessions),
    );
    final questions = ReceivePort();
    startup.answers.send(questions.sendPort);
    await for (final question in questions) {
      if (question case (final int number, final String text)) {
        startup.answers.send((number, await translation.translate(text)));
        continue;
      }
      questions.close();
    }
    for (final session in sessions) {
      session.close();
    }
  }

  static LanguagePair _open(
    OnnxRuntime runtime,
    _ModelFiles files,
    List<OnnxSession> sessions,
  ) {
    final tokens = TokenDictionary(files.tokens);
    final encoder = runtime.openSession(_unpack(files.encoder));
    final decoder = runtime.openSession(_unpack(files.decoder));
    sessions.addAll([encoder, decoder]);
    return LanguagePair(
      tokens: tokens,
      model: OnnxSequenceModel(
        encoder: encoder,
        decoder: decoder,
        vocabulary: tokens.start + 1,
      ),
    );
  }

  static Uint8List _unpack(TransferableTypedData data) {
    return data.materialize().asUint8List();
  }
}
