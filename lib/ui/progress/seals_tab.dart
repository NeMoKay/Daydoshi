import 'package:material_ui/material_ui.dart';

import '../../domain/achievements.dart';
import '../../domain/calendar_day.dart';
import '../day_names.dart';
import '../plural.dart';
import '../study_scope.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../theme/paper_depth.dart';
import '../widgets/paper_cover.dart';
import '../widgets/seal_stamp.dart';
import '../widgets/word_list_card.dart';

class SealsTab extends StatefulWidget {
  const SealsTab({super.key});

  @override
  State<SealsTab> createState() {
    return _SealsTabState();
  }
}

class _SealsTabState extends State<SealsTab> {
  bool _asked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_asked) {
      return;
    }
    _asked = true;
    final controller = StudyScope.of(context);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.collectSeals();
    });
  }

  static Achievement? _nearest(StudyFacts facts, Map<String, DateTime> earned) {
    Achievement? nearest;
    var best = 0.0;
    for (final seal in Achievement.all) {
      final share = seal.reached(facts) / seal.goal;
      if (!seal.isSecret &&
          !earned.containsKey(seal.code) &&
          share < 1 &&
          share > best) {
        nearest = seal;
        best = share;
      }
    }
    return nearest;
  }

  @override
  Widget build(BuildContext context) {
    final controller = StudyScope.of(context);
    final facts = controller.facts;
    final earned = controller.seals;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SealsCover(
          earned: earned.length,
          facts: facts,
          nearest: _nearest(facts, earned),
        ),
        for (final group in AchievementGroup.values) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 30, 4, 14),
            child: Semantics(
              header: true,
              child: Text(
                group.title,
                style: AppText.display(context, size: 22),
              ),
            ),
          ),
          _SealGrid(
            seals: [
              for (final seal in Achievement.all)
                if (seal.group == group) seal,
            ],
            facts: facts,
            earned: earned,
          ),
        ],
      ],
    );
  }
}

class _SealsCover extends StatelessWidget {
  const _SealsCover({
    required this.earned,
    required this.facts,
    required this.nearest,
  });

  final int earned;
  final StudyFacts facts;
  final Achievement? nearest;

  @override
  Widget build(BuildContext context) {
    final paper = Palette.of(context).paper(1);
    final nearest = this.nearest;
    final total = Achievement.all.length;
    return PaperCover(
      paper: paper,
      sign: '印',
      signSize: 270,
      signPlace: const Alignment(0.95, 0.2),
      waveHeight: 42,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(32, 28, 32, 30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Собрано $earned из $total',
              style: AppText.display(
                context,
                size: 32,
              ).copyWith(color: paper.onPocket),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: 560,
              child: Text(
                nearest == null
                    ? 'Печать ставится сама, когда условие выполнено.'
                    : 'Ближе всего «${nearest.title}»: '
                          '${nearest.description.toLowerCase()}. '
                          'Пройдено ${groupedNumber(nearest.reached(facts))} '
                          'из ${groupedNumber(nearest.goal)}.',
                style: AppText.body(context).copyWith(color: paper.onPocket),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SealGrid extends StatelessWidget {
  const _SealGrid({
    required this.seals,
    required this.facts,
    required this.earned,
  });

  final List<Achievement> seals;
  final StudyFacts facts;
  final Map<String, DateTime> earned;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      clipBehavior: Clip.none,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 210,
        mainAxisExtent: 232,
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
      ),
      itemCount: seals.length,
      itemBuilder: (context, index) {
        final seal = seals[index];
        return _SealCard(
          seal: seal,
          reached: seal.reached(facts),
          earnedAt: earned[seal.code],
          angle: index.isEven ? -0.05 : 0.045,
        );
      },
    );
  }
}

class _SealCard extends StatelessWidget {
  const _SealCard({
    required this.seal,
    required this.reached,
    required this.earnedAt,
    required this.angle,
  });

  static const double _stamp = 84;

  final Achievement seal;
  final int reached;
  final DateTime? earnedAt;
  final double angle;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final earnedAt = this.earnedAt;
    final hidden = seal.isSecret && earnedAt == null;
    return Semantics(
      container: true,
      label: earnedAt == null
          ? 'Печать ещё не получена'
          : 'Печать получена '
                '${DayNames.withYear(CalendarDay.of(earnedAt))}',
      child: PaperSheet(
        radius: 26,
        depth: earnedAt == null ? PaperDepth.low : PaperDepth.card,
        padding: const EdgeInsets.fromLTRB(14, 18, 14, 14),
        child: Column(
          children: [
            if (earnedAt == null)
              SealStamp(
                text: hidden ? '？' : seal.sign,
                size: _stamp,
                color: palette.surfaceMuted,
                onColor: Color.lerp(palette.surfaceMuted, palette.text, 0.3),
              )
            else
              SealStamp(text: seal.sign, size: _stamp, angle: angle),
            const SizedBox(height: 12),
            Text(
              hidden ? 'Секрет' : seal.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: AppText.title(context).copyWith(height: 1.2),
            ),
            const SizedBox(height: 3),
            Expanded(
              child: Tooltip(
                message: seal.note,
                excludeFromSemantics: true,
                child: Text(
                  hidden ? 'Нужно случайно наткнуться' : seal.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: AppText.muted(context).copyWith(height: 1.25),
                ),
              ),
            ),
            if (earnedAt != null)
              Text(
                DayNames.withYear(CalendarDay.of(earnedAt)),
                style: AppText.muted(context),
              )
            else if (!hidden && seal.goal > 1)
              Row(
                children: [
                  Expanded(
                    child: PaperBar(
                      value: reached / seal.goal,
                      color: palette.accent,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${groupedNumber(reached)} из '
                    '${groupedNumber(seal.goal)}',
                    style: AppText.muted(context)
                        .copyWith(fontSize: 13, height: 1.2),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
