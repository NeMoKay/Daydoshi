import 'package:material_ui/material_ui.dart';

import '../../domain/strokes.dart';
import '../theme/palette.dart';
import '../theme/app_icons.dart';
import 'pressable.dart';
import 'stroke_painting.dart';
import 'writing_practice.dart';

class StrokeDemo extends StatefulWidget {
  const StrokeDemo({super.key, required this.character, this.size = 132});

  final CharacterStrokes character;
  final double size;

  @override
  State<StrokeDemo> createState() {
    return _StrokeDemoState();
  }
}

class _StrokeDemoState extends State<StrokeDemo>
    with SingleTickerProviderStateMixin {
  static const Duration _stroke = Duration(milliseconds: 520);

  late final StrokePainting _painting = StrokePainting(widget.character);
  late final AnimationController _motion = AnimationController(
    vsync: this,
    duration: _stroke * widget.character.medians.length,
    value: 1,
  );

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final character = widget.character.character;
    return Stack(
      alignment: Alignment.bottomRight,
      children: [
        _demo(palette),
        Padding(
          padding: const EdgeInsets.all(6),
          child: RoundIconButton(
            icon: AppIcons.scribbleLoop,
            tooltip: 'Написать $character',
            size: 32,
            color: palette.surface,
            foreground: palette.text,
            onPressed: () {
              showWritingPractice(context, [widget.character]);
            },
          ),
        ),
      ],
    );
  }

  Widget _demo(Palette palette) {
    return Pressable(
      semanticLabel: 'Показать, как пишется ${widget.character.character}',
      color: palette.surfaceMuted,
      radius: 24,
      onPressed: () {
        _motion.forward(from: 0);
      },
      child: AnimatedBuilder(
        animation: _motion,
        builder: (context, child) {
          return CustomPaint(
            size: Size.square(widget.size),
            painter: _DemoPainter(
              painting: _painting,
              progress: _motion.value,
              color: palette.text,
              shade: palette.track,
              current: palette.highlight,
            ),
          );
        },
      ),
    );
  }
}

class _DemoPainter extends CustomPainter {
  const _DemoPainter({
    required this.painting,
    required this.progress,
    required this.color,
    required this.shade,
    required this.current,
  });

  final StrokePainting painting;
  final double progress;
  final Color color;
  final Color shade;
  final Color current;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = StrokeScale(size.width, margin: 0.1);
    final count = painting.character.medians.length;
    final position = progress * count;
    for (var index = 0; index < count; index += 1) {
      painting.paintStroke(canvas, scale, index, shade);
    }
    for (var index = 0; index < count; index += 1) {
      if (position >= index + 1) {
        painting.paintStroke(canvas, scale, index, color);
      } else if (position > index) {
        painting.paintPart(canvas, scale, index, current, position - index);
      }
    }
  }

  @override
  bool shouldRepaint(_DemoPainter previous) {
    return previous.progress != progress || previous.color != color;
  }
}
