import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

import '../domain/translation/sequence_search.dart';

final class _ApiBase extends Struct {
  external Pointer<NativeFunction<Pointer<Pointer<Void>> Function(Uint32)>>
  getApi;

  external Pointer<Void> getVersion;
}

@Native<Pointer<_ApiBase> Function()>(
  symbol: 'OrtGetApiBase',
  assetId: 'package:shilao/onnxruntime',
)
external Pointer<_ApiBase> _getApiBase();

typedef _Status = Pointer<Void>;
typedef _Out = Pointer<Pointer<Void>>;

class OnnxException implements Exception {
  const OnnxException(this.message);

  final String message;

  @override
  String toString() {
    return message;
  }
}

class OnnxRuntime {
  OnnxRuntime._(this._api) {
    _environment = _create((out) {
      return _function<_Status Function(Int32, Pointer<Utf8>, _Out)>(
        _createEnvironment,
      ).asFunction<_Status Function(int, Pointer<Utf8>, _Out)>()(
        _warnings,
        _name,
        out,
      );
    });
    _memory = _create((out) {
      return _function<_Status Function(Int32, Int32, _Out)>(_createMemoryInfo)
          .asFunction<_Status Function(int, int, _Out)>()(
        _deviceAllocator,
        _defaultMemory,
        out,
      );
    });
  }

  factory OnnxRuntime.open() {
    final getApi = _getApiBase().ref.getApi
        .asFunction<Pointer<Pointer<Void>> Function(int)>();
    final api = getApi(_version);
    if (api == nullptr) {
      throw const OnnxException('Не подходит версия onnxruntime');
    }
    return OnnxRuntime._(api);
  }

  static const int _version = 17;
  static const int _warnings = 3;
  static const int _deviceAllocator = 0;
  static const int _defaultMemory = 0;
  static const int _mostThreads = 4;

  static const int _getErrorMessage = 2;
  static const int _createEnvironment = 3;
  static const int _createSession = 8;
  static const int _run = 9;
  static const int _createOptions = 10;
  static const int _setThreads = 24;
  static const int _createTensor = 49;
  static const int _getTensorData = 51;
  static const int _createMemoryInfo = 69;
  static const int _releaseStatus = 93;
  static const int _releaseSession = 95;
  static const int _releaseValue = 96;
  static const int _releaseOptions = 100;

  final Pointer<Pointer<Void>> _api;
  final Pointer<Utf8> _name = 'shilao'.toNativeUtf8();
  late final Pointer<Void> _environment;
  late final Pointer<Void> _memory;

  late final _Status Function(
    Pointer<Void>,
    Pointer<Void>,
    int,
    Pointer<Int64>,
    int,
    int,
    _Out,
  )
  _makeTensor =
      _function<
            _Status Function(
              Pointer<Void>,
              Pointer<Void>,
              Size,
              Pointer<Int64>,
              Size,
              Int32,
              _Out,
            )
          >(_createTensor)
          .asFunction();

  late final _Status Function(
    Pointer<Void>,
    Pointer<Void>,
    Pointer<Pointer<Utf8>>,
    _Out,
    int,
    Pointer<Pointer<Utf8>>,
    int,
    _Out,
  )
  _runSession =
      _function<
            _Status Function(
              Pointer<Void>,
              Pointer<Void>,
              Pointer<Pointer<Utf8>>,
              _Out,
              Size,
              Pointer<Pointer<Utf8>>,
              Size,
              _Out,
            )
          >(_run)
          .asFunction();

  late final _Status Function(Pointer<Void>, _Out) _tensorData =
      _function<_Status Function(Pointer<Void>, _Out)>(_getTensorData)
          .asFunction();

  late final void Function(Pointer<Void>) _freeValue =
      _function<Void Function(Pointer<Void>)>(_releaseValue).asFunction();

  Pointer<NativeFunction<T>> _function<T extends Function>(int place) {
    return (_api + place).value.cast<NativeFunction<T>>();
  }

  void _check(_Status status) {
    if (status == nullptr) {
      return;
    }
    final describe = _function<Pointer<Utf8> Function(_Status)>(
      _getErrorMessage,
    ).asFunction<Pointer<Utf8> Function(_Status)>();
    final message = describe(status).toDartString();
    _function<Void Function(_Status)>(_releaseStatus)
        .asFunction<void Function(_Status)>()(status);
    throw OnnxException(message);
  }

  Pointer<Void> _create(_Status Function(_Out out) make) {
    final out = calloc<Pointer<Void>>();
    try {
      _check(make(out));
      return out.value;
    } finally {
      calloc.free(out);
    }
  }

  OnnxSession openSession(Uint8List model) {
    final options = _create((out) {
      return _function<_Status Function(_Out)>(_createOptions)
          .asFunction<_Status Function(_Out)>()(out);
    });
    final data = malloc<Uint8>(model.length);
    try {
      final half = Platform.numberOfProcessors ~/ 2;
      _check(
        _function<_Status Function(Pointer<Void>, Int32)>(_setThreads)
            .asFunction<_Status Function(Pointer<Void>, int)>()(
          options,
          half.clamp(1, _mostThreads),
        ),
      );
      data.asTypedList(model.length).setAll(0, model);
      final session = _create((out) {
        return _function<
              _Status Function(
                Pointer<Void>,
                Pointer<Void>,
                Size,
                Pointer<Void>,
                _Out,
              )
            >(_createSession)
            .asFunction<
              _Status Function(
                Pointer<Void>,
                Pointer<Void>,
                int,
                Pointer<Void>,
                _Out,
              )
            >()(_environment, data.cast(), model.length, options, out);
      });
      return OnnxSession._(this, session);
    } finally {
      malloc.free(data);
      _function<Void Function(Pointer<Void>)>(_releaseOptions)
          .asFunction<void Function(Pointer<Void>)>()(options);
    }
  }
}

class OnnxTensor {
  OnnxTensor.whole(this.name, List<int> values, this.shape)
    : _bytes = Int64List.fromList(values).buffer.asUint8List(),
      _type = 7;

  OnnxTensor.real(this.name, Float32List values, this.shape)
    : _bytes = values.buffer.asUint8List(
        values.offsetInBytes,
        values.lengthInBytes,
      ),
      _type = 1;

  final String name;
  final List<int> shape;
  final Uint8List _bytes;
  final int _type;
}

class OnnxSession {
  OnnxSession._(this._runtime, this._session);

  final OnnxRuntime _runtime;
  final Pointer<Void> _session;

  void close() {
    _runtime
        ._function<Void Function(Pointer<Void>)>(OnnxRuntime._releaseSession)
        .asFunction<void Function(Pointer<Void>)>()(_session);
  }

  T run<T>({
    required List<OnnxTensor> inputs,
    required String output,
    required T Function(Pointer<Float> data) read,
  }) {
    return using((arena) {
      final names = arena<Pointer<Utf8>>(inputs.length);
      final values = arena<Pointer<Void>>(inputs.length);
      final outputName = arena<Pointer<Utf8>>();
      final result = arena<Pointer<Void>>();
      outputName.value = output.toNativeUtf8(allocator: arena);
      result.value = nullptr;
      var ready = 0;
      try {
        for (var index = 0; index < inputs.length; index += 1) {
          final input = inputs[index];
          names[index] = input.name.toNativeUtf8(allocator: arena);
          final data = arena<Uint8>(input._bytes.length);
          data.asTypedList(input._bytes.length).setAll(0, input._bytes);
          final shape = arena<Int64>(input.shape.length);
          shape.asTypedList(input.shape.length).setAll(0, input.shape);
          _runtime._check(
            _runtime._makeTensor(
              _runtime._memory,
              data.cast(),
              input._bytes.length,
              shape,
              input.shape.length,
              input._type,
              values + index,
            ),
          );
          ready += 1;
        }
        _runtime._check(
          _runtime._runSession(
            _session,
            nullptr,
            names,
            values,
            inputs.length,
            outputName,
            1,
            result,
          ),
        );
        final data = arena<Pointer<Void>>();
        _runtime._check(_runtime._tensorData(result.value, data));
        return read(data.value.cast());
      } finally {
        for (var index = 0; index < ready; index += 1) {
          _runtime._freeValue(values[index]);
        }
        if (result.value != nullptr) {
          _runtime._freeValue(result.value);
        }
      }
    });
  }
}

class OnnxSequenceModel implements SequenceModel {
  OnnxSequenceModel({
    required this.encoder,
    required this.decoder,
    required this.vocabulary,
  });

  static const int _width = 512;

  final OnnxSession encoder;
  final OnnxSession decoder;
  final int vocabulary;
  Float32List _meaning = Float32List(0);
  int _length = 0;

  @override
  Future<void> read(List<int> source) async {
    _length = source.length;
    _meaning = encoder.run(
      inputs: [
        OnnxTensor.whole('input_ids', source, [1, _length]),
        OnnxTensor.whole('attention_mask', _ones(_length), [1, _length]),
      ],
      output: 'last_hidden_state',
      read: (data) {
        return Float32List.fromList(data.asTypedList(_length * _width));
      },
    );
  }

  @override
  Future<List<Float32List>> predict(List<List<int>> beginnings) async {
    final count = beginnings.length;
    final length = beginnings.first.length;
    final meaning = Float32List(count * _meaning.length);
    for (var index = 0; index < count; index += 1) {
      meaning.setAll(index * _meaning.length, _meaning);
    }
    return decoder.run(
      inputs: [
        OnnxTensor.whole(
          'input_ids',
          [for (final tokens in beginnings) ...tokens],
          [count, length],
        ),
        OnnxTensor.whole('encoder_attention_mask', _ones(count * _length), [
          count,
          _length,
        ]),
        OnnxTensor.real('encoder_hidden_states', meaning, [
          count,
          _length,
          _width,
        ]),
      ],
      output: 'logits',
      read: (data) {
        return [
          for (var index = 0; index < count; index += 1)
            Float32List.fromList(
              (data + ((index + 1) * length - 1) * vocabulary).asTypedList(
                vocabulary,
              ),
            ),
        ];
      },
    );
  }

  static List<int> _ones(int count) {
    return List.filled(count, 1);
  }
}
