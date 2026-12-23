import 'package:material_ui/material_ui.dart';

import '../../domain/progress_book.dart';
import '../../domain/word.dart';
import '../../domain/word_list.dart';
import '../plural.dart';
import '../study_scope.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../widgets/pressable.dart';
import '../widgets/word_details.dart';
import 'training_screen.dart';

Future<void> openWordList(BuildContext context, WordList list) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (context) {
        return WordListScreen(list: list);
      },
    ),
  );
}

enum WordFilter {
  all('Все слова'),
  fresh('Новые'),
  learning('Изучаю'),
  mastered('Выученные');

  const WordFilter(this.title);

  final String title;
}

class WordListScreen extends StatefulWidget {
  const WordListScreen({super.key, required this.list});

  final WordList list;

  @override
  State<WordListScreen> createState() {
    return _WordListScreenState();
  }
}

class _WordListScreenState extends State<WordListScreen> {
  WordFilter _filter = WordFilter.all;

  bool _matches(WordStatus status) {
    switch (_filter) {
      case WordFilter.all:
        return true;
      case WordFilter.fresh:
        return status == WordStatus.fresh;
      case WordFilter.learning:
        return status == WordStatus.learning;
      case WordFilter.mastered:
        return status == WordStatus.learned || status == WordStatus.known;
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final controller = StudyScope.of(context);
    final words = widget.list.words.where((word) {
      return _matches(controller.statusOf(word));
    }).toList();
    return Scaffold(
      body: Column(
        children: [
          _ListHeader(list: widget.list),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 900),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(28, 20, 28, 12),
                      child: Row(
                        children: [
                          for (final filter in WordFilter.values) ...[
                            ChoicePill(
                              label: filter.title,
                              selected: filter == _filter,
                              onPressed: () {
                                setState(() {
                                  _filter = filter;
                                });
                              },
                            ),
                            const SizedBox(width: 8),
                          ],
                          const Spacer(),
                          Text(
                            wordsCount(words.length),
                            style: AppText.muted(context),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: words.isEmpty
                          ? _EmptyFilter(filter: _filter)
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(28, 0, 28, 32),
                              itemCount: words.length,
                              separatorBuilder: (context, index) {
                                return Divider(height: 1, color: palette.track);
                              },
                              itemBuilder: (context, index) {
                                return _WordRow(word: words[index]);
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyFilter extends StatelessWidget {
  const _EmptyFilter({required this.filter});

  final WordFilter filter;

  String get _message {
    switch (filter) {
      case WordFilter.all:
        return 'В этом списке нет слов.';
      case WordFilter.fresh:
        return 'Новых слов не осталось.';
      case WordFilter.learning:
        return 'Начатых слов нет.';
      case WordFilter.mastered:
        return 'Здесь появятся слова после первого урока.';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Center(child: Text(_message, style: AppText.muted(context)));
  }
}

class _ListHeader extends StatelessWidget {
  const _ListHeader({required this.list});

  final WordList list;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final controller = StudyScope.of(context);
    final favourite = controller.isFavourite(list);
    final plan = controller.listPlan(list);
    final mastered = controller.masteredIn(list);
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [palette.header, palette.headerEnd],
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(36)),
      ),
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
      child: Row(
        children: [
          RoundIconButton(
            icon: Icons.arrow_back_rounded,
            tooltip: 'Назад',
            color: palette.surface,
            foreground: palette.text,
            onPressed: () {
              Navigator.of(context).pop();
            },
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  list.title,
                  style: AppText.display(
                    context,
                    size: 26,
                  ).copyWith(color: palette.onHeader),
                ),
                const SizedBox(height: 6),
                Text(
                  'HSK ${list.level} · выучено $mastered '
                  'из ${list.words.length}',
                  style: AppText.body(context)
                      .copyWith(color: palette.onHeader),
                ),
              ],
            ),
          ),
          RoundIconButton(
            icon: favourite ? Icons.star_rounded : Icons.star_border_rounded,
            tooltip: favourite ? 'Убрать из избранного' : 'В избранное',
            color: favourite ? palette.highlight : palette.surface,
            foreground: favourite ? palette.onHighlight : palette.text,
            onPressed: () {
              controller.toggleFavourite(list);
            },
          ),
          const SizedBox(width: 14),
          if (!plan.isEmpty)
            PillButton(
              label: 'Учить значение',
              icon: Icons.bolt_rounded,
              color: palette.strong,
              foreground: palette.onStrong,
              onPressed: () {
                openTraining(context, title: list.title, plan: plan);
              },
            ),
        ],
      ),
    );
  }
}

class _WordRow extends StatelessWidget {
  const _WordRow({required this.word});

  final Word word;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final status = StudyScope.of(context).statusOf(word);
    final mastered = status == WordStatus.learned || status == WordStatus.known;
    return Pressable(
      color: palette.background,
      radius: 14,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      onPressed: () {
        showWordDialog(context, word);
      },
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(word.hanzi, style: AppText.hanzi(context, size: 30)),
                const SizedBox(height: 2),
                Text(
                  word.gloss,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.muted(context),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Text(word.pinyin, style: AppText.body(context)),
          const SizedBox(width: 20),
          SizedBox(
            width: 76,
            child: Text(
              statusTitle(status),
              textAlign: TextAlign.right,
              style: AppText.muted(context).copyWith(
                color: mastered ? palette.text : palette.textMuted,
                fontWeight: mastered ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
