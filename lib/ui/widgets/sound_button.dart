import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../services_scope.dart';
import '../theme/palette.dart';
import 'pressable.dart';

class SoundButton extends StatelessWidget {
  const SoundButton.inline({
    super.key,
    required this.asset,
    this.size = 18,
    this.label,
  }) : _round = false;

  const SoundButton.round({
    super.key,
    required this.asset,
    this.size = 44,
    this.label,
  }) : _round = true;

  final String asset;
  final double size;
  final Widget? label;
  final bool _round;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final speaker = ServicesScope.of(context).speaker;
    final text = label;
    return ValueListenableBuilder<String?>(
      valueListenable: speaker.playing,
      builder: (context, playing, child) {
        final waves = SoundWaves(
          size: _round ? size * 0.46 : size,
          color: _round ? palette.onStrong : palette.text,
          active: playing == asset,
        );
        return Tooltip(
          message: 'Послушать',
          excludeFromSemantics: true,
          child: Pressable(
            semanticLabel: 'Послушать',
            color: _round ? palette.strong : Colors.transparent,
            radius: _round ? size / 2 : 12,
            onPressed: () {
              speaker.play(asset);
            },
            child: _round
                ? SizedBox.square(
                    dimension: size,
                    child: Center(child: waves),
                  )
                : Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (text != null) ...[text, const SizedBox(width: 6)],
                        waves,
                      ],
                    ),
                  ),
          ),
        );
      },
    );
  }
}

class SoundWaves extends StatefulWidget {
  const SoundWaves({
    super.key,
    required this.size,
    required this.color,
    required this.active,
  });

  final double size;
  final Color color;
  final bool active;

  @override
  State<SoundWaves> createState() {
    return _SoundWavesState();
  }
}

class _SoundWavesState extends State<SoundWaves>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  @override
  void initState() {
    super.initState();
    _update();
  }

  @override
  void didUpdateWidget(SoundWaves previous) {
    super.didUpdateWidget(previous);
    if (previous.active != widget.active) {
      _update();
    }
  }

  void _update() {
    if (widget.active) {
      _motion.repeat();
    } else {
      _motion
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _motion,
      builder: (context, child) {
        return CustomPaint(
          size: Size(widget.size * 0.8, widget.size),
          painter: _WavesPainter(
            color: widget.color,
            phase: widget.active ? _motion.value : null,
          ),
        );
      },
    );
  }
}

class _WavesPainter extends CustomPainter {
  const _WavesPainter({required this.color, required this.phase});

  static const int _count = 3;

  final Color color;
  final double? phase;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(-size.width * 0.28, size.height / 2);
    final playing = phase;
    for (var index = 0; index < _count; index += 1) {
      final radius = size.width * (0.5 + index * 0.34);
      var opacity = 1.0;
      if (playing != null) {
        final wave = sin((playing - index / _count) * 2 * pi);
        opacity = 0.35 + 0.65 * (wave + 1) / 2;
      }
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = max(1.2, size.height * 0.085)
        ..color = color.withValues(alpha: opacity);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -0.62,
        1.24,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_WavesPainter previous) {
    return previous.color != color || previous.phase != phase;
  }
}
