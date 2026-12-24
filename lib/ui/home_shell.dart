import 'package:material_ui/material_ui.dart';

import 'screens/analysis_screen.dart';
import 'screens/learn_screen.dart';
import 'screens/library_screen.dart';
import 'screens/progress_screen.dart';
import 'screens/search_screen.dart';
import 'screens/settings_screen.dart';
import 'theme/app_icons.dart';
import 'theme/app_theme_data.dart';
import 'theme/palette.dart';
import 'widgets/pressable.dart';

enum HomeTab {
  learn('обучение', AppIcons.lightning),
  search('поиск', AppIcons.magnifyingGlass),
  analysis('разбор', AppIcons.puzzlePiece),
  progress('прогресс', AppIcons.starFour),
  library('библиотека', AppIcons.cardsThree),
  settings('настройки', AppIcons.gearSix);

  const HomeTab(this.title, this.icon);

  final String title;
  final IconData icon;
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() {
    return _HomeShellState();
  }
}

class _HomeShellState extends State<HomeShell> {
  static const double _roomyHeight = 700;

  HomeTab _tab = HomeTab.learn;
  String _analysisText = '';

  void _open(HomeTab tab) {
    setState(() {
      _tab = tab;
    });
  }

  Widget _page() {
    switch (_tab) {
      case HomeTab.learn:
        return LearnScreen(
          onOpenProgress: () {
            _open(HomeTab.progress);
          },
          onOpenLibrary: () {
            _open(HomeTab.library);
          },
        );
      case HomeTab.search:
        return const SearchScreen();
      case HomeTab.analysis:
        return AnalysisScreen(
          text: _analysisText,
          onTextChanged: (text) {
            _analysisText = text;
          },
        );
      case HomeTab.progress:
        return const ProgressScreen();
      case HomeTab.library:
        return const LibraryScreen();
      case HomeTab.settings:
        return const SettingsScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final roomy = MediaQuery.sizeOf(context).height >= _roomyHeight;
    return Scaffold(
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            width: 108,
            color: palette.surface,
            padding: EdgeInsets.symmetric(vertical: roomy ? 24 : 12),
            child: Column(
              children: [
                for (final tab in HomeTab.values) ...[
                  if (tab == HomeTab.settings) const Spacer(),
                  _RailButton(
                    tab: tab,
                    selected: tab == _tab,
                    roomy: roomy,
                    onPressed: () {
                      _open(tab);
                    },
                  ),
                  SizedBox(height: roomy ? 10 : 2),
                ],
              ],
            ),
          ),
          Expanded(child: _page()),
        ],
      ),
    );
  }
}

class _RailButton extends StatelessWidget {
  const _RailButton({
    required this.tab,
    required this.selected,
    required this.roomy,
    required this.onPressed,
  });

  final HomeTab tab;
  final bool selected;
  final bool roomy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final circle = roomy ? 52.0 : 46.0;
    return Pressable(
      onPressed: onPressed,
      color: palette.surface,
      radius: 22,
      selected: selected,
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: SizedBox(
        width: 94,
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              width: circle,
              height: circle,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected
                    ? palette.highlight
                    : palette.highlight.withValues(alpha: 0),
              ),
              child: Icon(
                tab.icon,
                size: 27,
                color: selected ? palette.onHighlight : palette.text,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              tab.title,
              style: AppText.muted(context)
                  .copyWith(fontSize: 13, color: palette.text),
            ),
          ],
        ),
      ),
    );
  }
}
