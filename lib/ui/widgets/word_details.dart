import 'package:material_ui/material_ui.dart';

import '../../domain/progress_book.dart';
import '../../domain/word.dart';
import '../lesson/meaning_card.dart';
import '../study_scope.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import 'example_card.dart';
import 'level_badge.dart';
import 'list_actions.dart';
import 'neutral_note.dart';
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

class StudyWordPanel extends StatelessWidget {
  const StudyWordPanel({super.key, required this.word});

  final Word word;

  @override
  Widget build(BuildContext context) {
    final controller = StudyScope.of(context);
    final status = controller.statusOf(word);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            WordSound(word: word, size: 20),
            if (!word.isOwn) LevelBadge(level: word.level),
            Text(statusTitle(status), style: AppText.muted(context)),
          ],
        ),
        NeutralNote(word: word),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: SelectableText(word.gloss, style: AppText.title(context)),
        ),
        const SizedBox(height: 18),
        WordButtons(word: word),
        const SizedBox(height: 18),
        for (final example in controller.examplesFor(word))
          ExampleCard(example: example, word: word),
      ],
    );
  }
}

class WordButtons extends StatelessWidget {
  const WordButtons({super.key, required this.word});

  final Word word;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final controller = StudyScope.of(context);
    final status = controller.statusOf(word);
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        PillButton(
          label: 'В список',
          icon: AppIcons.plus,
          color: palette.surfaceMuted,
          foreground: palette.text,
          compact: true,
          onPressed: () {
            addWordToList(context, word);
          },
        ),
        if (status == WordStatus.known)
          PillButton(
            label: 'Вернуть в изучение',
            icon: AppIcons.arrowCounterClockwise,
            color: palette.surfaceMuted,
            foreground: palette.text,
            compact: true,
            onPressed: () {
              controller.setKnown(word, known: false);
            },
          ),
        if (status == WordStatus.fresh || status == WordStatus.learning)
          PillButton(
            label: 'Уже знаю',
            icon: AppIcons.check,
            color: palette.surfaceMuted,
            foreground: palette.text,
            compact: true,
            onPressed: () {
              controller.setKnown(word, known: true);
            },
          ),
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(36)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(28, 24, 24, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: SelectableText(
                          word.hanzi,
                          style: AppText.hanzi(context, size: 72),
                        ),
                      ),
                    ),
                    RoundIconButton(
                      icon: AppIcons.x,
                      tooltip: 'Закрыть',
                      color: palette.surfaceMuted,
                      foreground: palette.text,
                      onPressed: () {
                        Navigator.of(context).pop();
                      },
                    ),
                  ],
                ),
                if (word.traditional != word.hanzi)
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: SelectableText(
                      'Традиционные: ${word.traditional}',
                      style: AppText.muted(context),
                    ),
                  ),
                const SizedBox(height: 8),
                StudyWordPanel(word: word),
              ],
            ),
          ),
        ),
      );
    },
  );
}
