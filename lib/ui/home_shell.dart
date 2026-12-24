import 'package:material_ui/material_ui.dart';

import 'screens/analysis_screen.dart';
import 'screens/learn_screen.dart';
import 'screens/library_screen.dart';
import 'screens/practice_screen.dart';
import 'screens/progress_screen.dart';
import 'screens/search_screen.dart';
import 'screens/settings_screen.dart';
import 'theme/app_motion.dart';
import 'theme/app_theme_data.dart';
import 'theme/duo_icon.dart';
import 'theme/palette.dart';
import 'theme/paper_depth.dart';

enum HomeTab {
  learn('обучение', DuoIcons.lightning),
  practice('практика', DuoIcons.target),
  search('поиск', DuoIcons.search),
  analysis('разбор', DuoIcons.puzzle),
  progress('прогресс', DuoIcons.star),
  library('библиотека', DuoIcons.cards),
  settings('настройки', DuoIcons.gear);

  const HomeTab(this.title, this.icon);

  final String title;
  final DuoIconData icon;
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() {
    return _HomeShellState();
  }
}

class _HomeShellState extends State<HomeShell> {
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
      case HomeTab.practice:
        return const PracticeScreen();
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
    return Scaffold(
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Rail(selected: _tab, onSelected: _open),
          Expanded(
            child: AnimatedSwitcher(
              duration: AppMotion.change,
              switchInCurve: AppMotion.arrive,
              switchOutCurve: const Threshold(1),
              layoutBuilder: (current, previous) {
                return current ?? const SizedBox();
              },
              child: KeyedSubtree(key: ValueKey(_tab), child: _page()),
            ),
          ),
        ],
      ),
    );
  }
}

class _Rail extends StatelessWidget {
  const _Rail({required this.selected, required this.onSelected});

  static const double width = 108;
  static const double _margin = 16;
  static const double _largestSlot = 98;
  static const double _smallestSlot = 72;

  final HomeTab selected;
  final ValueChanged<HomeTab> onSelected;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Container(
      width: width,
      padding: const EdgeInsets.symmetric(vertical: _margin),
      decoration: BoxDecoration(
        color: palette.surface,
        boxShadow: PaperShadow.of(palette, PaperDepth.card),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final height = constraints.maxHeight;
          final slot = (height / (HomeTab.values.length + 0.4))
              .clamp(_smallestSlot, _largestSlot)
              .toDouble();
          double topOf(HomeTab tab) {
            return tab == HomeTab.settings ? height - slot : slot * tab.index;
          }

          final circle = slot - 38;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: AppMotion.change,
                curve: AppMotion.arrive,
                top: topOf(selected) + 5,
                left: (width - circle) / 2,
                width: circle,
                height: circle,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      center: const Alignment(-0.3, -0.4),
                      radius: 1.1,
                      colors: [
                        Color.lerp(palette.highlight, Colors.white, 0.45)!,
                        palette.highlight,
                      ],
                    ),
                    boxShadow: PaperShadow.of(palette, PaperDepth.low),
                  ),
                ),
              ),
              for (final tab in HomeTab.values)
                Positioned(
                  top: topOf(tab),
                  left: 0,
                  right: 0,
                  height: slot,
                  child: _RailButton(
                    tab: tab,
                    selected: tab == selected,
                    circle: circle,
                    onPressed: () {
                      onSelected(tab);
                    },
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _RailButton extends StatefulWidget {
  const _RailButton({
    required this.tab,
    required this.selected,
    required this.circle,
    required this.onPressed,
  });

  final HomeTab tab;
  final bool selected;
  final double circle;
  final VoidCallback onPressed;

  @override
  State<_RailButton> createState() {
    return _RailButtonState();
  }
}

class _RailButtonState extends State<_RailButton> {
  bool _hovered = false;
  bool _pressed = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final color = widget.selected ? palette.onHighlight : palette.text;
    final fill = widget.selected
        ? palette.onHighlight.withValues(alpha: 0.22)
        : palette.accent.withValues(alpha: palette.isDaydoshi ? 0.55 : 0.26);
    return Semantics(
      button: true,
      selected: widget.selected,
      child: InkWell(
        onTap: widget.onPressed,
        onHover: (value) {
          setState(() {
            _hovered = value;
          });
        },
        onHighlightChanged: (value) {
          setState(() {
            _pressed = value;
          });
        },
        onFocusChange: (value) {
          setState(() {
            _focused = value;
          });
        },
        hoverColor: Colors.transparent,
        focusColor: Colors.transparent,
        highlightColor: Colors.transparent,
        splashFactory: NoSplash.splashFactory,
        child: Column(
          children: [
            const SizedBox(height: 5),
            AnimatedScale(
              scale: _pressed
                  ? 0.92
                  : _hovered && !widget.selected
                  ? 1.1
                  : 1,
              duration: AppMotion.hover,
              curve: AppMotion.arrive,
              child: Container(
                width: widget.circle,
                height: widget.circle,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    width: 2.5,
                    color: _focused ? palette.accent : Colors.transparent,
                  ),
                ),
                child: DuoIcon(
                  widget.tab.icon,
                  size: widget.circle * 0.54,
                  color: color,
                  fill: fill,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              widget.tab.title,
              style: AppText.muted(context).copyWith(
                fontSize: 13,
                height: 1.2,
                fontWeight: widget.selected ? FontWeight.w700 : FontWeight.w400,
                color: palette.text,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
