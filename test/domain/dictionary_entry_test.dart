import 'package:flutter_test/flutter_test.dart';
import 'package:shilao/domain/dictionary_entry.dart';

DictionaryEntry _entry(List<String> senses) {
  return DictionaryEntry(
    id: 1,
    simplified: '东',
    traditional: '東',
    pinyin: 'dōng',
    senses: senses,
    level: 1,
  );
}

void main() {
  test('повторённое значение показано один раз', () {
    expect(_entry(['восток', 'Восток', 'хозяин']).distinctSenses, [
      'восток',
      'хозяин',
    ]);
  });

  test('короткое значение уходит, если есть длиннее с ним внутри', () {
    expect(_entry(['дом', 'дом, семья', 'род']).distinctSenses, [
      'дом, семья',
      'род',
    ]);
  });

  test('значения с пояснением в скобках не делятся на части', () {
    const senses = ['играть (в мяч, теннис)', 'играть'];
    expect(_entry(senses).distinctSenses, senses);
  });

  test('в краткой строке не больше двух разных значений', () {
    expect(
      _entry(['путь', 'путь', 'дорога', 'способ']).summary,
      'путь; дорога',
    );
    expect(_entry(const []).summary, isEmpty);
  });
}
