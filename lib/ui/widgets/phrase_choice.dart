import 'package:material_ui/material_ui.dart';

import '../../domain/word.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../theme/paper_depth.dart';
import 'pressable.dart';

class PhraseChoice extends StatelessWidget {
  const PhraseChoice({
    super.key,
    required this.title,
    required this.words,
    required this.onChosen,
  });

  final String title;
  final List<Word> words;
  final ValueChanged<Word> onChosen;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return PaperSheet(
      radius: 32,
      clips: true,
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(12, 18, 12, 14),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
            child: Text(title, style: AppText.heading(context, size: 18)),
          ),
          for (final word in words)
            Pressable(
              color: palette.surface,
              radius: 20,
              padding: const EdgeInsets.fromLTRB(14, 9, 14, 10),
              onPressed: () {
                onChosen(word);
              },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    word.exampleChinese,
                    style: AppText.hanzi(
                      context,
                      size: 22,
                    ).copyWith(height: 1.35),
                  ),
                  Text(word.exampleTranslation, style: AppText.muted(context)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
