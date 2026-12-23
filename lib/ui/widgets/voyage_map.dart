import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/study_controller.dart';
import '../study_scope.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import 'paper_boat.dart';
import 'pressable.dart';
import 'progress_ring.dart';

class VoyageMap extends StatelessWidget {
  const VoyageMap({
    super.key,
    required this.selectedLevel,
    required this.onSelect,
  });

  static const double height = 250;
  static const double islandSize = 92;
  static const double boatWidth = 62;

  final int selectedLevel;
  final ValueChanged<int> onSelect;

  static Offset routePoint(double position, Size size) {
    final x = size.width * (0.10 + 0.80 * position);
    final y = size.height * (0.56 + 0.17 * sin(position * 3 * pi + pi / 2));
    return Offset(x, y);
  }

  double _boatPosition(StudyController controller) {
    final target = controller.settings.targetLevel;
    final share = controller.levelProgress(target).share;
    final last = StudyController.levels.length - 1;
    final position = (target - 2 + share) / last;
    return position.clamp(0, 1).toDouble();
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final controller = StudyScope.of(context);
    final last = StudyController.levels.length - 1;
    return Container(
      height: height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(36),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, height);
          final boat = routePoint(_boatPosition(controller), size);
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _RoutePainter(color: palette.textMuted),
                ),
              ),
              for (final level in StudyController.levels)
                Positioned.fromRect(
                  rect: Rect.fromCenter(
                    center: routePoint((level - 1) / last, size),
                    width: islandSize,
                    height: islandSize,
                  ),
                  child: _Island(
                    progress: controller.levelProgress(level),
                    selected: level == selectedLevel,
                    onPressed: () {
                      onSelect(level);
                    },
                  ),
                ),
              Positioned(
                left: boat.dx - boatWidth / 2,
                top: boat.dy - islandSize / 2 - boatWidth * 0.72,
                child: const IgnorePointer(child: PaperBoat(width: boatWidth)),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Island extends StatelessWidget {
  const _Island({
    required this.progress,
    required this.selected,
    required this.onPressed,
  });

  final LevelProgress progress;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Pressable(
      onPressed: onPressed,
      color: selected ? palette.accent : palette.surfaceMuted,
      radius: VoyageMap.islandSize / 2,
      selected: selected,
      child: ProgressRing(
        value: progress.share,
        size: VoyageMap.islandSize,
        thickness: 6,
        color: palette.highlight,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'HSK ${progress.level}',
              style: AppText.title(context).copyWith(
                fontSize: 16,
                color: selected ? palette.onAccent : palette.text,
              ),
            ),
            Text(
              '${(progress.share * 100).floor()}%',
              style: AppText.muted(context).copyWith(
                color: selected ? palette.onAccent : palette.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoutePainter extends CustomPainter {
  const _RoutePainter({required this.color});

  static const int dashes = 56;

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (var index = 0; index < dashes; index += 1) {
      final from = VoyageMap.routePoint(index / dashes, size);
      final to = VoyageMap.routePoint((index + 0.45) / dashes, size);
      canvas.drawLine(from, to, paint);
    }
  }

  @override
  bool shouldRepaint(_RoutePainter previous) {
    return previous.color != color;
  }
}
