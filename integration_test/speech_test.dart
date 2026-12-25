import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';

import 'package:shilao/domain/syllable.dart';
import 'package:shilao/platform/neural_translator.dart';
import 'package:shilao/platform/speech_listener.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as path;

import '../test/support/voice_sample.dart';

const String sampleAsset = 'assets/speech/sample.wav';

Future<Uint8List> loadBytes(String asset) async {
  final data = await rootBundle.load(asset);
  return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('произношение проверяется, даже если в пути русские буквы', (
    tester,
  ) async {
    final folder = await Directory.systemTemp.createTemp('Шилао ');
    for (final name in SpeechListener.modelFiles) {
      final file = File(path.join(folder.path, name));
      await file.writeAsBytes(await loadBytes('assets/speech/$name'));
    }
    final voice = readVoice(await loadBytes(sampleAsset));
    final expected = Syllable.split('lǎoshī', count: 2);
    final modelFolder = folder.path;
    final heard = await Isolate.run(() {
      return SpeechListener(modelFolder: modelFolder).hear(voice, expected);
    });
    expect(heard?.map((syllable) => syllable?.text).toList(), ['lǎo', 'shī']);

    final wrong = Syllable.split('lǎoshì', count: 2);
    final corrected = await Isolate.run(() {
      return SpeechListener(modelFolder: modelFolder).hear(voice, wrong);
    });
    expect(corrected?.last?.tone, 1);

    final phrase = Syllable.split('lǎoshī nǐ hǎo ma', count: 5);
    final part = await Isolate.run(() {
      return SpeechListener(modelFolder: modelFolder).hear(voice, phrase);
    });
    expect(part?.map((syllable) => syllable?.text).toList(), [
      'lǎo',
      'shī',
      null,
      null,
      null,
    ]);
    await folder.delete(recursive: true);
  });
  testWidgets('вставленный текст переводится внутри собранной программы', (
    tester,
  ) async {
    final translator = NeuralTranslator(assets: rootBundle);
    final watch = Stopwatch()..start();
    for (final entry in {
      '我的猫会说法语，但是它只会说“喵”！': 'он говорит только «мяу',
      '他比我大两岁，可是没有我高。': 'старше меня',
      '你吃饭了吗？': 'поел',
      '我把钥匙忘在家里了。': 'ключи',
    }.entries) {
      final translation = await translator.translate(entry.key);
      debugPrint('${watch.elapsedMilliseconds} мс: $translation');
      expect(translation, contains(entry.value));
    }
    await translator.close();
  }, skip: Platform.isMacOS && Abi.current() != Abi.macosArm64);
}
