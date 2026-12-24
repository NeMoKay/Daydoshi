import 'package:material_ui/material_ui.dart';

import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../theme/paper_depth.dart';
import '../theme/topic_look.dart';

class TopicTile extends StatelessWidget {
  const TopicTile({super.key, required this.look, this.size = 60});

  final TopicLook look;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final paper = palette.paper(look.paper);
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(paper.pocket, Colors.white, 0.22)!,
              paper.pocket,
            ],
          ),
          borderRadius: BorderRadius.circular(size * 0.3),
          boxShadow: PaperShadow.of(palette, PaperDepth.low),
        ),
        child: Text(
          look.sign,
          style: TextStyle(
            fontFamily: AppFonts.chinese,
            fontFamilyFallback: AppFonts.fallback,
            fontSize: size * 0.6,
            height: 1.1,
            color: paper.onPocket,
          ),
        ),
      ),
    );
  }
}
