import 'package:material_ui/material_ui.dart';

import '../../domain/word_collection.dart';
import '../../domain/word_list.dart';
import '../scene/lesson_sea.dart';
import '../study_scope.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../widgets/collection_look.dart';
import '../widgets/paper_cover.dart';
import '../widgets/pressable.dart';
import '../widgets/section_title.dart';
import '../widgets/word_list_card.dart';

Future<void> openLevel(BuildContext context, int level) {
  final controller = StudyScope.of(context);
  return _open(
    context,
    CollectionScreen(
      title: 'HSK $level',
      lists: [controller.levelList(level), ...controller.topicLists(level)],
      level: level,
    ),
  );
}

Future<void> openCollection(BuildContext context, WordCollection collection) {
  return _open(
    context,
    CollectionScreen(
      title: collection.title,
      lists: collection.lists,
      look: CollectionLook.of(collection),
    ),
  );
}

Future<void> _open(BuildContext context, Widget screen) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (context) {
        return screen;
      },
    ),
  );
}

class CollectionScreen extends StatelessWidget {
  const CollectionScreen({
    super.key,
    required this.title,
    required this.lists,
    this.look,
    this.level,
  });

  static const List<String> _signs = ['一', '二', '三', '四', '五'];
  static const List<String> _notes = [
    'Первые слова: семья, еда, время, приветствия',
    'Быт: покупки, учёба, дорога, погода',
    'Свободный разговор о простых вещах',
    'Работа, чувства, истории и мнения',
    'Новости, книги и сложные темы',
  ];

  final String title;
  final List<WordList> lists;
  final CollectionLook? look;
  final int? level;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final controller = StudyScope.of(context);
    final look = this.look;
    final level = this.level;
    final everything = lists.first;
    final mastered = controller.masteredIn(everything);
    final total = everything.words.length;
    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 22, 28, 10),
            child: Row(
              children: [
                RoundIconButton(
                  icon: AppIcons.arrowLeft,
                  tooltip: 'Назад',
                  color: palette.surface,
                  foreground: palette.text,
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Text(title, style: AppText.display(context, size: 32)),
                ),
                Text(
                  'выучено $mastered из $total',
                  style: AppText.muted(context),
                ),
              ],
            ),
          ),
          Expanded(
            child: PageBody(
              top: 8,
              children: [
                if (look != null) ...[
                  CollectionBanner(look: look),
                  const SizedBox(height: 18),
                ],
                if (level != null) ...[
                  _LevelBanner(
                    level: level,
                    sign: _signs[level - 1],
                    note: _notes[level - 1],
                    share: total == 0 ? 0 : mastered / total,
                  ),
                  const SizedBox(height: 18),
                ],
                WordListGrid(lists: lists),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LevelBanner extends StatelessWidget {
  const _LevelBanner({
    required this.level,
    required this.sign,
    required this.note,
    required this.share,
  });

  final int level;
  final String sign;
  final String note;
  final double share;

  @override
  Widget build(BuildContext context) {
    final paper = Palette.of(context).paper(level - 1);
    return PaperCover(
      paper: paper,
      sign: sign,
      signSize: 250,
      signPlace: const Alignment(0.94, 0.3),
      waveHeight: 64,
      child: SizedBox(
        height: 148,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 24, 28, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                note,
                style: AppText.heading(
                  context,
                  size: 22,
                ).copyWith(color: paper.onPocket),
              ),
              const Spacer(),
              SizedBox(width: 420, child: VoyageLine(share: share, height: 56)),
            ],
          ),
        ),
      ),
    );
  }
}
