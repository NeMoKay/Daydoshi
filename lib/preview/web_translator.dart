import 'dart:js_interop';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:web/web.dart' as web;

import '../app/services.dart';
import '../domain/translation/sequence_search.dart';
import '../domain/translation/text_translation.dart';
import '../domain/translation/token_dictionary.dart';

extension type _Module(JSObject _) implements JSObject {
  external _Environment get env;

  @JS('InferenceSession')
  external _SessionMaker get sessions;

  @JS('Tensor')
  external JSFunction get tensor;
}

extension type _Environment(JSObject _) implements JSObject {
  external _WasmSettings get wasm;
}

extension type _WasmSettings(JSObject _) implements JSObject {
  external set wasmPaths(String value);

  external set proxy(bool value);

  external set numThreads(int value);
}

extension type _SessionMaker(JSObject _) implements JSObject {
  external JSPromise<_Session> create(JSUint8Array model);
}

extension type _Session(JSObject _) implements JSObject {
  external JSPromise<_Answers> run(JSObject inputs);
}

extension type _Answers(JSObject _) implements JSObject {
  @JS('last_hidden_state')
  external _Tensor get meaning;

  external _Tensor get logits;
}

extension type _Tensor(JSObject _) implements JSObject {
  external JSFloat32Array get data;
}

@JS('BigInt64Array')
extension type _LongArray._(JSObject _) implements JSObject {
  external factory _LongArray(JSArrayBuffer buffer);
}

@JS('Reflect.construct')
external JSObject _construct(JSFunction maker, JSArray<JSAny?> arguments);

@JS('Object.fromEntries')
external JSObject _object(JSArray<JSArray<JSAny?>> entries);

class WebTranslator implements Translator {
  WebTranslator({required this.assets});

  static const String _library = 'ort/';
  static const String _folder = 'assets/translation';

  final AssetBundle assets;
  late final Future<TextTranslation?> _translation = _open();

  @override
  Future<String?> translate(String chinese) async {
    final translation = await _translation;
    return translation?.translate(chinese);
  }

  Future<TextTranslation?> _open() async {
    try {
      final folder = Uri.parse(web.document.baseURI).resolve(_library);
      final address = '${folder.resolve('ort.wasm.min.mjs')}';
      final module = _Module(await importModule(address.toJS).toDart);
      module.env.wasm
        ..wasmPaths = '$folder'
        ..numThreads = 1
        ..proxy = true;
      return TextTranslation(
        toEnglish: await _load(module, 'zh_en'),
        toRussian: await _load(module, 'en_ru'),
      );
    } catch (error) {
      debugPrint('Переводчик не запустился: $error');
      return null;
    }
  }

  Future<LanguagePair> _load(_Module module, String pair) async {
    return LanguagePair(
      tokens: TokenDictionary(
        await assets.loadString('$_folder/$pair/tokens.txt'),
      ),
      model: _WebModel(
        module: module,
        encoder: await _session(module, '$_folder/$pair/encoder.onnx'),
        decoder: await _session(module, '$_folder/$pair/decoder.onnx'),
      ),
    );
  }

  Future<_Session> _session(_Module module, String asset) async {
    final data = await assets.load(asset);
    final bytes = data.buffer.asUint8List(
      data.offsetInBytes,
      data.lengthInBytes,
    );
    return module.sessions.create(bytes.toJS).toDart;
  }
}

class _WebModel implements SequenceModel {
  _WebModel({
    required this.module,
    required this.encoder,
    required this.decoder,
  });

  static const int _width = 512;

  final _Module module;
  final _Session encoder;
  final _Session decoder;
  Float32List _meaning = Float32List(0);
  int _length = 0;

  @override
  Future<void> read(List<int> source) async {
    _length = source.length;
    final answers = await encoder
        .run(
          _inputs({
            'input_ids': _whole(source, [1, _length]),
            'attention_mask': _whole(_ones(_length), [1, _length]),
          }),
        )
        .toDart;
    _meaning = Float32List.fromList(answers.meaning.data.toDart);
  }

  @override
  Future<List<Float32List>> predict(List<List<int>> beginnings) async {
    final count = beginnings.length;
    final length = beginnings.first.length;
    final meaning = Float32List(count * _meaning.length);
    for (var index = 0; index < count; index += 1) {
      meaning.setAll(index * _meaning.length, _meaning);
    }
    final answers = await decoder
        .run(
          _inputs({
            'input_ids': _whole(
              [for (final tokens in beginnings) ...tokens],
              [count, length],
            ),
            'encoder_attention_mask': _whole(_ones(count * _length), [
              count,
              _length,
            ]),
            'encoder_hidden_states': _tensor('float32', meaning.toJS, [
              count,
              _length,
              _width,
            ]),
          }),
        )
        .toDart;
    final scores = answers.logits.data.toDart;
    final vocabulary = scores.length ~/ (count * length);
    return [
      for (var index = 0; index < count; index += 1)
        scores.sublist(
          ((index + 1) * length - 1) * vocabulary,
          (index + 1) * length * vocabulary,
        ),
    ];
  }

  JSObject _inputs(Map<String, JSObject> tensors) {
    return _object(
      [
        for (final entry in tensors.entries)
          <JSAny?>[entry.key.toJS, entry.value].toJS,
      ].toJS,
    );
  }

  JSObject _whole(List<int> values, List<int> shape) {
    final halves = Uint32List(values.length * 2);
    for (var index = 0; index < values.length; index += 1) {
      halves[index * 2] = values[index];
    }
    return _tensor('int64', _LongArray(halves.buffer.toJS), shape);
  }

  JSObject _tensor(String type, JSObject data, List<int> shape) {
    final sizes = [for (final size in shape) size.toJS].toJS;
    return _construct(module.tensor, <JSAny?>[type.toJS, data, sizes].toJS);
  }

  static List<int> _ones(int count) {
    return List.filled(count, 1);
  }
}
