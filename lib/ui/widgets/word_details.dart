import 'package:material_ui/material_ui.dart';

import '../../domain/progress_book.dart';
import '../../domain/word.dart';
import '../study_scope.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import 'level_badge.dart';
import 'pressable.dart';

String statusTitle(WordStatus status) {
  switch (status) {
    case WordStatus.fresh:
      return 'новое';
    case WordStatus.learning:
      return 'изучаю';
    case WordStatus.learned:
      return 'выучено';
    case WordStatus.known:
      return 'знаю';
  }
}

class WordExample extends StatelessWidget {
  const WordExample({super.key, required this.word});

  final Word word;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SelectableText(
          word.exampleChinese,
          style: AppText.hanzi(context, size: 23),
        ),
        const SizedBox(height: 4),
        SelectableText(word.examplePinyin, style: AppText.body(context)),
        const SizedBox(height: 2),
        SelectableText(word.exampleTranslation, style: AppText.muted(context)),
      ],
    );
  }
}

class StudyWordPanel extends StatelessWidget {
  const StudyWordPanel({super.key, required this.word});

  final Word word;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final controller = StudyScope.of(context);
    final status = controller.statusOf(word);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(word.pinyin, style: AppText.title(context)),
            LevelBadge(level: word.level),
            Text(statusTitle(status), style: AppText.muted(context)),
          ],
        ),
        const SizedBox(height: 4),
        Text(word.gloss, style: AppText.body(context)),
        const SizedBox(height: 16),
        WordExample(word: word),
        if (status == WordStatus.known) ...[
          const SizedBox(height: 20),
          PillButton(
            label: 'Вернуть в изучение',
            icon: Icons.replay_rounded,
            color: palette.surfaceMuted,
            foreground: palette.text,
            onPressed: () {
              controller.setKnown(word, known: false);
            },
          ),
        ],
        if (status == WordStatus.fresh || status == WordStatus.learning) ...[
          const SizedBox(height: 20),
          PillButton(
            label: 'Уже знаю',
            icon: Icons.check_rounded,
            color: palette.surfaceMuted,
            foreground: palette.text,
            onPressed: () {
              controller.setKnown(word, known: true);
            },
          ),
        ],
      ],
    );
  }
}

Future<void> showWordDialog(BuildContext context, Word word) {
  final palette = Palette.of(context);
  return showDialog<void>(
    context: context,
    builder: (context) {
      return Dialog(
        backgroundColor: palette.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(32, 24, 24, 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: SelectableText(
                        word.hanzi,
                        style: AppText.hanzi(context, size: 72),
                      ),
                    ),
                    RoundIconButton(
                      icon: Icons.close_rounded,
                      tooltip: 'Закрыть',
                      color: palette.surfaceMuted,
                      foreground: palette.text,
                      onPressed: () {
                        Navigator.of(context).pop();
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                StudyWordPanel(word: word),
              ],
            ),
          ),
        ),
      );
    },
  );
}
