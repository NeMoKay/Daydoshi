import 'package:material_ui/material_ui.dart';

import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import 'pressable.dart';

class FolderCard extends StatelessWidget {
  const FolderCard({
    super.key,
    required this.sheet,
    required this.title,
    required this.description,
    required this.onPressed,
  });

  static const double height = 184;

  final String sheet;
  final String title;
  final String description;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return SizedBox(
      height: height,
      child: Pressable(
        semanticLabel: '$title, $description',
        color: palette.background.withValues(alpha: 0),
        radius: 28,
        onPressed: onPressed,
        child: ExcludeSemantics(
          child: Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(painter: _FolderPainter(palette.strong)),
              Positioned(
                left: 14,
                right: 14,
                top: 32,
                height: 74,
                child: Transform.rotate(
                  angle: -0.018,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                    decoration: BoxDecoration(
                      color: palette.isDaydoshi
                          ? palette.accent
                          : palette.surface,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      sheet,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.hanzi(context, size: 21).copyWith(
                        color: palette.isDaydoshi
                            ? palette.onAccent
                            : palette.text,
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 108,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
                  decoration: BoxDecoration(
                    color: palette.strong,
                    borderRadius: BorderRadius.circular(26),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.title(context)
                            .copyWith(fontSize: 20, color: palette.onStrong),
                      ),
                      const Spacer(),
                      Text(
                        description,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.muted(context).copyWith(
                          color: palette.onStrong.withValues(alpha: 0.72),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FolderPainter extends CustomPainter {
  const _FolderPainter(this.color);

  static const double _tab = 18;

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final tabWidth = size.width * 0.44;
    final outline = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(0, _tab, size.width, size.height),
          const Radius.circular(26),
        ),
      );
    final tab = Path()
      ..moveTo(0, _tab + 30)
      ..lineTo(0, 22)
      ..quadraticBezierTo(0, 0, 22, 0)
      ..lineTo(tabWidth - 16, 0)
      ..cubicTo(tabWidth, 0, tabWidth, _tab, tabWidth + 18, _tab)
      ..lineTo(tabWidth + 18, _tab + 30)
      ..close();
    canvas.drawPath(Path.combine(PathOperation.union, outline, tab), paint);
  }

  @override
  bool shouldRepaint(_FolderPainter previous) {
    return previous.color != color;
  }
}

class FolderGrid extends StatelessWidget {
  const FolderGrid({super.key, required this.folders});

  final List<FolderCard> folders;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 270,
        mainAxisExtent: FolderCard.height,
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
      ),
      itemCount: folders.length,
      itemBuilder: (context, index) {
        return folders[index];
      },
    );
  }
}
