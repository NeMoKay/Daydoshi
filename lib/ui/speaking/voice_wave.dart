import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/palette.dart';

class VoiceWave extends StatefulWidget {
  const VoiceWave({
    super.key,
    required this.loudness,
    required this.active,
    required this.child,
    this.height = 96,
  });

  static const double width = 420;

  final ValueListenable<double> loudness;
  final bool active;
  final double height;
  final Widget child;

  @override
  State<VoiceWave> createState() {
    return _VoiceWaveState();
  }
}

class _VoiceWaveState extends State<VoiceWave> {
  final ValueNotifier<List<double>> _levels = ValueNotifier(_silence);

  static final List<double> _silence = List.filled(_WavePainter.bars, 0);

  @override
  void initState() {
    super.initState();
    widget.loudness.addListener(_hear);
  }

  @override
  void didUpdateWidget(VoiceWave previous) {
    super.didUpdateWidget(previous);
    if (previous.loudness != widget.loudness) {
      previous.loudness.removeListener(_hear);
      widget.loudness.addListener(_hear);
    }
    if (previous.active && !widget.active) {
      _levels.value = _silence;
    }
  }

  @override
  void dispose() {
    widget.loudness.removeListener(_hear);
    _levels.dispose();
    super.dispose();
  }

  void _hear() {
    if (widget.active) {
      _levels.value = [
        widget.loudness.value,
        ..._levels.value.take(_WavePainter.bars - 1),
      ];
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return RepaintBoundary(
      child: CustomPaint(
        painter: _WavePainter(
          levels: _levels,
          color: widget.active ? palette.accent : palette.cardMark,
        ),
        child: SizedBox(
          width: VoiceWave.width,
          height: widget.height,
          child: Center(child: widget.child),
        ),
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  _WavePainter({required this.levels, required this.color})
    : super(repaint: levels);

  static const int bars = 15;
  static const double _step = 10.5;
  static const double _start = 58;
  static const double _thickness = 4.5;
  static const double _gain = 420;

  final ValueListenable<List<double>> levels;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final heights = levels.value;
    for (var index = 0; index < bars; index += 1) {
      final fade = 1 - index / bars * 0.75;
      final height = (heights[index] * _gain * fade).clamp(
        _thickness,
        size.height * 0.8,
      );
      final paint = Paint()
        ..strokeWidth = _thickness
        ..strokeCap = StrokeCap.round
        ..color = color.withValues(alpha: max(0.25, fade));
      for (final side in const [-1, 1]) {
        final x = center.dx + side * (_start + index * _step);
        final reach = max(0.01, (height - _thickness) / 2);
        canvas.drawLine(
          Offset(x, center.dy - reach),
          Offset(x, center.dy + reach),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_WavePainter previous) {
    return previous.color != color || previous.levels != levels;
  }
}
