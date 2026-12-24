import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/strokes.dart';
import '../theme/palette.dart';
import 'star_grid.dart';
import 'stroke_painting.dart';

class SignSketch extends StatefulWidget {
  const SignSketch({super.key, required this.strokes, required this.onStroke});

  final List<List<StrokePoint>> strokes;
  final ValueChanged<List<StrokePoint>> onStroke;

  @override
  State<SignSketch> createState() {
    return _SignSketchState();
  }
}

class _SignSketchState extends State<SignSketch> {
  static const double _pointGap = 2;

  final List<Offset> _trail = [];
  int? _pointer;

  void _start(PointerDownEvent event, Offset origin) {
    if (_pointer != null) {
      return;
    }
    _pointer = event.pointer;
    setState(() {
      _trail
        ..clear()
        ..add(event.localPosition - origin);
    });
  }

  void _move(PointerMoveEvent event, Offset origin) {
    if (event.pointer != _pointer) {
      return;
    }
    final position = event.localPosition - origin;
    if ((position - _trail.last).distance < _pointGap) {
      return;
    }
    setState(() {
      _trail.add(position);
    });
  }

  void _finish(PointerUpEvent event, double size) {
    if (event.pointer != _pointer) {
      return;
    }
    final scale = StrokeScale(size);
    final stroke = [for (final point in _trail) scale.fromScreen(point)];
    _forget();
    widget.onStroke(stroke);
  }

  void _cancel(PointerCancelEvent event) {
    if (event.pointer == _pointer) {
      _forget();
    }
  }

  void _forget() {
    _pointer = null;
    setState(_trail.clear);
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = min(constraints.maxWidth, constraints.maxHeight);
        final origin = Offset(
          (constraints.maxWidth - size) / 2,
          (constraints.maxHeight - size) / 2,
        );
        return Semantics(
          label: 'Поле для рисования',
          child: MouseRegion(
            cursor: SystemMouseCursors.precise,
            child: Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: (event) {
                if (event.buttons == kSecondaryButton) {
                  return;
                }
                _start(event, origin);
              },
              onPointerMove: (event) {
                _move(event, origin);
              },
              onPointerCancel: _cancel,
              onPointerUp: (event) {
                _finish(event, size);
              },
              child: Center(
                child: RepaintBoundary(
                  child: CustomPaint(
                    size: Size.square(size),
                    painter: SketchPaper(palette),
                    foregroundPainter: _SketchPainter(
                      strokes: widget.strokes,
                      trail: _trail,
                      ink: palette.ink,
                    ),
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

class SketchPaper extends CustomPainter {
  const SketchPaper(this.palette);

  static const double _roundness = 0.075;

  final Palette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final sheet = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(size.width * _roundness),
    );
    canvas
      ..drawRRect(sheet, Paint()..color = palette.tile)
      ..save()
      ..clipRRect(sheet);
    StarGridPainter(color: palette.text.withValues(alpha: 0.3))
        .paint(canvas, size);
    canvas.restore();
    canvas.drawRRect(
      sheet.deflate(0.8),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = palette.cardMark,
    );
  }

  @override
  bool shouldRepaint(SketchPaper previous) {
    return previous.palette != palette;
  }
}

class _SketchPainter extends CustomPainter {
  const _SketchPainter({
    required this.strokes,
    required this.trail,
    required this.ink,
  });

  static const double _brush = 0.034;

  final List<List<StrokePoint>> strokes;
  final List<Offset> trail;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = StrokeScale(size.width);
    final brush = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * _brush
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = ink;
    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    for (final stroke in strokes) {
      _paintLine(canvas, stroke.map(scale.toScreen).toList(), brush);
    }
    if (trail.isNotEmpty) {
      _paintLine(canvas, trail, brush);
    }
    canvas.restore();
  }

  static void _paintLine(Canvas canvas, List<Offset> points, Paint brush) {
    final line = Path()..moveTo(points.first.dx, points.first.dy);
    if (points.length == 1) {
      line.lineTo(points.first.dx + 0.1, points.first.dy);
    }
    for (var index = 1; index < points.length; index += 1) {
      final before = points[index - 1];
      final middle = (before + points[index]) / 2;
      line.quadraticBezierTo(before.dx, before.dy, middle.dx, middle.dy);
    }
    line.lineTo(points.last.dx, points.last.dy);
    canvas.drawPath(line, brush);
  }

  @override
  bool shouldRepaint(_SketchPainter previous) {
    return true;
  }
}
