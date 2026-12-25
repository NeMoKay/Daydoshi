import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../app/study_controller.dart';
import '../../documents/worksheet.dart';
import '../../domain/syllable.dart';
import '../../domain/word.dart';
import '../../domain/word_import.dart';
import '../../domain/word_list.dart';
import '../plural.dart';
import '../services_scope.dart';
import '../study_scope.dart';
import '../theme/app_theme_data.dart';
import 'dialogs.dart';
import 'tip_rows.dart';

Future<WordList?> createOwnList(BuildContext context) async {
  final controller = StudyScope.of(context);
  final title = await askText(
    context,
    title: 'Новый список',
    hint: 'Название, например «Море и корабли»',
    action: 'Создать',
  );
  if (title == null) {
    return null;
  }
  return controller.createList(title);
}

Future<void> addWordToList(BuildContext context, Word word) async {
  final controller = StudyScope.of(context);
  const newList = '';
  final chosen = await chooseOption<String>(
    context,
    title: '${word.hanzi}: в какой список?',
    options: {
      for (final list in controller.ownLists) list.id: list.title,
      newList: 'Создать новый список',
    },
  );
  if (chosen == null || !context.mounted) {
    return;
  }
  final list = chosen == newList
      ? await createOwnList(context)
      : controller.findList(chosen);
  if (list == null) {
    return;
  }
  final known = list.contains(word);
  controller.addToList(list, [word]);
  if (context.mounted) {
    showNote(
      context,
      known
          ? '${word.hanzi} уже есть в списке «${list.title}»'
          : '${word.hanzi} добавлено в список «${list.title}»',
    );
  }
}

Future<void> importIntoList(BuildContext context, WordList list) async {
  final result = await showDialog<ImportResult>(
    context: context,
    builder: (context) {
      return const _ImportDialog();
    },
  );
  if (result == null || !context.mounted) {
    return;
  }
  final fresh = result.words.where((word) {
    return !list.contains(word);
  }).length;
  StudyScope.of(context).addToList(list, result.words);
  final added = fresh == 0
      ? 'Эти слова уже есть в списке.'
      : 'Добавлено: ${wordsCount(fresh)}.';
  showNote(
    context,
    result.unknown.isEmpty
        ? added
        : '$added Не нашлось в словаре: '
              '${result.unknown.take(_shownUnknown).join(', ')}',
  );
}

const int _shownUnknown = 6;

Future<void> _showSources(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (context) {
      return SoftDialog(
        title: 'Откуда взять слова',
        width: 520,
        children: [
          const TipRows(
            nameWidth: 76,
            tips: {
              'Anki':
                  'Файл → Экспортировать, формат: обычный текст (.txt). '
                  'Готовый файл открой здесь кнопкой «Взять слова из файла».',
              'Quizlet':
                  'В модуле открой меню с тремя точками → Экспортировать, '
                  'скопируй текст и вставь его в поле.',
              'Pleco':
                  'Import / Export → Export Cards, формат: текстовый файл. '
                  'Его тоже можно открыть кнопкой.',
              'Таблица':
                  'Скопируй столбцы из Excel или Google Таблиц и вставь '
                  'в поле. Порядок столбцов не важен.',
            },
          ),
          DialogButton(
            label: 'Понятно',
            primary: true,
            onPressed: () {
              Navigator.of(context).pop();
            },
          ),
        ],
      );
    },
  );
}

class _ImportDialog extends StatefulWidget {
  const _ImportDialog();

  @override
  State<_ImportDialog> createState() {
    return _ImportDialogState();
  }
}

class _ImportDialogState extends State<_ImportDialog> {
  final TextEditingController _text = TextEditingController();
  String _read = '';
  bool _emptyFile = false;
  ImportResult _result = const ImportResult(words: [], unknown: []);

  @override
  void initState() {
    super.initState();
    _text.addListener(_readAgain);
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _readAgain() {
    if (_text.text == _read) {
      return;
    }
    setState(() {
      _read = _text.text;
      _emptyFile = false;
      _result = StudyScope.of(context).readWords(_read);
    });
  }

  Future<void> _openFile() async {
    final text = await ServicesScope.of(context).files.openText(
      description: 'Текст со словами',
      extensions: const ['txt', 'csv', 'tsv'],
    );
    if (text == null || !mounted) {
      return;
    }
    final lines = WordImport.parse(text);
    if (lines.isEmpty) {
      setState(() {
        _emptyFile = true;
      });
      return;
    }
    _text.text = lines.join('\n');
  }

  String get _found {
    if (_emptyFile) {
      return 'В этом файле нет китайских слов.';
    }
    final found = 'Найдено: ${wordsCount(_result.words.length)}';
    if (_result.unknown.isEmpty) {
      return found;
    }
    final unknown = _result.unknown.take(_shownUnknown).join(', ');
    return '$found. Нет в словаре: $unknown';
  }

  @override
  Widget build(BuildContext context) {
    return SoftDialog(
      title: 'Добавить слова',
      width: 520,
      children: [
        Text(
          'Вставь слова, каждое с новой строки, или текст из Anki, Quizlet '
          'и Pleco. Пиньинь и перевод найдутся сами.',
          textAlign: TextAlign.center,
          style: AppText.muted(context),
        ),
        const SizedBox(height: 14),
        SoftTextField(
          controller: _text,
          hint: '海盗\n船长 chuánzhǎng капитан\n宝藏 — сокровище',
          lines: 6,
          autofocus: true,
        ),
        const SizedBox(height: 10),
        Text(
          _found,
          textAlign: TextAlign.center,
          style: AppText.muted(context),
        ),
        DialogButton(
          label: 'Добавить',
          primary: true,
          onPressed: _result.words.isEmpty
              ? null
              : () {
                  Navigator.of(context).pop(_result);
                },
        ),
        Row(
          children: [
            Expanded(
              child: DialogButton(
                label: 'Взять слова из файла',
                onPressed: _openFile,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DialogButton(
                label: 'Как их выгрузить',
                onPressed: () {
                  _showSources(context);
                },
              ),
            ),
          ],
        ),
        DialogButton(
          label: 'Отменить',
          onPressed: () {
            Navigator.of(context).pop();
          },
        ),
      ],
    );
  }
}

Future<void> saveWorksheet(BuildContext context, WordList list) async {
  final controller = StudyScope.of(context);
  final files = ServicesScope.of(context).files;
  final rows = await chooseOption<int>(
    context,
    title: 'Прописи: строк на слово',
    options: {for (final count in Worksheet.rowOptions) count: '$count'},
    selected: 2,
  );
  if (rows == null) {
    return;
  }
  final words = [
    for (final word in list.words)
      if (controller.strokesOf(word).isNotEmpty)
        WorksheetWord(
          readings: _readingsOf(word),
          gloss: word.gloss,
          characters: controller.strokesOf(word),
        ),
  ];
  final bytes = await Worksheet(
    title: list.title,
    words: words,
    rowsPerWord: rows,
    textFont: await rootBundle.load('assets/fonts/ShilaoSans-Regular.ttf'),
  ).build();
  final saved = await files.save(
    SavedFile(
      name: 'Прописи — ${list.title}',
      extension: 'pdf',
      description: 'Документ PDF',
      bytes: bytes,
    ),
  );
  if (saved && context.mounted) {
    showNote(context, 'Прописи сохранены');
  }
}

List<String> _readingsOf(Word word) {
  final count = word.characters.length;
  final syllables = Syllable.split(word.pinyin, count: count);
  if (syllables.length > count) {
    return [word.pinyin];
  }
  return [for (final syllable in syllables) syllable.text];
}
