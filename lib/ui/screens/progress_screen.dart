import 'package:material_ui/material_ui.dart';

import '../progress/goals_tab.dart';
import '../progress/levels_tab.dart';
import '../progress/seals_tab.dart';
import '../progress/statistics_tab.dart';
import '../theme/app_theme_data.dart';
import '../widgets/pressable.dart';
import '../widgets/section_title.dart';

enum ProgressTab {
  statistics('статистика'),
  goals('цели'),
  levels('HSK 3.0'),
  seals('печати');

  const ProgressTab(this.title);

  final String title;
}

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() {
    return _ProgressScreenState();
  }
}

class _ProgressScreenState extends State<ProgressScreen> {
  ProgressTab _tab = ProgressTab.statistics;

  Widget _content() {
    switch (_tab) {
      case ProgressTab.statistics:
        return const StatisticsTab();
      case ProgressTab.goals:
        return const GoalsTab();
      case ProgressTab.levels:
        return const LevelsTab();
      case ProgressTab.seals:
        return const SealsTab();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PageBody(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Прогресс',
                style: AppText.display(context, size: 32),
              ),
            ),
            for (final tab in ProgressTab.values)
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: ChoicePill(
                  label: tab.title,
                  selected: tab == _tab,
                  onPressed: () {
                    setState(() {
                      _tab = tab;
                    });
                  },
                ),
              ),
          ],
        ),
        const SizedBox(height: 22),
        _content(),
      ],
    );
  }
}
