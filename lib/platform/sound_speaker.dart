import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import '../app/services.dart';

class SoundSpeaker implements Speaker {
  SoundSpeaker() {
    _player.onPlayerComplete.listen(
      (event) {
        _finish(completed: true);
      },
      onError: (Object error) {
        debugPrint('Ошибка звука: $error');
        _finish(completed: false);
      },
    );
  }

  static const String _assetRoot = 'assets/';

  final AudioPlayer _player = AudioPlayer();
  final ValueNotifier<String?> _playing = ValueNotifier(null);
  Completer<bool>? _finished;
  double _playerRate = 1;

  @override
  double rate = 1;

  @override
  ValueListenable<String?> get playing {
    return _playing;
  }

  @override
  Future<bool> play(String asset, {double? rate}) {
    return _start(
      asset,
      AssetSource(asset.substring(_assetRoot.length)),
      rate ?? this.rate,
    );
  }

  @override
  Future<bool> playFile(String path) {
    return _start(path, DeviceFileSource(path), 1);
  }

  Future<bool> _start(String name, Source source, double rate) async {
    _finish(completed: false);
    final finished = Completer<bool>();
    _finished = finished;
    _playing.value = name;
    try {
      await _player.stop();
      if (!identical(_finished, finished)) {
        return await finished.future;
      }
      await _player.play(source);
      if (rate != _playerRate) {
        _playerRate = rate;
        await _player.setPlaybackRate(rate);
      }
    } on Exception catch (error) {
      debugPrint('Не удалось проиграть $name: $error');
      if (identical(_finished, finished)) {
        _finish(completed: false);
      }
    }
    return finished.future;
  }

  void _finish({required bool completed}) {
    final finished = _finished;
    _finished = null;
    _playing.value = null;
    if (finished != null && !finished.isCompleted) {
      finished.complete(completed);
    }
  }

  @override
  Future<void> stop() async {
    _finish(completed: false);
    await _player.stop();
  }
}
