import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../domain/word.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';

class HanziTiles extends StatelessWidget {
  const HanziTiles({super.key, required this.word, required this.cell});

  static const double _share = 0.82;

  final Word word;
  final double cell;

  static bool fits(Word word) {
    return word.characters.length == word.hanzi.length;
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    if (!fits(word)) {
      return Text(
        word.hanzi,
        style: AppText.hanzi(context, size: cell * _share),
      );
    }
    final count = word.characters.length;
    return CustomPaint(
      painter: _TilePainter(
        count: count,
        paper: palette.tile,
        line: palette.cardMark,
      ),
      child: Semantics(
        label: word.hanzi,
        excludeSemantics: true,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final sign in word.characters)
              SizedBox.square(
                dimension: cell,
                child: Center(
                  child: Text(
                    sign,
                    style: AppText.hanzi(context, size: cell * _share).copyWith(
                      height: 1,
                      leadingDistribution: TextLeadingDistribution.even,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TilePainter extends CustomPainter {
  const _TilePainter({
    required this.count,
    required this.paper,
    required this.line,
  });

  static const double _dash = 5;

  final int count;
  final Color paper;
  final Color line;

  void _dashes(Canvas canvas, Offset from, Offset to, Paint paint) {
    final way = to - from;
    final steps = (way.distance / _dash).floor();
    for (var step = 0; step < steps; step += 2) {
      canvas.drawLine(
        from + way * (step / steps),
        from + way * (min(step + 1, steps) / steps),
        paint,
      );
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / count;
    final frame = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(cell * 0.15),
    );
    final thin = Paint()
      ..strokeWidth = 1
      ..color = line;
    final solid = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = line;
    canvas
      ..drawRRect(frame, Paint()..color = paper)
      ..save()
      ..clipRRect(frame);
    for (var index = 0; index < count; index += 1) {
      final area = Rect.fromLTWH(index * cell, 0, cell, size.height);
      _dashes(canvas, area.topLeft, area.bottomRight, thin);
      _dashes(canvas, area.topRight, area.bottomLeft, thin);
      _dashes(canvas, area.topCenter, area.bottomCenter, thin);
      _dashes(canvas, area.centerLeft, area.centerRight, thin);
      if (index > 0) {
        canvas.drawLine(area.topLeft, area.bottomLeft, solid);
      }
    }
    canvas
      ..restore()
      ..drawRRect(frame, solid);
  }

  @override
  bool shouldRepaint(_TilePainter previous) {
    return previous.count != count ||
        previous.paper != paper ||
        previous.line != line;
  }
}
