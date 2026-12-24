import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../../app/study_controller.dart';
import '../../domain/study_settings.dart';
import '../plural.dart';
import '../study_scope.dart';
import '../theme/app_theme_data.dart';
import '../widgets/scene_sheet.dart';
import '../widgets/sun_button.dart';
import '../widgets/theme_picker.dart';
import '../widgets/goal_stepper.dart';
import '../widgets/level_picker.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() {
    return _WelcomeScreenState();
  }
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  static const double _roomyHeight = 730;
  static const double _twoLineTitleHeight = 718;
  static const double _lowestHeight = 600;
  static const List<String> _greeting = ['你好', '朋友', '学习', '中文', '茶'];

  int _knownLevel = 0;
  int _goal = 5;

  void _start(StudyController controller) {
    controller.changeSettings((current) {
      return current.copyWith(
        knownLevel: _knownLevel,
        targetLevel: (_knownLevel + 1).clamp(
          StudySettings.lowestLevel,
          StudySettings.highestLevel,
        ),
        dailyGoal: _goal,
        onboarded: true,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = StudyScope.of(context);
    final settings = controller.settings;
    final height = MediaQuery.sizeOf(context).height;
    final room = (height - _lowestHeight) / (_roomyHeight - _lowestHeight);
    final fit = room.clamp(0.0, 1.0);
    final gap = SizedBox(height: lerpDouble(17, 26, fit));
    return Scaffold(
      body: SceneSheet(
        width: 520,
        words: [for (final hanzi in _greeting) ?controller.courseWord(hanzi)],
        footer: SunButton(
          label: 'Начать учиться',
          onPressed: () {
            _start(controller);
          },
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Добро пожаловать в Shilao',
              style: AppText.display(
                context,
                size: height < _twoLineTitleHeight ? 29 : 38,
              ),
            ),
            gap,
            Text(
              'Какой уровень HSK уже пройден?',
              style: AppText.heading(context, size: 18),
            ),
            const SizedBox(height: 12),
            LevelPicker(
              levels: [
                0,
                for (final level in StudyController.levels)
                  if (level < StudySettings.highestLevel) level,
              ],
              selected: _knownLevel,
              zeroLabel: 'Начинаю с нуля',
              onSelect: (level) {
                setState(() {
                  _knownLevel = level;
                });
              },
            ),
            gap,
            Text(
              'Сколько новых слов учить в день?',
              style: AppText.heading(context, size: 18),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                GoalStepper(
                  goal: _goal,
                  onChanged: (goal) {
                    setState(() {
                      _goal = goal;
                    });
                  },
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Text(
                    'За год получится ${wordsCount(_goal * 365)}.',
                    style: AppText.muted(context),
                  ),
                ),
              ],
            ),
            gap,
            Text('Оформление', style: AppText.heading(context, size: 18)),
            const SizedBox(height: 12),
            ThemePicker(
              selected: settings.theme,
              height: lerpDouble(82, 132, fit)!,
              onSelect: (theme) {
                controller.changeSettings((current) {
                  return current.copyWith(theme: theme);
                });
              },
            ),
          ],
        ),
      ),
    );
  }
}
