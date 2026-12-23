import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../domain/progress_backup.dart';
import '../../domain/study_settings.dart';
import '../plural.dart';
import '../services_scope.dart';
import '../study_scope.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../widgets/dialogs.dart';
import '../widgets/lesson_setup.dart';
import '../widgets/pressable.dart';
import '../widgets/section_title.dart';
import '../widgets/setting_rows.dart';
import '../widgets/tone_guide.dart';
import '../widgets/theme_picker.dart';
import 'progress_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PageBody(
      children: [
        Text('Настройки', style: AppText.display(context, size: 32)),
        const SectionTitle('Оформление'),
        const _ThemeSetting(),
        const SectionTitle('Общие'),
        const _CourseSettings(),
        const SectionTitle('Что входит в урок'),
        const SettingBlock(children: [LessonModeSwitches()]),
        const SectionTitle('Обучение'),
        const _LessonSettings(),
        const SectionTitle('Мой прогресс'),
        const _ProgressSettings(),
        const SectionTitle('О приложении'),
        const _About(),
      ],
    );
  }
}

class _ThemeSetting extends StatelessWidget {
  const _ThemeSetting();

  @override
  Widget build(BuildContext context) {
    final controller = StudyScope.of(context);
    return ThemePicker(
      selected: controller.settings.theme,
      onSelect: (theme) {
        controller.changeSettings((current) {
          return current.copyWith(theme: theme);
        });
      },
    );
  }
}

class _CourseSettings extends StatelessWidget {
  const _CourseSettings();

  @override
  Widget build(BuildContext context) {
    final controller = StudyScope.of(context);
    final settings = controller.settings;
    return SettingBlock(
      children: [
        SettingChoice<int>(
          title: 'Пройденный уровень',
          description: 'Слова до этого уровня считаются известными.',
          options: const {
            0: 'Нет',
            1: 'HSK 1',
            2: 'HSK 2',
            3: 'HSK 3',
            4: 'HSK 4',
          },
          selected: settings.knownLevel,
          onSelected: (level) {
            controller.changeSettings((current) {
              return current.copyWith(knownLevel: level);
            });
          },
        ),
        SettingChoice<int>(
          title: 'Цель',
          description: 'До какого уровня брать новые слова.',
          options: const {1: 'HSK 1', 2: 'HSK 2', 3: 'HSK 3', 4: 'HSK 4'},
          selected: settings.targetLevel,
          onSelected: (level) {
            controller.changeSettings((current) {
              return current.copyWith(targetLevel: level);
            });
          },
        ),
        SettingRow(
          title: 'Новых слов в день',
          trailing: GoalStepper(
            goal: settings.dailyGoal,
            onChanged: (goal) {
              controller.changeSettings((current) {
                return current.copyWith(dailyGoal: goal);
              });
            },
          ),
        ),
      ],
    );
  }
}

class _LessonSettings extends StatelessWidget {
  const _LessonSettings();

  @override
  Widget build(BuildContext context) {
    final controller = StudyScope.of(context);
    final settings = controller.settings;
    return SettingBlock(
      children: [
        SettingChoice<WritingLevel>(
          title: 'Сложность написания',
          description:
              'Легко: сначала обводишь контур, потом пишешь по памяти.',
          options: const {
            WritingLevel.easy: 'Легко',
            WritingLevel.hard: 'Сложно',
          },
          selected: settings.writingLevel,
          onSelected: (level) {
            controller.changeSettings((current) {
              return current.copyWith(writingLevel: level);
            });
          },
        ),
        SettingChoice<StrokeRule>(
          title: 'Режим сопоставления штрихов',
          options: const {
            StrokeRule.lenient: 'Упрощённый',
            StrokeRule.strict: 'Строгий',
          },
          selected: settings.strokeRule,
          onSelected: (rule) {
            controller.changeSettings((current) {
              return current.copyWith(strokeRule: rule);
            });
          },
        ),
        SettingChoice<HanziFont>(
          title: 'Шрифт иероглифов',
          options: const {
            HanziFont.calligraphic: 'Каллиграфический',
            HanziFont.printed: 'Печатный',
          },
          selected: settings.hanziFont,
          onSelected: (font) {
            controller.changeSettings((current) {
              return current.copyWith(hanziFont: font);
            });
          },
        ),
        SettingChoice<PinyinSize>(
          title: 'Размер шрифта транскрипции',
          options: const {
            PinyinSize.small: 'Мелкий',
            PinyinSize.standard: 'Стандартный',
            PinyinSize.large: 'Крупный',
          },
          selected: settings.pinyinSize,
          onSelected: (size) {
            controller.changeSettings((current) {
              return current.copyWith(pinyinSize: size);
            });
          },
        ),
        SettingSwitch(
          title: 'Выделять тоны цветом',
          value: settings.colorsTones,
          onChanged: (value) {
            controller.changeSettings((current) {
              return current.copyWith(colorsTones: value);
            });
          },
        ),
        SettingSwitch(
          title: 'Показывать пиньинь в примерах',
          value: settings.showsExamplePinyin,
          onChanged: (value) {
            controller.changeSettings((current) {
              return current.copyWith(showsExamplePinyin: value);
            });
          },
        ),
        SettingSwitch(
          title: 'Автоматически произносить слово',
          value: settings.speaksWords,
          onChanged: (value) {
            controller.changeSettings((current) {
              return current.copyWith(speaksWords: value);
            });
          },
        ),
        SettingAction(
          title: 'Памятка по тонам',
          description: 'Как звучит каждый тон',
          icon: AppIcons.lightbulb,
          onPressed: () {
            showToneGuide(context);
          },
        ),
      ],
    );
  }
}

class _ProgressSettings extends StatelessWidget {
  const _ProgressSettings();

  Future<void> _export(BuildContext context) async {
    final controller = StudyScope.of(context);
    final day = controller.today;
    final saved = await ServicesScope.of(context).files.save(
      SavedFile(
        name: 'Daydoshi $day',
        extension: ProgressBackup.extension,
        description: 'Прогресс Daydoshi',
        bytes: utf8.encode(controller.exportProgress()),
      ),
    );
    if (saved && context.mounted) {
      showNote(context, 'Прогресс сохранён в файл');
    }
  }

  Future<void> _import(BuildContext context) async {
    final controller = StudyScope.of(context);
    final text = await ServicesScope.of(context).files.openText(
      description: 'Прогресс Daydoshi',
      extensions: const [ProgressBackup.extension],
    );
    if (text == null || !context.mounted) {
      return;
    }
    try {
      final added = controller.importProgress(text);
      showNote(
        context,
        added == 0
            ? 'Готово. Новых ответов в файле не было.'
            : 'Готово. Добавлено '
                  '${plural(added, 'ответ', 'ответа', 'ответов')}.',
      );
    } on BackupException catch (error) {
      showNote(context, error.message);
    }
  }

  Future<void> _reset(BuildContext context) async {
    final controller = StudyScope.of(context);
    final confirmed = await confirmAction(
      context,
      title: 'Сбросить мой прогресс?',
      description:
          'Все ответы удалятся, и слова снова станут новыми. '
          'Списки и настройки останутся. '
          'Сначала можно сохранить прогресс в файл.',
      action: 'Сбросить',
    );
    if (confirmed) {
      controller.resetProgress();
    }
  }

  @override
  Widget build(BuildContext context) {
    return SettingBlock(
      children: [
        SettingAction(
          title: 'Сохранить в файл',
          description: 'Ответы, свои списки и настройки.',
          icon: AppIcons.downloadSimple,
          onPressed: () {
            _export(context);
          },
        ),
        SettingAction(
          title: 'Загрузить из файла',
          description:
              'Ответы из файла добавятся к тем, что уже есть на компьютере.',
          icon: AppIcons.uploadSimple,
          onPressed: () {
            _import(context);
          },
        ),
        SettingAction(
          title: 'Сбросить мой прогресс',
          icon: AppIcons.trash,
          dangerous: true,
          onPressed: () {
            _reset(context);
          },
        ),
      ],
    );
  }
}

class _About extends StatelessWidget {
  const _About();

  static const List<String> _sources = [
    'Слова HSK 3.0: hsk3-vocabulary by Yujay '
        '(hanzidrill.com/open-data), CC BY 4.0.',
    'Словарь: Большой китайско-русский словарь (bkrs.info).',
    'Отбор слов словаря и традиционные формы: CC-CEDICT, CC BY-SA 4.0.',
    'Порядок черт: Make Me a Hanzi, Arphic Public License.',
    'Озвучка: синтезатор Kokoro, Apache 2.0.',
    'Проверка произношения: sherpa-onnx и модель Zipformer, Apache 2.0.',
    'Шрифты: Geologica, Unbounded и сокращённый LXGW WenKai, лицензия OFL.',
    'Значки: Phosphor Icons, MIT.',
  ];

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Daydoshi — личное некоммерческое приложение. '
          'Оно не связано с сервисом «Лаоши». '
          'Прогресс и записи голоса хранятся только на этом компьютере.',
          style: AppText.body(context),
        ),
        const SizedBox(height: 14),
        for (final source in _sources)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(source, style: AppText.muted(context)),
          ),
        const SizedBox(height: 14),
        PillButton(
          label: 'Лицензии',
          color: palette.surface,
          foreground: palette.text,
          compact: true,
          onPressed: () {
            showLicensePage(context: context, applicationName: 'Daydoshi');
          },
        ),
      ],
    );
  }
}
