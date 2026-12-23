import 'package:material_ui/material_ui.dart';

import '../../domain/study_settings.dart';
import '../plural.dart';
import '../study_scope.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../widgets/paper_boat.dart';
import '../widgets/pressable.dart';
import '../widgets/theme_picker.dart';
import 'progress_screen.dart';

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

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final controller = StudyScope.of(context);
    final settings = controller.settings;
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Добро пожаловать в Daydoshi',
                        style: AppText.display(context, size: 32),
                      ),
                    ),
                    const PaperBoat(width: 132),
                  ],
                ),
                const SizedBox(height: 30),
                Text(
                  'Какой уровень HSK уже пройден?',
                  style: AppText.title(context),
                ),
                const SizedBox(height: 12),
                LevelPicker(
                  levels: const [0, 1, 2, 3],
                  selected: _knownLevel,
                  zeroLabel: 'Начинаю с нуля',
                  onSelect: (level) {
                    setState(() {
                      _knownLevel = level;
                    });
                  },
                ),
                const SizedBox(height: 28),
                Text(
                  'Сколько новых слов учить в день?',
                  style: AppText.title(context),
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
                const SizedBox(height: 28),
                Text('Оформление', style: AppText.title(context)),
                const SizedBox(height: 12),
                ThemePicker(
                  selected: settings.theme,
                  onSelect: (theme) {
                    controller.changeSettings((current) {
                      return current.copyWith(theme: theme);
                    });
                  },
                ),
                const SizedBox(height: 34),
                PillButton(
                  label: 'Начать учиться',
                  color: palette.accent,
                  foreground: palette.onAccent,
                  onPressed: () {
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
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
