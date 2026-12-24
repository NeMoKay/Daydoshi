import 'package:material_ui/material_ui.dart';

import '../../domain/word_collection.dart';
import '../theme/app_theme_data.dart';
import '../theme/folder_colors.dart';
import 'collection_emblem.dart';

class CollectionLook {
  const CollectionLook({
    required this.sheet,
    required this.motto,
    required this.translation,
    required this.colors,
    required this.folder,
    required this.banner,
    this.textPadding = const EdgeInsets.fromLTRB(20, 16, 20, 14),
  });

  static const CollectionLook _naruto = CollectionLook(
    sheet: '忍者  火影  拉面',
    motto: '永远不放弃！',
    translation: 'Никогда не сдаваться!',
    colors: FolderColors(
      folder: Color(0xFFDD6A12),
      pocket: Color(0xFFF6871F),
      onPocket: Color(0xFF17203F),
      sheet: Color(0xFFFFF3DF),
      onSheet: Color(0xFF17203F),
    ),
    folder: _paintHeadband,
    banner: _paintWideHeadband,
    textPadding: EdgeInsets.fromLTRB(20, 48, 20, 12),
  );

  static const CollectionLook _onePiece = CollectionLook(
    sheet: '海贼  船长',
    motto: '伙伴们，出发！',
    translation: 'Друзья, отправляемся!',
    colors: FolderColors(
      folder: Color(0xFF9E121B),
      pocket: Color(0xFFC61F2A),
      onPocket: Color(0xFFFFFFFF),
      sheet: Color(0xFFF4DFAC),
      onSheet: Color(0xFF3A2410),
    ),
    folder: _paintHat,
    banner: _paintWideHat,
  );

  static const CollectionLook _sales = CollectionLook(
    sheet: '客户  合同',
    motto: '先听客户，再谈价格',
    translation: 'Сначала послушай клиента, потом говори о цене',
    colors: FolderColors(
      folder: Color(0xFF172943),
      pocket: Color(0xFF223B60),
      onPocket: Color(0xFFFFFFFF),
      sheet: Color(0xFFFFFFFF),
      onSheet: Color(0xFF172943),
    ),
    folder: _paintSuit,
    banner: _paintWideSuit,
    textPadding: EdgeInsets.fromLTRB(20, 16, 92, 14),
  );

  final String sheet;
  final String motto;
  final String translation;
  final FolderColors colors;
  final void Function(Canvas canvas, Size size) folder;
  final void Function(Canvas canvas, Size size) banner;
  final EdgeInsets textPadding;

  static CollectionLook of(WordCollection collection) {
    switch (collection.code) {
      case 'naruto':
        return _naruto;
      case 'onepiece':
        return _onePiece;
      default:
        return _sales;
    }
  }

  static void _paintHeadband(Canvas canvas, Size size) {
    const HeadbandEmblem().draw(canvas, Rect.fromLTWH(0, 72, size.width, 42));
  }

  static void _paintWideHeadband(Canvas canvas, Size size) {
    const HeadbandEmblem(
      hasLooseEnd: true,
    ).draw(canvas, Rect.fromLTWH(size.width * 0.5, 34, size.width * 0.5, 64));
  }

  static void _paintHat(Canvas canvas, Size size) {
    const StrawHatEmblem(angle: 0.2)
        .draw(canvas, Rect.fromLTWH(size.width - 132, 6, 128, 74));
  }

  static void _paintWideHat(Canvas canvas, Size size) {
    const StrawHatEmblem(angle: 0.12)
        .draw(canvas, Rect.fromLTWH(size.width - 212, 16, 176, 102));
  }

  static void _paintSuit(Canvas canvas, Size size) {
    const ChartEmblem().draw(
      canvas,
      Rect.fromLTWH(size.width - 86, 38, 56, 38),
    );
    const SuitEmblem().draw(
      canvas,
      Rect.fromLTWH(size.width - 100, 76, 84, 100),
    );
  }

  static void _paintWideSuit(Canvas canvas, Size size) {
    const ChartEmblem().draw(
      canvas,
      Rect.fromLTWH(size.width - 290, 34, 104, 66),
    );
    const SuitEmblem().draw(
      canvas,
      Rect.fromLTWH(size.width - 150, 0, 112, 130),
    );
  }
}

class EmblemPainter extends CustomPainter {
  const EmblemPainter(this.draw);

  final void Function(Canvas canvas, Size size) draw;

  @override
  void paint(Canvas canvas, Size size) {
    draw(canvas, size);
  }

  @override
  bool shouldRepaint(EmblemPainter previous) {
    return previous.draw != draw;
  }
}

class CollectionBanner extends StatelessWidget {
  const CollectionBanner({super.key, required this.look});

  static const double height = 132;

  final CollectionLook look;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: look.colors.pocket,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(painter: EmblemPainter(look.banner)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  look.motto,
                  style: AppText.hanzi(
                    context,
                    size: 30,
                  ).copyWith(color: look.colors.onPocket),
                ),
                const SizedBox(height: 4),
                Text(
                  look.translation,
                  style: AppText.body(context).copyWith(
                    color: look.colors.onPocket.withValues(alpha: 0.85),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
