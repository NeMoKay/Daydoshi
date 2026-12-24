import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../app/study_controller.dart';
import '../../domain/progress_backup.dart';
import '../../domain/study_settings.dart';
import '../../domain/word.dart';
import '../plural.dart';
import '../services_scope.dart';
import '../study_scope.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../widgets/dialogs.dart';
import '../widgets/folding_card.dart';
import '../widgets/lesson_setup.dart';
import '../widgets/paper_boat.dart';
import '../widgets/paper_cover.dart';
import '../widgets/pressable.dart';
import '../widgets/section_title.dart';
import '../widgets/setting_rows.dart';
import '../widgets/tone_guide.dart';
import '../widgets/theme_picker.dart';
import '../widgets/goal_stepper.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PageBody(
      children: [
        Text('Настройки', style: AppText.display(context, size: 32)),
        const SettingSection(title: 'Оформление', child: _LookSettings()),
        const SettingSection(
          title: 'Общие',
          note: 'Откуда начинать и сколько слов брать в день.',
          child: _CourseSettings(),
        ),
        const SettingSection(
          title: 'Что входит в урок',
          note: 'Лишнее можно выключить, но что-то одно останется.',
          child: SettingBlock(children: [LessonModeSwitches()]),
        ),
        const SettingSection(
          title: 'Обучение',
          note: 'Письмо, шрифты и подсказки.',
          child: _LessonSettings(),
        ),
        const SettingSection(title: 'Звук и картинка', child: _SceneSettings()),
        const SettingSection(
          title: 'Мой прогресс',
          note: 'Файл переносит всё на другой компьютер.',
          child: _ProgressSettings(),
        ),
        const SizedBox(height: 40),
        const _About(),
      ],
    );
  }
}

class _LookSettings extends StatelessWidget {
  const _LookSettings();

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

  static final Map<int, String> _levelNames = {
    for (final level in StudyController.levels) level: Word.levelName(level),
  };

  @override
  Widget build(BuildContext context) {
    final controller = StudyScope.of(context);
    final settings = controller.settings;
    return SettingBlock(
      children: [
        SettingChoice<int>(
          title: 'Пройденный уровень',
          description: 'Слова до этого уровня считаются известными.',
          options: {0: 'Нет', ..._levelNames},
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
          options: _levelNames,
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
          description:
              'Упрощённый прощает неровные линии и черты без крючка, '
              'с ним удобнее писать мышкой.',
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

class _SceneSettings extends StatelessWidget {
  const _SceneSettings();

  @override
  Widget build(BuildContext context) {
    final controller = StudyScope.of(context);
    final settings = controller.settings;
    return SettingBlock(
      children: [
        SettingChoice<SpeechSpeed>(
          title: 'Скорость озвучки',
          description: 'Медленно удобнее, пока слова сливаются на слух.',
          options: const {
            SpeechSpeed.slow: 'Медленно',
            SpeechSpeed.normal: 'Обычно',
          },
          selected: settings.speechSpeed,
          onSelected: (speed) {
            controller.changeSettings((current) {
              return current.copyWith(speechSpeed: speed);
            });
          },
        ),
        SettingSwitch(
          title: 'Живое море',
          description:
              'Волны, облака и воздушные змеи на главном экране двигаются.',
          value: settings.movesScenes,
          onChanged: (value) {
            controller.changeSettings((current) {
              return current.copyWith(movesScenes: value);
            });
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
        name: 'Shilao $day',
        extension: ProgressBackup.extension,
        description: 'Прогресс Shilao',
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
      description: 'Прогресс Shilao',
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
          'Все ответы, тренировки и печати удалятся, и слова снова станут '
          'новыми. Списки и настройки останутся. '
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
          description: 'Ответы, тренировки, печати, свои списки и настройки.',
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

class _About extends StatefulWidget {
  const _About();

  @override
  State<_About> createState() {
    return _AboutState();
  }
}

class _AboutState extends State<_About> {
  static const List<String> _sources = [
    'Слова HSK 3.0: hsk3-vocabulary by Yujay '
        '(hanzidrill.com/open-data), CC BY 4.0.',
    'Словарь: Большой китайско-русский словарь (bkrs.info).',
    'Отбор слов словаря и традиционные формы: CC-CEDICT, CC BY-SA 4.0.',
    'Порядок черт и части иероглифов: Make Me a Hanzi, '
        'Arphic Public License и LGPL 3.0.',
    'Живая озвучка слов: Audio-CMN (Chen Wang, Yue Tan, Nicolas Vion, '
        'Hugo Pierre Lopez) и записи Luilui6666 из Lingua Libre, '
        'CC BY-SA 4.0. Записи обрезаны и выровнены по громкости.',
    'Остальная озвучка: синтезатор Kokoro, Apache 2.0.',
    'Проверка произношения: sherpa-onnx и модель Zipformer, Apache 2.0.',
    'Перевод текста: opus-mt от Helsinki-NLP, CC BY 4.0 и Apache 2.0; '
        'ONNX Runtime, MIT.',
    'Шрифты: Geologica, Dela Gothic One и сокращённый LXGW WenKai, '
        'лицензия OFL.',
    'Значки: Phosphor Icons, MIT.',
  ];

  bool _showsSources = false;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final paper = palette.paper(palette.isDaydoshi ? 1 : 2);
    return PaperCover(
      paper: paper,
      sign: '海',
      signSize: 320,
      signPlace: const Alignment(0.96, 0.3),
      waveHeight: 120,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(30, 28, 30, 30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const PaperBoat(width: 132),
                const SizedBox(width: 26),
                Expanded(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Shilao',
                          style: AppText.display(
                            context,
                            size: 34,
                          ).copyWith(color: paper.onPocket),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Личное некоммерческое приложение. Оно не связано с '
                          'сервисом «Лаоши». Прогресс и записи голоса хранятся '
                          'только на этом компьютере.',
                          style: AppText.body(context)
                              .copyWith(color: paper.onPocket),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            FoldingCard(
              raised: true,
              title: 'Откуда слова, голос и шрифты',
              open: _showsSources,
              onPressed: () {
                setState(() {
                  _showsSources = !_showsSources;
                });
              },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final source in _sources)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(source, style: AppText.body(context)),
                    ),
                  const SizedBox(height: 10),
                  PillButton(
                    label: 'Лицензии',
                    color: palette.surfaceMuted,
                    foreground: palette.text,
                    compact: true,
                    onPressed: () {
                      showLicensePage(
                        context: context,
                        applicationName: 'Shilao',
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
