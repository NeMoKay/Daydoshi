import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../domain/strokes.dart';
import '../../domain/writing_exercise.dart';
import '../theme/palette.dart';
import '../widgets/star_grid.dart';
import '../widgets/stroke_painting.dart';

class WritingBoard extends StatefulWidget {
  const WritingBoard({
    super.key,
    required this.exercise,
    required this.onChanged,
  });

  final WritingExercise exercise;
  final void Function(StrokeVerdict? verdict) onChanged;

  @override
  State<WritingBoard> createState() {
    return _WritingBoardState();
  }
}

class _WritingBoardState extends State<WritingBoard>
    with TickerProviderStateMixin {
  static const double _pointGap = 2;

  late final AnimationController _appear = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
    value: 1,
  );
  late final AnimationController _fade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 240),
    value: 1,
  );
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );
  late final AnimationController _guide = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  );
  final List<Offset> _trail = [];
  late StrokePainting _painting = StrokePainting(
    widget.exercise.shownCharacter,
  );
  int? _pointer;

  @override
  void initState() {
    super.initState();
    _updateGuide();
  }

  @override
  void didUpdateWidget(WritingBoard previous) {
    super.didUpdateWidget(previous);
    if (previous.exercise != widget.exercise) {
      _trail.clear();
    }
    _refreshPainting();
    _updateGuide();
  }

  @override
  void dispose() {
    _appear.dispose();
    _fade.dispose();
    _pulse.dispose();
    _guide.dispose();
    super.dispose();
  }

  void _refreshPainting() {
    final character = widget.exercise.shownCharacter;
    if (!identical(_painting.character, character)) {
      _painting = StrokePainting(character);
    }
  }

  void _updateGuide() {
    if (widget.exercise.showsNextStroke && !widget.exercise.isStageComplete) {
      if (!_guide.isAnimating) {
        _guide.repeat();
      }
    } else {
      _guide.stop();
    }
  }

  void _start(PointerDownEvent event) {
    if (_pointer != null || _pulse.isAnimating) {
      return;
    }
    _pointer = event.pointer;
    setState(() {
      _fade.value = 0;
      _trail
        ..clear()
        ..add(event.localPosition);
    });
  }

  void _move(PointerMoveEvent event) {
    if (event.pointer != _pointer) {
      return;
    }
    if ((event.localPosition - _trail.last).distance < _pointGap) {
      return;
    }
    setState(() {
      _trail.add(event.localPosition);
    });
  }

  void _cancel(PointerCancelEvent event) {
    if (event.pointer == _pointer) {
      _pointer = null;
      _fade.forward();
    }
  }

  Future<void> _finish(PointerUpEvent event, double size) async {
    if (event.pointer != _pointer) {
      return;
    }
    _pointer = null;
    final scale = StrokeScale(size);
    final exercise = widget.exercise;
    final verdict = exercise.submit([
      for (final point in _trail) scale.fromScreen(point),
    ]);
    widget.onChanged(verdict);
    _updateGuide();
    if (verdict != StrokeVerdict.accepted) {
      _fade.forward();
      return;
    }
    setState(_trail.clear);
    try {
      await _appear.forward(from: 0).orCancel;
      if (exercise.isCharacterComplete && exercise == widget.exercise) {
        await _finishCharacter(exercise);
      }
    } on TickerCanceled {
      return;
    }
  }

  Future<void> _finishCharacter(WritingExercise exercise) async {
    await _pulse.forward(from: 0).orCancel;
    exercise.nextCharacter();
    if (exercise.isStageComplete && exercise.isTracing) {
      exercise.writeFromMemory();
    }
    _pulse.value = 0;
    setState(_refreshPainting);
    _updateGuide();
    widget.onChanged(null);
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = min(constraints.maxWidth, constraints.maxHeight);
        return Center(
          child: Semantics(
            label: 'Поле для письма',
            child: MouseRegion(
              cursor: SystemMouseCursors.precise,
              child: Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: _start,
                onPointerMove: _move,
                onPointerCancel: _cancel,
                onPointerUp: (event) {
                  _finish(event, size);
                },
                child: CustomPaint(
                  size: Size.square(size),
                  painter: StarGridPainter(
                    color: palette.text.withValues(alpha: 0.45),
                  ),
                  foregroundPainter: _BoardPainter(
                    painting: _painting,
                    exercise: widget.exercise,
                    trail: _trail,
                    palette: palette,
                    appear: _appear,
                    fade: _fade,
                    pulse: _pulse,
                    guide: _guide,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _BoardPainter extends CustomPainter {
  _BoardPainter({
    required this.painting,
    required this.exercise,
    required this.trail,
    required this.palette,
    required this.appear,
    required this.fade,
    required this.pulse,
    required this.guide,
  }) : super(repaint: Listenable.merge([appear, fade, pulse, guide]));

  final StrokePainting painting;
  final WritingExercise exercise;
  final List<Offset> trail;
  final Palette palette;
  final Animation<double> appear;
  final Animation<double> fade;
  final Animation<double> pulse;
  final Animation<double> guide;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = StrokeScale(size.width);
    canvas.save();
    _applyPulse(canvas, size);
    if (exercise.showsOutline) {
      for (var index = 0; index < painting.character.length; index += 1) {
        painting.paintStroke(canvas, scale, index, palette.outline);
      }
    }
    _paintWritten(canvas, scale);
    if (exercise.showsNextStroke && !exercise.isCharacterComplete) {
      painting.paintPart(
        canvas,
        scale,
        exercise.strokeIndex,
        palette.ink.withValues(alpha: 0.4),
        Curves.easeInOut.transform(guide.value),
      );
    }
    canvas.restore();
    _paintTrail(canvas, size);
  }

  void _applyPulse(Canvas canvas, Size size) {
    if (pulse.value == 0) {
      return;
    }
    final factor = 1 + 0.06 * sin(pulse.value * pi);
    final center = size.center(Offset.zero);
    canvas
      ..translate(center.dx, center.dy)
      ..scale(factor)
      ..translate(-center.dx, -center.dy);
  }

  void _paintWritten(Canvas canvas, StrokeScale scale) {
    final written = exercise.shownStrokes;
    for (var index = 0; index < written; index += 1) {
      if (index < written - 1 || appear.value >= 1) {
        painting.paintStroke(canvas, scale, index, palette.text);
        continue;
      }
      final color = Color.lerp(palette.textMuted, palette.text, appear.value)!;
      painting.paintPart(canvas, scale, index, color, appear.value);
    }
  }

  void _paintTrail(Canvas canvas, Size size) {
    if (trail.length < 2 || fade.value >= 1) {
      return;
    }
    final line = Path()..moveTo(trail.first.dx, trail.first.dy);
    for (final point in trail.skip(1)) {
      line.lineTo(point.dx, point.dy);
    }
    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(5, size.width * 0.026)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = palette.ink.withValues(alpha: 1 - fade.value),
    );
  }

  @override
  bool shouldRepaint(_BoardPainter previous) {
    return true;
  }
}

class WrittenCharacter extends StatelessWidget {
  const WrittenCharacter({
    super.key,
    required this.character,
    required this.written,
    this.size = 46,
  });

  final CharacterStrokes character;
  final bool written;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return CustomPaint(
      size: Size.square(size),
      painter: written
          ? _CharacterPainter(StrokePainting(character), palette.text)
          : StarGridPainter(
              color: palette.text.withValues(alpha: 0.55),
              spacing: 4,
            ),
    );
  }
}

class _CharacterPainter extends CustomPainter {
  const _CharacterPainter(this.painting, this.color);

  final StrokePainting painting;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = StrokeScale(size.width);
    for (var index = 0; index < painting.character.length; index += 1) {
      painting.paintStroke(canvas, scale, index, color);
    }
  }

  @override
  bool shouldRepaint(_CharacterPainter previous) {
    return previous.painting.character != painting.character ||
        previous.color != color;
  }
}
