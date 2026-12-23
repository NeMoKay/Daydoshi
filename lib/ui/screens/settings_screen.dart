import 'package:material_ui/material_ui.dart';

import '../../domain/study_settings.dart';
import '../study_scope.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../widgets/pressable.dart';
import '../widgets/section_title.dart';
import '../widgets/theme_picker.dart';
import 'progress_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const List<String> _sources = [
    'Слова HSK 3.0: hsk3-vocabulary by Yujay '
        '(hanzidrill.com/open-data), CC BY 4.0.',
    'Словарь: Большой китайско-русский словарь (bkrs.info).',
    'Отбор слов словаря и традиционные формы: CC-CEDICT, CC BY-SA 4.0.',
    'Шрифты: Onest, Unbounded и сокращённый LXGW WenKai, лицензия OFL.',
  ];

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final controller = StudyScope.of(context);
    final settings = controller.settings;
    return PageBody(
      children: [
        Text('Настройки', style: AppText.display(context)),
        const SectionTitle('Оформление'),
        ThemePicker(
          selected: settings.theme,
          onSelect: (theme) {
            controller.changeSettings((current) {
              return current.copyWith(theme: theme);
            });
          },
        ),
        const SectionTitle('Обучение'),
        _SettingRow(
          title: 'Пройденный уровень',
          description:
              'Слова до этого уровня считаются известными. '
              'Любое слово можно вернуть в изучение.',
          child: LevelPicker(
            levels: const [0, 1, 2, 3, 4],
            selected: settings.knownLevel,
            zeroLabel: 'Нет',
            onSelect: (level) {
              controller.changeSettings((current) {
                return current.copyWith(knownLevel: level);
              });
            },
          ),
        ),
        _SettingRow(
          title: 'Цель',
          description: 'До какого уровня брать новые слова.',
          child: LevelPicker(
            levels: const [1, 2, 3, 4],
            selected: settings.targetLevel,
            onSelect: (level) {
              controller.changeSettings((current) {
                return current.copyWith(targetLevel: level);
              });
            },
          ),
        ),
        _SettingRow(
          title: 'Новых слов в день',
          description:
              'От ${StudySettings.minimumGoal} '
              'до ${StudySettings.maximumGoal}.',
          child: GoalStepper(
            goal: settings.dailyGoal,
            onChanged: (goal) {
              controller.changeSettings((current) {
                return current.copyWith(dailyGoal: goal);
              });
            },
          ),
        ),
        const SectionTitle('О приложении'),
        Text(
          'Daydoshi — личное некоммерческое приложение. '
          'Оно не связано с сервисом «Лаоши». '
          'Прогресс хранится только на этом компьютере.',
          style: AppText.body(context),
        ),
        const SizedBox(height: 14),
        for (final source in _sources)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(source, style: AppText.muted(context)),
          ),
        const SizedBox(height: 14),
        Align(
          alignment: Alignment.centerLeft,
          child: PillButton(
            label: 'Лицензии',
            color: palette.surfaceMuted,
            foreground: palette.text,
            onPressed: () {
              showLicensePage(context: context, applicationName: 'Daydoshi');
            },
          ),
        ),
      ],
    );
  }
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.title,
    required this.description,
    required this.child,
  });

  final String title;
  final String description;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Palette.of(context).surface,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.title(context)),
                const SizedBox(height: 2),
                Text(description, style: AppText.muted(context)),
              ],
            ),
          ),
          const SizedBox(width: 24),
          child,
        ],
      ),
    );
  }
}
