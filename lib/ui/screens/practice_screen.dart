import 'package:material_ui/material_ui.dart';

import '../../app/study_controller.dart';
import '../../domain/practice/practice_log.dart';
import '../practice/exam_screen.dart';
import '../practice/gap_screen.dart';
import '../practice/phrase_screen.dart';
import '../practice/speaking_screen.dart';
import '../practice/tone_pair_map.dart';
import '../practice/tone_pairs_screen.dart';
import '../plural.dart';
import '../study_scope.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../theme/paper_depth.dart';
import '../widgets/level_picker.dart';
import '../widgets/paper_cover.dart';
import '../widgets/pressable.dart';
import '../widgets/section_title.dart';
import '../widgets/sun_button.dart';
import 'training_screen.dart';

class PracticeScreen extends StatefulWidget {
  const PracticeScreen({super.key});

  @override
  State<PracticeScreen> createState() {
    return _PracticeScreenState();
  }
}

class _PracticeScreenState extends State<PracticeScreen> {
  int? _level;

  @override
  Widget build(BuildContext context) {
    final controller = StudyScope.of(context);
    final level = _level ?? controller.settings.targetLevel;
    return PageBody(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Практика',
                style: AppText.display(context, size: 32),
              ),
            ),
            LevelPicker(
              levels: StudyController.levels,
              selected: level,
              onSelect: (value) {
                setState(() {
                  _level = value;
                });
              },
            ),
          ],
        ),
        const SizedBox(height: 20),
        _TonePairsCard(level: level),
        const SizedBox(height: 18),
        _TrainerGrid(cards: _cards(context, controller, level)),
      ],
    );
  }

  static String _score(PracticeCount count) {
    if (count.answers == 0) {
      return 'ещё не пробовали';
    }
    return 'верно ${count.passed} из ${count.answers}';
  }

  static String _hardNote(int hard) {
    if (hard == 0) {
      return 'пока пусто';
    }
    return wordsCount(hard);
  }

  List<_TrainerCard> _cards(
    BuildContext context,
    StudyController controller,
    int level,
  ) {
    final log = controller.practiceLog;
    final best = controller.bestExam(level);
    final hard = controller.hardWords();
    return [
      _TrainerCard(
        sign: '序',
        paper: 1,
        title: 'Собери фразу',
        description: 'Перевод есть, слова перемешаны. Поставь их по порядку.',
        note: _score(log.of(PracticeKind.phrase)),
        onPressed: () {
          openPhrases(context, level: level);
        },
      ),
      _TrainerCard(
        sign: '听',
        paper: 2,
        title: 'Диктант',
        description: 'Послушай фразу и собери её из карточек.',
        note: _score(log.of(PracticeKind.hearing)),
        onPressed: () {
          openPhrases(context, level: level, byEar: true);
        },
      ),
      _TrainerCard(
        sign: '说',
        paper: 3,
        title: 'Скажи фразу',
        description: 'Прочитай предложение вслух. Оценку получит каждый слог.',
        note: _score(log.of(PracticeKind.speaking)),
        onPressed: () {
          openSpeaking(context, level: level);
        },
      ),
      _TrainerCard(
        sign: '填',
        paper: 4,
        title: 'Вставь слово',
        description: 'В предложении не хватает слова. Выбери одно из четырёх.',
        note: _score(log.of(PracticeKind.gap)),
        onPressed: () {
          openGaps(context, level: level);
        },
      ),
      _TrainerCard(
        sign: '考',
        paper: 0,
        title: 'Пробный HSK $level',
        description: '25 вопросов, 15 минут, слух, чтение и порядок слов.',
        note: best == 0 ? 'ещё не пробовали' : 'лучший балл $best из 100',
        onPressed: () {
          openExam(context, level: level);
        },
      ),
      _TrainerCard(
        sign: '难',
        paper: 1,
        title: 'Трудные слова',
        description: 'Слова, в которых ты ошибаешься чаще всего.',
        note: _hardNote(hard.length),
        onPressed: hard.isEmpty
            ? null
            : () {
                openTraining(
                  context,
                  title: 'Трудные слова',
                  plan: controller.hardPlan(),
                );
              },
      ),
    ];
  }
}

class _TonePairsCard extends StatelessWidget {
  const _TonePairsCard({required this.level});

  final int level;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final paper = palette.paper(3);
    final trainer = StudyScope.of(context).practice.tonePairs(level);
    final weakest = trainer.weakest;
    return PaperCover(
      paper: paper,
      sign: '声',
      signSize: 330,
      signPlace: const Alignment(-0.2, 0.1),
      waveHeight: 90,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(30, 28, 22, 22),
        child: Row(
          children: [
            Expanded(
              flex: 9,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Пары тонов',
                    style: AppText.display(
                      context,
                      size: 32,
                    ).copyWith(color: paper.onPocket),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Чаще всего слово состоит из двух слогов, и тоны в нём '
                    'звучат слитно. Послушай и угадай оба. Слабые пары '
                    'попадаются чаще.',
                    style: AppText.body(context)
                        .copyWith(color: paper.onPocket),
                  ),
                  const SizedBox(height: 24),
                  SunButton(
                    label: 'Слушать',
                    onPressed: () {
                      openTonePairs(context, level: level);
                    },
                  ),
                  if (weakest != null) ...[
                    const SizedBox(height: 14),
                    Text(
                      'Слабее всего сейчас пара $weakest.',
                      style: AppText.body(context)
                          .copyWith(color: paper.onPocket),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 26),
            Expanded(
              flex: 11,
              child: PaperSheet(
                radius: 26,
                padding: const EdgeInsets.fromLTRB(8, 16, 16, 12),
                child: TonePairMap(
                  trainer: trainer,
                  onSelected: (pair) {
                    openTonePairs(context, level: level, only: pair);
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrainerGrid extends StatelessWidget {
  const _TrainerGrid({required this.cards});

  final List<_TrainerCard> cards;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      clipBehavior: Clip.none,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 360,
        mainAxisExtent: _TrainerCard.height,
        mainAxisSpacing: 18,
        crossAxisSpacing: 18,
      ),
      itemCount: cards.length,
      itemBuilder: (context, index) {
        return cards[index];
      },
    );
  }
}

class _TrainerCard extends StatelessWidget {
  const _TrainerCard({
    required this.sign,
    required this.paper,
    required this.title,
    required this.description,
    required this.note,
    required this.onPressed,
  });

  static const double height = 208;

  final String sign;
  final int paper;
  final String title;
  final String description;
  final String note;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final paper = Palette.of(context).paper(this.paper);
    return Pressable(
      semanticLabel: '$title, $description $note',
      color: paper.pocket,
      radius: 30,
      depth: PaperDepth.card,
      onPressed: onPressed,
      child: ExcludeSemantics(
        child: PaperCover(
          paper: paper,
          sign: sign,
          radius: 0,
          signSize: 190,
          signPlace: const Alignment(1.2, 1.4),
          waveHeight: 70,
          depth: PaperDepth.flat,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 22, 24, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppText.heading(
                    context,
                    size: 23,
                  ).copyWith(color: paper.onPocket),
                ),
                const SizedBox(height: 8),
                Text(
                  description,
                  style: AppText.body(context)
                      .copyWith(height: 1.35, color: paper.onPocket),
                ),
                const Spacer(),
                Text(
                  note,
                  style: AppText.muted(context).copyWith(
                    fontWeight: FontWeight.w700,
                    color: paper.onPocket,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
