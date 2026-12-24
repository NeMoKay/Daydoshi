import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shilao/app/study_controller.dart';
import 'package:shilao/app/services.dart';
import 'package:shilao/domain/analysis/study_prompts.dart';
import 'package:shilao/domain/story.dart';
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
    for (final level in StudyController.levels) {
      for (final list in controller.topicLists(level)) {
        final texts = controller.texts.textsFor(list);
        expect(texts.length, greaterThan(3), reason: list.id);
        expect(texts.first.listWords, greaterThan(0), reason: list.id);
        expect(texts.first.sentences.length, greaterThan(4));
      }
    }
  });

  test('у коллекций свои истории, и каждая новая отличается', () {
    final controller = storage.controller;
    for (final collection in controller.collections) {
      final list = collection.everything;
      var text = controller.openStory(list);
      final codes = {text.code};
      for (var number = 0; number < 20; number += 1) {
        storage.clock.advance(const Duration(minutes: 1));
        text = controller.writeStory(list, after: text);
        expect(codes.add(text.code), isTrue, reason: text.code);
        expect(text.listWords, greaterThan(2));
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
    final expected = {
      for (final story in storage.storage.content.loadStories())
        for (final line in story.allLines) SpeechAssets.storyLine(line),
    };
    final recorded = {
      for (final file in Directory('assets/audio/stories').listSync())
        'assets/audio/stories/${file.uri.pathSegments.last}',
    };
    expect(recorded, expected);
  });

  test('новая история каждый раз другая и целиком с переводом', () {
    final controller = storage.controller;
    for (final level in StudyController.levels) {
      final list = controller.topicLists(level).last;
      var text = controller.openStory(list);
      final codes = {text.code};
      for (var number = 0; number < 30; number += 1) {
        storage.clock.advance(const Duration(minutes: 1));
        text = controller.writeStory(list, after: text);
        expect(codes.add(text.code), isTrue, reason: text.code);
        expect(text.listWords, greaterThan(0));
        for (final sentence in text.sentences) {
          expect(sentence.translation, matches('[а-яё]'));
        }
      }
      expect(controller.openStory(list).code, text.code);
    }
  });

  test('варианты истории встают на свои места', () {
    for (final story in storage.storage.content.loadStories()) {
      final variants = [
        for (final options in story.choices.values) options.last,
      ];
      final version = StoryVersion(story, variants.reversed.toList());
      final replaced = variants.fold(0, (count, variant) {
        return count + variant.lastLine - variant.firstLine + 1;
      });
      final added = variants.fold(0, (count, variant) {
        return count + variant.lines.length;
      });
      expect(version.lines.length, story.lines.length - replaced + added);
      expect(StoryVersion.parse(version.code, [story])!.code, version.code);
    }
  });

  test('знакомое предложение получает готовый перевод и озвучку', () {
    final texts = storage.controller.texts;
    final known = texts.readPasted('我家有五个人！').single;
    expect(known.translation, isNotEmpty);
    expect(File(known.audio!).existsSync(), isTrue);
    final strange = texts.readPasted('我的猫会说法语。').single;
    expect(strange.translation, isEmpty);
    expect(strange.audio, isNull);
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
