import 'package:material_ui/material_ui.dart';

import '../../domain/study_event.dart';
import 'goal_stepper.dart';
import '../screens/word_list_screen.dart';
import '../services_scope.dart';
import '../study_scope.dart';
import '../theme/paper_depth.dart';
import 'dialogs.dart';
import 'setting_rows.dart';
import 'tip_rows.dart';

Future<void> showLessonSetup(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (context) {
      return const _LessonSetup();
    },
  );
}

class _LessonSetup extends StatelessWidget {
  const _LessonSetup();

  @override
  Widget build(BuildContext context) {
    final controller = StudyScope.of(context);
    return SoftDialog(
      title: 'Что входит в урок',
      width: 460,
      children: [
        const SettingBlock(children: [LessonModeSwitches()]),
        const SizedBox(height: 12),
        SettingBlock(
          depth: PaperDepth.flat,
          children: [
            SettingRow(
              title: 'Новых слов в день',
              trailing: GoalStepper(
                goal: controller.settings.dailyGoal,
                onChanged: (goal) {
                  controller.changeSettings((current) {
                    return current.copyWith(dailyGoal: goal);
                  });
                },
              ),
            ),
          ],
        ),
        DialogButton(
          label: 'Готово',
          primary: true,
          onPressed: () {
            Navigator.of(context).pop();
          },
        ),
      ],
    );
  }
}

class LessonModeSwitches extends StatelessWidget {
  const LessonModeSwitches({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = StudyScope.of(context);
    final modes = controller.settings.lessonModes;
    return Column(
      children: [
        for (final mode in StudyMode.values)
          SettingSwitch(
            title: modeTitle(mode),
            value: modes.contains(mode),
            onChanged: modes.length == 1 && modes.contains(mode)
                ? null
                : (value) {
                    controller.changeSettings((current) {
                      return current.toggleLessonMode(mode);
                    });
                  },
          ),
      ],
    );
  }
}

Future<void> showLessonHelp(BuildContext context) {
  final tips = {
    'пробел': 'открыть перевод, потом чтение',
    '← или 1': 'не знаю',
    '→ или 2': 'знаю',
    '1–5': 'выбрать тон в задании на тоны',
    'R': 'послушать слово',
    'E': 'открыть примеры',
    if (ServicesScope.of(context).coach != null)
      'V': 'сказать слово вслух, если хочется',
    'H': 'подсказка: черта, перевод или памятка по тонам',
    'нажатие': 'на поле для письма: нужная черта, два подряд: весь иероглиф',
    'Esc': 'закончить урок',
  };
  return showDialog<void>(
    context: context,
    builder: (context) {
      return SoftDialog(
        title: 'Клавиши в уроке',
        width: 460,
        children: [
          TipRows(tips: tips),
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
