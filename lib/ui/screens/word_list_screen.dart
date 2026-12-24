import 'package:material_ui/material_ui.dart';

import '../../app/study_controller.dart';
import '../../domain/progress_book.dart';
import '../../domain/study_event.dart';
import '../../domain/word.dart';
import '../../domain/word_list.dart';
import '../lesson/meaning_card.dart';
import '../plural.dart';
import '../study_scope.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../theme/paper_depth.dart';
import '../theme/topic_look.dart';
import '../widgets/dialogs.dart';
import '../widgets/list_actions.dart';
import '../widgets/mode_icon.dart';
import '../widgets/neutral_note.dart';
import '../widgets/paper_cover.dart';
import '../widgets/pressable.dart';
import '../widgets/word_details.dart';
import 'story_screen.dart';
import 'training_screen.dart';

Future<void> openWordList(BuildContext context, WordList list) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (context) {
        return WordListScreen(listId: list.id);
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
  const WordListScreen({super.key, required this.listId});

  final String listId;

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
    final list = controller.findList(widget.listId);
    if (list == null) {
      return const Scaffold(body: SizedBox());
    }
    final words = list.words.where((word) {
      return _matches(controller.statusOf(word));
    }).toList();
    final narrow = MediaQuery.sizeOf(context).width < 1040;
    return Scaffold(
      backgroundColor: palette.page,
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: narrow ? 352 : 408,
              child: _ListOverview(list: list),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: PaperSheet(
                radius: 34,
                clips: true,
                child: Column(
                  children: [
                    _FilterRow(
                      filter: _filter,
                      count: words.length,
                      onSelected: (filter) {
                        setState(() {
                          _filter = filter;
                        });
                      },
                    ),
                    Expanded(
                      child: words.isEmpty
                          ? _EmptyList(list: list, filter: _filter)
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
                              itemCount: words.length,
                              itemBuilder: (context, index) {
                                return _WordRow(
                                  key: ValueKey(words[index].id),
                                  word: words[index],
                                  list: list,
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ListOverview extends StatelessWidget {
  const _ListOverview({required this.list});

  final WordList list;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final controller = StudyScope.of(context);
    final look = TopicLook.of(list);
    final paper = palette.paper(look.paper);
    final mastered = controller.masteredIn(list);
    final total = list.words.length;
    return PaperCover(
      paper: paper,
      sign: look.sign,
      signSize: 330,
      signPlace: const Alignment(1.5, 0.9),
      waveHeight: 120,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 22, 24, 24),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: constraints.maxHeight - 46,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _ListToolbar(list: list),
                      const SizedBox(height: 24),
                      Text(
                        list.title,
                        style: AppText.display(
                          context,
                          size: 36,
                        ).copyWith(color: paper.onPocket),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '${list.levelName} · выучено $mastered из $total',
                        style: AppText.body(context)
                            .copyWith(color: paper.onPocket),
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(5),
                        child: LinearProgressIndicator(
                          value: total == 0 ? 0 : mastered / total,
                          minHeight: 9,
                          color: paper.onPocket,
                          backgroundColor: paper.onPocket.withValues(
                            alpha: 0.16,
                          ),
                        ),
                      ),
                      if (list.isOwn) ...[
                        const SizedBox(height: 18),
                        PillButton(
                          label: 'Добавить слова',
                          icon: AppIcons.plus,
                          color: palette.surface,
                          foreground: palette.text,
                          compact: true,
                          onPressed: () {
                            importIntoList(context, list);
                          },
                        ),
                      ],
                      const SizedBox(height: 26),
                    ],
                  ),
                  Column(
                    children: [
                      for (final pair in modeRows)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Row(
                            children: [
                              Expanded(
                                child: _ModeButton(
                                  list: list,
                                  mode: pair.first,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _ModeButton(list: list, mode: pair.last),
                              ),
                            ],
                          ),
                        ),
                      if (list.words.isNotEmpty) _StudyButton(list: list),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

enum _ListAction { rename, reset, delete }

class _ListToolbar extends StatelessWidget {
  const _ListToolbar({required this.list});

  final WordList list;

  Future<void> _run(BuildContext context, _ListAction action) async {
    final controller = StudyScope.of(context);
    final navigator = Navigator.of(context);
    switch (action) {
      case _ListAction.rename:
        final title = await askText(
          context,
          title: 'Переименовать список',
          hint: 'Название',
          action: 'Сохранить',
          initial: list.title,
        );
        if (title != null) {
          controller.renameList(list, title);
        }
      case _ListAction.reset:
        final confirmed = await confirmAction(
          context,
          title: 'Сбросить статистику?',
          description:
              'Все слова списка «${list.title}» снова станут новыми. '
              'Вернуть ответы можно будет только из сохранённого файла.',
          action: 'Сбросить',
        );
        if (confirmed) {
          controller.resetList(list);
        }
      case _ListAction.delete:
        final confirmed = await confirmAction(
          context,
          title: 'Удалить список?',
          description:
              'Список «${list.title}» исчезнет. '
              'Ответы по его словам сохранятся.',
          action: 'Удалить',
        );
        if (confirmed) {
          navigator.pop();
          controller.deleteList(list);
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final controller = StudyScope.of(context);
    final favourite = controller.isFavourite(list);
    return Row(
      children: [
        RoundIconButton(
          icon: AppIcons.x,
          tooltip: 'Назад',
          color: palette.surface,
          foreground: palette.text,
          onPressed: () {
            Navigator.of(context).pop();
          },
        ),
        const Spacer(),
        RoundIconButton(
          icon: AppIcons.starFour,
          tooltip: 'История со словами списка',
          color: palette.highlight,
          foreground: palette.onHighlight,
          onPressed: list.words.isEmpty
              ? null
              : () {
                  openStory(context, list);
                },
        ),
        const SizedBox(width: 8),
        RoundIconButton(
          icon: AppIcons.printer,
          tooltip: 'Сделать прописи в PDF',
          color: palette.surface,
          foreground: palette.text,
          onPressed: list.words.isEmpty
              ? null
              : () {
                  saveWorksheet(context, list);
                },
        ),
        const SizedBox(width: 8),
        RoundIconButton(
          icon: favourite ? AppIcons.check : AppIcons.plus,
          tooltip: favourite ? 'Убрать из избранного' : 'В избранное',
          color: favourite ? palette.strong : palette.surface,
          foreground: favourite ? palette.onStrong : palette.text,
          onPressed: () {
            controller.toggleFavourite(list);
          },
        ),
        const SizedBox(width: 8),
        PopupMenuButton<_ListAction>(
          tooltip: 'Ещё',
          position: PopupMenuPosition.under,
          onSelected: (action) {
            _run(context, action);
          },
          itemBuilder: (context) {
            return [
              if (list.isOwn)
                const PopupMenuItem(
                  value: _ListAction.rename,
                  child: Text('Переименовать'),
                ),
              const PopupMenuItem(
                value: _ListAction.reset,
                child: Text('Сбросить статистику'),
              ),
              if (list.isOwn)
                const PopupMenuItem(
                  value: _ListAction.delete,
                  child: Text('Удалить список'),
                ),
            ];
          },
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: palette.surface,
              shape: BoxShape.circle,
            ),
            child: Icon(AppIcons.dotsThree, color: palette.text),
          ),
        ),
      ],
    );
  }
}

const List<List<StudyMode>> modeRows = [
  [StudyMode.meaning, StudyMode.tones],
  [StudyMode.writing, StudyMode.pronunciation],
];

String modeTitle(StudyMode mode) {
  switch (mode) {
    case StudyMode.meaning:
      return 'Учить значение';
    case StudyMode.tones:
      return 'Учить тоны';
    case StudyMode.writing:
      return 'Тренировать написание';
    case StudyMode.pronunciation:
      return 'Тренировать произношение';
  }
}

void _train(
  BuildContext context,
  StudyController controller,
  WordList list,
  List<StudyMode> modes,
) {
  final plan = controller.listPlan(list, modes: modes);
  openTraining(
    context,
    title: list.title,
    plan: plan.isEmpty ? controller.practicePlan(list, modes: modes) : plan,
  );
}

class _ModeButton extends StatelessWidget {
  const _ModeButton({required this.list, required this.mode});

  static const double _height = 124;

  final WordList list;
  final StudyMode mode;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final controller = StudyScope.of(context);
    final able = list.words.where((word) {
      return controller.supports(word, mode);
    }).toList();
    final mastered = able.where((word) {
      return controller.isMastered(word, mode);
    }).length;
    return Opacity(
      opacity: able.isEmpty ? 0.45 : 1,
      child: Pressable(
        semanticLabel: modeTitle(mode),
        color: palette.surface,
        radius: 24,
        depth: PaperDepth.card,
        onPressed: able.isEmpty
            ? null
            : () {
                _train(context, controller, list, [mode]);
              },
        child: ExcludeSemantics(
          child: SizedBox(
            height: _height,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ModeIcon(mode: mode),
                      const Spacer(),
                      Text(
                        '$mastered/${able.length}',
                        style: AppText.muted(context).copyWith(fontSize: 13),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    modeTitle(mode).replaceFirst(' ', '\n'),
                    style: AppText.body(context).copyWith(
                      fontSize: 15,
                      height: 1.18,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FilterRow extends StatelessWidget {
  const _FilterRow({
    required this.filter,
    required this.count,
    required this.onSelected,
  });

  final WordFilter filter;
  final int count;
  final ValueChanged<WordFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 6),
      child: Row(
        children: [
          PopupMenuButton<WordFilter>(
            tooltip: 'Какие слова показать',
            position: PopupMenuPosition.under,
            onSelected: onSelected,
            itemBuilder: (context) {
              return [
                for (final option in WordFilter.values)
                  PopupMenuItem(value: option, child: Text(option.title)),
              ];
            },
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: palette.surfaceMuted,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(AppIcons.funnel, size: 20, color: palette.text),
                ),
                const SizedBox(width: 10),
                Text(filter.title, style: AppText.body(context)),
              ],
            ),
          ),
          const Spacer(),
          Tooltip(
            message: wordsCount(count),
            child: Container(
              constraints: const BoxConstraints(minWidth: 40),
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: palette.track, width: 1.4),
              ),
              child: Text('$count', style: AppText.body(context)),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyList extends StatelessWidget {
  const _EmptyList({required this.list, required this.filter});

  final WordList list;
  final WordFilter filter;

  String get _message {
    switch (filter) {
      case WordFilter.all:
        return 'Здесь пока нет слов. Добавь их текстом\n'
            'или кнопкой «В список» на вкладке «поиск».';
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
    return Center(
      child: Text(
        _message,
        textAlign: TextAlign.center,
        style: AppText.muted(context),
      ),
    );
  }
}

class _StudyButton extends StatelessWidget {
  const _StudyButton({required this.list});

  final WordList list;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final controller = StudyScope.of(context);
    final plan = controller.listPlan(list);
    return Pressable(
      color: palette.strong,
      radius: 26,
      depth: PaperDepth.lifted,
      padding: const EdgeInsets.symmetric(vertical: 19),
      onPressed: () {
        _train(context, controller, list, controller.settings.lessonModes);
      },
      child: Center(
        child: Text(
          plan.isEmpty ? 'повтор' : 'учить',
          style: AppText.display(
            context,
            size: 19,
          ).copyWith(color: palette.onStrong),
        ),
      ),
    );
  }
}

class _WordRow extends StatefulWidget {
  const _WordRow({super.key, required this.word, required this.list});

  final Word word;
  final WordList list;

  @override
  State<_WordRow> createState() {
    return _WordRowState();
  }
}

class _WordRowState extends State<_WordRow> {
  bool _hovered = false;

  void _hover(bool value) {
    setState(() {
      _hovered = value;
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final controller = StudyScope.of(context);
    final word = widget.word;
    final mastered = controller.isMastered(word);
    return MouseRegion(
      onEnter: (event) {
        _hover(true);
      },
      onExit: (event) {
        _hover(false);
      },
      child: Pressable(
        color: palette.surface,
        radius: 16,
        onPressed: () {
          showWordDialog(context, word);
        },
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 12, 0, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          word.hanzi,
                          style: AppText.hanzi(context, size: 36),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          word.gloss,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body(context).copyWith(fontSize: 15),
                        ),
                      ],
                    ),
                  ),
                  if (_hovered) ...[
                    _RowAction(
                      icon: mastered
                          ? AppIcons.arrowCounterClockwise
                          : AppIcons.check,
                      label: mastered ? 'не знаю' : 'знаю',
                      onPressed: () {
                        controller.setKnown(word, known: !mastered);
                      },
                    ),
                    if (widget.list.isOwn)
                      _RowAction(
                        icon: AppIcons.xSquare,
                        label: 'убрать',
                        onPressed: () {
                          controller.removeFromList(widget.list, word);
                        },
                      ),
                    const SizedBox(width: 10),
                  ],
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      WordSound(word: word, size: 17),
                      NeutralNote(word: word),
                      const SizedBox(height: 4),
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Text(
                          Word.levelName(word.level),
                          style: AppText.muted(context),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            _ProgressLine(share: controller.shareOf(word)),
          ],
        ),
      ),
    );
  }
}

class _RowAction extends StatelessWidget {
  const _RowAction({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Padding(
      padding: const EdgeInsets.only(left: 6),
      child: Pressable(
        semanticLabel: label,
        color: palette.surfaceMuted,
        radius: 16,
        onPressed: onPressed,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        child: ExcludeSemantics(
          child: Column(
            children: [
              Icon(icon, size: 22, color: palette.text),
              Text(label, style: AppText.muted(context).copyWith(fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProgressLine extends StatelessWidget {
  const _ProgressLine({required this.share});

  final double share;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return LinearProgressIndicator(
      value: share,
      minHeight: 2,
      color: palette.rowLine,
      backgroundColor: palette.track,
    );
  }
}
