import 'package:material_ui/material_ui.dart';

import '../theme/app_motion.dart';
import '../theme/app_theme_data.dart';
import '../theme/folder_colors.dart';
import '../theme/palette.dart';
import 'pressable.dart';

class FolderCard extends StatefulWidget {
  const FolderCard({
    super.key,
    required this.sheet,
    required this.title,
    required this.description,
    required this.onPressed,
    this.colors,
    this.emblem,
    this.share,
    this.showsPinyin = false,
    this.textPadding = const EdgeInsets.fromLTRB(20, 16, 20, 16),
  });

  static const double height = 184;
  static const double pocketHeight = 108;

  final String sheet;
  final String title;
  final String description;
  final VoidCallback onPressed;
  final FolderColors? colors;
  final CustomPainter? emblem;
  final double? share;
  final bool showsPinyin;
  final EdgeInsets textPadding;

  @override
  State<FolderCard> createState() {
    return _FolderCardState();
  }
}

class _FolderCardState extends State<FolderCard> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final colors = widget.colors ?? palette.paper(0);
    return SizedBox(
      height: FolderCard.height,
      child: Pressable(
        semanticLabel: '${widget.title}, ${widget.description}',
        color: Colors.transparent,
        radius: 28,
        onPressed: widget.onPressed,
        onHover: (value) {
          setState(() {
            _open = value;
          });
        },
        child: ExcludeSemantics(
          child: Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(
                painter: _FolderPainter(
                  color: colors.folder,
                  shade: palette.shade,
                ),
              ),
              _Sheet(
                open: _open,
                top: 26,
                rise: 9,
                angle: 0.03,
                color: Color.lerp(colors.sheet, colors.folder, 0.22)!,
                shade: palette.shade,
              ),
              _Sheet(
                open: _open,
                top: 33,
                rise: 13,
                angle: -0.02,
                color: colors.sheet,
                shade: palette.shade,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.topLeft,
                  child: Text(
                    widget.sheet,
                    maxLines: 1,
                    style:
                        (widget.showsPinyin
                                ? AppText.pinyin(context, size: 20)
                                : AppText.hanzi(context, size: 22))
                            .copyWith(color: colors.onSheet),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: FolderCard.pocketHeight,
                child: CustomPaint(
                  painter: _PocketPainter(
                    color: colors.pocket,
                    edge: colors.folder,
                    shade: palette.shade,
                  ),
                ),
              ),
              if (widget.emblem != null)
                Positioned.fill(child: CustomPaint(painter: widget.emblem)),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: FolderCard.pocketHeight,
                child: Padding(
                  padding: widget.textPadding,
                  child: _FolderText(
                    title: widget.title,
                    description: widget.description,
                    colors: colors,
                    share: widget.share,
                    hasEmblem: widget.emblem != null,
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

class _FolderText extends StatelessWidget {
  const _FolderText({
    required this.title,
    required this.description,
    required this.colors,
    required this.share,
    required this.hasEmblem,
  });

  final String title;
  final String description;
  final FolderColors colors;
  final double? share;
  final bool hasEmblem;

  @override
  Widget build(BuildContext context) {
    final share = this.share;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _FolderTitle(
          title: title,
          lines: hasEmblem ? 2 : 1,
          color: colors.onPocket,
        ),
        const Spacer(),
        Text(
          description,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppText.muted(context)
              .copyWith(color: colors.onPocket.withValues(alpha: 0.86)),
        ),
        if (share != null) ...[
          const SizedBox(height: 7),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: share,
              minHeight: 5,
              color: colors.onPocket,
              backgroundColor: colors.onPocket.withValues(alpha: 0.18),
            ),
          ),
        ],
      ],
    );
  }
}

class _FolderTitle extends StatelessWidget {
  const _FolderTitle({
    required this.title,
    required this.lines,
    required this.color,
  });

  static const List<double> _sizes = [20, 18.5, 17, 15.5];

  final String title;
  final int lines;
  final Color color;

  bool _fits(BuildContext context, TextStyle style, double width) {
    final painter = TextPainter(
      text: TextSpan(text: title, style: style),
      maxLines: lines,
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: width);
    final fits = !painter.didExceedMaxLines;
    painter.dispose();
    return fits;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, limits) {
        final styles = [
          for (final size in _sizes)
            AppText.heading(
              context,
              size: size,
            ).copyWith(height: 1.15, color: color),
        ];
        return Text(
          title,
          maxLines: lines,
          overflow: TextOverflow.ellipsis,
          style: styles.firstWhere(
            (style) {
              return _fits(context, style, limits.maxWidth);
            },
            orElse: () {
              return styles.last;
            },
          ),
        );
      },
    );
  }
}

class _Sheet extends StatelessWidget {
  const _Sheet({
    required this.open,
    required this.top,
    required this.rise,
    required this.angle,
    required this.color,
    required this.shade,
    this.child,
  });

  final bool open;
  final double top;
  final double rise;
  final double angle;
  final Color color;
  final Color shade;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return AnimatedPositioned(
      duration: AppMotion.hover,
      curve: AppMotion.arrive,
      left: 15,
      right: 15,
      top: open ? top - rise : top,
      height: 80,
      child: AnimatedRotation(
        turns: (open ? angle * 1.8 : angle) / 6.283,
        duration: AppMotion.hover,
        curve: AppMotion.arrive,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 9, 16, 0),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: shade.withValues(alpha: 0.18),
                blurRadius: 8,
                offset: const Offset(0, -1),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

class _FolderPainter extends CustomPainter {
  const _FolderPainter({required this.color, required this.shade});

  static const double _tab = 18;

  final Color color;
  final Color shade;

  @override
  void paint(Canvas canvas, Size size) {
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
    final shape = Path.combine(PathOperation.union, outline, tab);
    canvas.drawPath(
      shape,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(color, Colors.white, 0.14)!, color],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(_FolderPainter previous) {
    return previous.color != color;
  }
}

class _PocketPainter extends CustomPainter {
  const _PocketPainter({
    required this.color,
    required this.edge,
    required this.shade,
  });

  final Color color;
  final Color edge;
  final Color shade;

  @override
  void paint(Canvas canvas, Size size) {
    final area = Offset.zero & size;
    final pocket = RRect.fromRectAndRadius(area, const Radius.circular(26));
    canvas
      ..drawRRect(
        pocket.shift(const Offset(0, -4)),
        Paint()
          ..color = shade.withValues(alpha: 0.24)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      )
      ..drawRRect(
        pocket,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color.lerp(color, Colors.white, 0.16)!, color],
          ).createShader(area),
      )
      ..save()
      ..clipRRect(pocket);
    final wave = Path()..moveTo(size.width * 0.42, size.height);
    for (var ring = 0; ring < 3; ring += 1) {
      for (var column = 0; column < 4; column += 1) {
        final center = Offset(size.width - 18 - column * 44.0, size.height + 8);
        wave.addOval(Rect.fromCircle(center: center, radius: 22 - ring * 7));
      }
    }
    canvas
      ..drawPath(
        wave,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = edge.withValues(alpha: 0.4),
      )
      ..drawRRect(
        pocket.deflate(0.8),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = Colors.white.withValues(alpha: 0.22),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_PocketPainter previous) {
    return previous.color != color || previous.edge != edge;
  }
}

class FolderGrid extends StatelessWidget {
  const FolderGrid({super.key, required this.folders, this.widestFolder = 270});

  final List<FolderCard> folders;
  final double widestFolder;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      clipBehavior: Clip.none,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: widestFolder,
        mainAxisExtent: FolderCard.height,
        mainAxisSpacing: 18,
        crossAxisSpacing: 18,
      ),
      itemCount: folders.length,
      itemBuilder: (context, index) {
        return folders[index];
      },
    );
  }
}
