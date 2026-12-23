import 'package:material_ui/material_ui.dart';

import '../../domain/toned_text.dart';
import '../study_scope.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';

class TonedPinyin extends StatelessWidget {
  const TonedPinyin({
    super.key,
    required this.pinyin,
    required this.size,
    this.count,
  });

  final String pinyin;
  final double size;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final style = AppText.pinyin(context, size: size);
    if (!StudyScope.of(context).settings.colorsTones) {
      return Text(pinyin, style: style);
    }
    final palette = Palette.of(context);
    return Text.rich(
      TextSpan(
        children: [
          for (final piece in TonedText.split(pinyin, count: count))
            TextSpan(
              text: piece.text,
              style: TextStyle(color: palette.toneColor(piece.tone)),
            ),
        ],
      ),
      style: style,
    );
  }
}
