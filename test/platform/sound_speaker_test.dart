import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shilao/platform/sound_speaker.dart';

const String recording = '/tmp/голос.wav';

class FakePlayer {
  FakePlayer(this._messenger) {
    _messenger.setMockMethodCallHandler(_global, (call) async {
      return null;
    });
    _messenger.setMockMethodCallHandler(_methods, _answer);
  }

  static const MethodChannel _global = MethodChannel(
    'xyz.luan/audioplayers.global',
  );
  static const MethodChannel _methods = MethodChannel('xyz.luan/audioplayers');

  final TestDefaultBinaryMessenger _messenger;
  MockStreamHandlerEventSink? _events;

  Future<Object?> _answer(MethodCall call) async {
    final arguments = call.arguments as Map<Object?, Object?>;
    switch (call.method) {
      case 'create':
        _messenger.setMockStreamHandler(
          EventChannel('xyz.luan/audioplayers/events/${arguments['playerId']}'),
          MockStreamHandler.inline(
            onListen: (arguments, events) {
              _events = events;
            },
          ),
        );
      case 'setSourceUrl':
        _events!.success({'event': 'audio.onPrepared', 'value': true});
    }
    return null;
  }

  void complete() {
    _events!.success({'event': 'audio.onComplete'});
  }

  void breakDown() {
    _events!.error(code: '3', message: 'MediaEngine error');
  }
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  late FakePlayer player;
  late SoundSpeaker speaker;

  setUp(() {
    player = FakePlayer(binding.defaultBinaryMessenger);
    speaker = SoundSpeaker();
  });

  test('после конца записи звук считается доигранным', () async {
    final finished = speaker.playFile(recording);
    await pumpEventQueue();
    expect(speaker.playing.value, recording);
    player.complete();
    expect(await finished, isTrue);
    expect(speaker.playing.value, isNull);
  });

  test('ошибка посреди записи не оставляет кнопку звука включённой', () async {
    final finished = speaker.playFile(recording);
    await pumpEventQueue();
    expect(speaker.playing.value, recording);
    player.breakDown();
    expect(await finished, isFalse);
    expect(speaker.playing.value, isNull);
  });
}
