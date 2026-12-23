import 'dart:io';
import 'dart:isolate';

import 'package:daydoshi/domain/syllable.dart';
import 'package:daydoshi/platform/speech_listener.dart';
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
    final folder = await Directory.systemTemp.createTemp('Дейдоши ');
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
    expect(heard?.map((syllable) => syllable.text).toList(), ['lǎo', 'shī']);

    final wrong = Syllable.split('lǎoshì', count: 2);
    final corrected = await Isolate.run(() {
      return SpeechListener(modelFolder: modelFolder).hear(voice, wrong);
    });
    expect(corrected?.last.tone, 1);
    await folder.delete(recursive: true);
  });
}
