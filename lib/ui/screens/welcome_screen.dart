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
  int _knownLevel = 0;
  int _goal = 5;

  static const List<String> _greeting = ['你好', '朋友', '学习', '中文', '茶'];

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
    return Scaffold(
      body: SceneSheet(
        width: 520,
        words: [for (final hanzi in _greeting) ?controller.courseWord(hanzi)],
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Добро пожаловать в Shilao',
              style: AppText.display(context, size: 38),
            ),
            const SizedBox(height: 26),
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
            const SizedBox(height: 26),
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
            const SizedBox(height: 26),
            Text('Оформление', style: AppText.heading(context, size: 18)),
            const SizedBox(height: 12),
            ThemePicker(
              selected: settings.theme,
              onSelect: (theme) {
                controller.changeSettings((current) {
                  return current.copyWith(theme: theme);
                });
              },
            ),
            const SizedBox(height: 28),
            SunButton(
              label: 'Начать учиться',
              onPressed: () {
                _start(controller);
              },
            ),
          ],
        ),
      ),
    );
  }
}
