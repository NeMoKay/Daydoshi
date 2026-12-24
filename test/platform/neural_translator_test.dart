import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shilao/platform/neural_translator.dart';

class FolderAssets extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    return ByteData.sublistView(await File(key).readAsBytes());
  }
}

void main() {
  test('предложения переводятся целиком', () async {
    final translator = NeuralTranslator(assets: FolderAssets());
    final cat = await translator.translate('我的猫会说法语，但是它只会说“喵”！');
    final hunger = await translator.translate('你吃饭了吗？');
    final morning = await translator.translate('我每天早上七点起床，然后去跑步。');
    await translator.close();
    expect(morning, contains('утра'));
    expect(morning, isNot(matches(r'\. [а-я]')));
    expect(cat, contains('говорит по-французски'));
    expect(cat, contains('он говорит только «мяу'));
    expect(hunger, contains('поел'));
  }, skip: !Platform.isMacOS);
}
