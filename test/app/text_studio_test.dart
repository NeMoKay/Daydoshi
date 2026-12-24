import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shilao/domain/analysis/study_prompts.dart';
import 'package:shilao/domain/word.dart';
import 'package:shilao/domain/word_list.dart';

import '../support/test_storage.dart';

void main() {
  late TestStorage storage;

  setUpAll(() async {
    storage = await TestStorage.create();
  });

  tearDownAll(() async {
    await storage.dispose();
  });

  test('у каждого готового списка есть своя история и ещё несколько', () {
    final controller = storage.controller;
    for (final level in [1, 2, 3, 4]) {
      for (final list in controller.topicLists(level)) {
        final texts = controller.texts.textsFor(list);
        expect(texts.length, greaterThan(3), reason: list.id);
        expect(texts.first.listWords, greaterThan(0), reason: list.id);
        expect(texts.first.sentences.length, greaterThan(4));
      }
    }
  });

  test('у предложений истории есть перевод, пиньинь и озвучка', () {
    final list = storage.controller.topicLists(1).first;
    for (final sentence
        in storage.controller.texts.textsFor(list).first.sentences) {
      expect(sentence.translation, matches('[а-яё]'));
      expect(sentence.pinyin, matches('[a-zāáǎà]'));
      expect(File(sentence.audio!).existsSync(), isTrue);
    }
  });

  test('озвучены все предложения всех историй', () {
    for (final story in storage.storage.content.loadStories()) {
      for (var number = 1; number <= story.lines.length; number += 1) {
        final path = 'assets/audio/stories/${story.id}_$number.m4a';
        expect(File(path).existsSync(), isTrue, reason: path);
      }
    }
  });

  test('свой список получает истории своего уровня', () {
    final controller = storage.controller;
    final list = WordList(
      id: 'own',
      title: 'Свой',
      level: Word.ownLevel,
      words: controller.levelList(2).words.take(20).toList(),
    );
    final texts = controller.texts.textsFor(list);
    expect(texts.length, greaterThan(3));
    expect(texts.first.listWords, greaterThanOrEqualTo(texts[1].listWords));
  });

  test('запросы для нейросети содержат слова и номер предложения', () {
    final list = storage.controller.topicLists(1).first;
    final prompt = StudyPrompts.story(list);
    expect(prompt, contains(list.words.first.hanzi));
    final sentences = storage.controller.texts.textsFor(list).first.sentences;
    final question = StudyPrompts.explanation(sentences[2], sentences);
    expect(question, contains('№3'));
    expect(question, contains(sentences[2].chinese));
    expect(question, contains(sentences.last.chinese));
  });
}
