import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shilao/domain/translation/sequence_search.dart';
import 'package:shilao/domain/translation/text_translation.dart';
import 'package:shilao/domain/translation/token_dictionary.dart';

const List<String> tokens = [
  '</s>\t0',
  '<unk>\t0',
  '▁\t-3',
  '▁я\t-2',
  '▁пью\t-2',
  '▁чай\t-2',
  'ч\t-5',
  'ай\t-5',
  '!\t-2',
  '"\t-2',
  '<pad>\t0',
];

class ScriptedModel implements SequenceModel {
  ScriptedModel(this.answer);

  final List<int> answer;
  List<int> heard = [];

  @override
  Future<void> read(List<int> source) async {
    heard = source;
  }

  @override
  Future<List<Float32List>> predict(List<List<int>> beginnings) async {
    return [
      for (final beginning in beginnings)
        _scoresAfter(beginning.skip(1).toList()),
    ];
  }

  Float32List _scoresAfter(List<int> written) {
    final scores = Float32List(tokens.length);
    final follows = Iterable.generate(min(written.length, answer.length))
        .every((index) {
          return written[index] == answer[index];
        });
    final next = follows && written.length < answer.length
        ? answer[written.length]
        : TokenDictionary.end;
    scores[next] = 9;
    return scores;
  }
}

void main() {
  final dictionary = TokenDictionary(tokens.join('\n'));

  LanguagePair pair(ScriptedModel model) {
    return LanguagePair(model: model, tokens: dictionary);
  }

  test('текст делится на самые вероятные куски', () {
    expect(dictionary.encode('я пью чай'), [3, 4, 5, 0]);
    expect(dictionary.encode('чай！'), [5, 8, 0]);
    expect(dictionary.encode('я щщ'), [3, 2, 1, 0]);
    expect(dictionary.decode([10, 3, 4, 5, 8, 0]), 'я пью чай!');
  });

  test('перевод идёт в два шага и начинается с большой буквы', () async {
    final toEnglish = ScriptedModel([3, 4, 5, 8]);
    final toRussian = ScriptedModel([3, 4, 9, 5, 9]);
    final translation = TextTranslation(
      toEnglish: pair(toEnglish),
      toRussian: pair(toRussian),
    );
    expect(await translation.translate('чай'), 'Я пью« чай»');
    expect(toEnglish.heard, [5, 0]);
    expect(toRussian.heard, [3, 4, 5, 8, 0]);
  });

  test('лишняя кавычка убирается', () async {
    final translation = TextTranslation(
      toEnglish: pair(ScriptedModel([5])),
      toRussian: pair(ScriptedModel([3, 9, 5])),
    );
    expect(await translation.translate('чай'), 'Я чай');
  });
}
