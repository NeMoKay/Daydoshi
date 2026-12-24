import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

class PaperCut {
  PaperCut({required this.size, required this.ratio, required this.draw});

  final Size size;
  final double ratio;
  final void Function(Canvas canvas, Size size) draw;
  ui.Image? _image;

  ui.Image _render() {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(ratio);
    draw(canvas, size);
    final picture = recorder.endRecording();
    final image = picture.toImageSync(
      (size.width * ratio).ceil(),
      (size.height * ratio).ceil(),
    );
    picture.dispose();
    return image;
  }

  void paint(Canvas canvas, Offset place) {
    final image = _image ??= _render();
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      place & size,
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  void dispose() {
    _image?.dispose();
    _image = null;
  }
}

class PaperGrain {
  const PaperGrain._();

  static const int _side = 160;
  static const int _specks = 5200;
  static ui.Image? _tile;

  static ui.Image _render() {
    final random = Random(7);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final paint = Paint();
    for (var index = 0; index < _specks; index += 1) {
      final light = random.nextBool();
      final strength = random.nextDouble() * 0.05;
      paint.color = (light ? Colors.white : Colors.black).withValues(
        alpha: strength,
      );
      canvas.drawRect(
        Rect.fromLTWH(
          random.nextInt(_side).toDouble(),
          random.nextInt(_side).toDouble(),
          1 + random.nextInt(2).toDouble(),
          1,
        ),
        paint,
      );
    }
    final picture = recorder.endRecording();
    final image = picture.toImageSync(_side, _side);
    picture.dispose();
    return image;
  }

  static Paint get paint {
    final tile = _tile ??= _render();
    return Paint()
      ..shader = ui.ImageShader(
        tile,
        ui.TileMode.repeated,
        ui.TileMode.repeated,
        Matrix4.identity().storage,
      );
  }

  static void cover(Canvas canvas, Path shape) {
    canvas.drawPath(shape, paint);
  }
}

class CutPaper {
  const CutPaper._();

  static void draw(
    Canvas canvas,
    Path shape, {
    required Paint fill,
    required Color shade,
    double shadeStrength = 0.32,
    double depth = 8,
    Offset fall = const Offset(0, -3),
    Color? rim,
    bool grain = true,
  }) {
    if (shadeStrength > 0) {
      canvas.drawPath(
        shape.shift(fall),
        Paint()
          ..color = shade.withValues(alpha: shadeStrength)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, depth),
      );
    }
    canvas.drawPath(shape, fill);
    if (grain) {
      PaperGrain.cover(canvas, shape);
    }
    if (rim != null) {
      canvas
        ..save()
        ..clipPath(shape)
        ..drawPath(
          shape,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..color = rim,
        )
        ..restore();
    }
  }
}
