import 'package:material_ui/material_ui.dart';

import '../../domain/strokes.dart';
import '../study_scope.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../theme/paper_depth.dart';
import 'pressable.dart';
import 'sign_sketch.dart';

class DrawingPanel extends StatefulWidget {
  const DrawingPanel({
    super.key,
    required this.onChosen,
    required this.onClosed,
  });

  final ValueChanged<String> onChosen;
  final VoidCallback onClosed;

  @override
  State<DrawingPanel> createState() {
    return _DrawingPanelState();
  }
}

class _DrawingPanelState extends State<DrawingPanel> {
  final List<List<StrokePoint>> _strokes = [];
  List<String> _signs = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        StudyScope.of(context).signs.prepareFinder();
      }
    });
  }

  void _update(VoidCallback change) {
    setState(() {
      change();
      _signs = StudyScope.of(context).signs.signsLike(_strokes);
    });
  }

  void _add(List<StrokePoint> stroke) {
    _update(() {
      _strokes.add(stroke);
    });
  }

  void _choose(String sign) {
    _update(_strokes.clear);
    widget.onChosen(sign);
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return PaperSheet(
      radius: 32,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 22),
        child: Column(
          children: [
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: Text(
                    'Нарисуй иероглиф',
                    style: AppText.heading(context, size: 19),
                  ),
                ),
                RoundIconButton(
                  icon: AppIcons.arrowCounterClockwise,
                  tooltip: 'Убрать последнюю черту',
                  color: palette.surfaceMuted,
                  foreground: palette.text,
                  onPressed: _strokes.isEmpty
                      ? null
                      : () {
                          _update(_strokes.removeLast);
                        },
                ),
                RoundIconButton(
                  icon: AppIcons.trash,
                  tooltip: 'Стереть всё',
                  color: palette.surfaceMuted,
                  foreground: palette.text,
                  onPressed: _strokes.isEmpty
                      ? null
                      : () {
                          _update(_strokes.clear);
                        },
                ),
                RoundIconButton(
                  icon: AppIcons.x,
                  tooltip: 'Закрыть рисование',
                  color: palette.surfaceMuted,
                  foreground: palette.text,
                  onPressed: widget.onClosed,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Expanded(
              child: SignSketch(strokes: _strokes, onStroke: _add),
            ),
            const SizedBox(height: 16),
            _Candidates(signs: _signs, onChosen: _choose),
          ],
        ),
      ),
    );
  }
}

class _Candidates extends StatelessWidget {
  const _Candidates({required this.signs, required this.onChosen});

  static const int _perRow = 6;
  static const int _rows = 2;
  static const double _tileHeight = 62;
  static const double _gap = 8;

  final List<String> signs;
  final ValueChanged<String> onChosen;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _tileHeight * _rows + _gap * (_rows - 1),
      child: signs.isEmpty
          ? Center(
              child: Text(
                'Рисуй черту за чертой, а похожие иероглифы\n'
                'появятся здесь',
                textAlign: TextAlign.center,
                style: AppText.muted(context),
              ),
            )
          : Column(
              spacing: _gap,
              children: [
                for (var row = 0; row < _rows; row += 1)
                  Row(
                    spacing: _gap,
                    children: [
                      for (var place = 0; place < _perRow; place += 1)
                        Expanded(child: _tile(context, row * _perRow + place)),
                    ],
                  ),
              ],
            ),
    );
  }

  Widget _tile(BuildContext context, int index) {
    if (index >= signs.length) {
      return const SizedBox(height: _tileHeight);
    }
    final sign = signs[index];
    final palette = Palette.of(context);
    final reading = StudyScope.of(context).signs.readingOf(sign);
    return Pressable(
      semanticLabel: [
        'Иероглиф $sign',
        if (reading.isNotEmpty) reading,
      ].join(', '),
      color: index == 0 ? palette.surfaceMuted : palette.surface,
      radius: 18,
      depth: PaperDepth.low,
      onPressed: () {
        onChosen(sign);
      },
      child: ExcludeSemantics(
        child: SizedBox(
          height: _tileHeight,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                sign,
                style: AppText.hanzi(context, size: 29).copyWith(height: 1.1),
              ),
              if (reading.isNotEmpty)
                Text(
                  reading,
                  style: AppText.muted(context)
                      .copyWith(fontSize: 12.5, height: 1.1),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
