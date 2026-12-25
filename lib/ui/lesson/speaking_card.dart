import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../domain/pronunciation.dart';
import '../../domain/syllable.dart';
import '../../domain/word.dart';
import '../services_scope.dart';
import '../speaking/microphone_button.dart';
import '../speaking/score_summary.dart';
import '../speaking/voice_check.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../widgets/tone_shape.dart';
import 'meaning_card.dart';

class SpeakingCard extends StatefulWidget {
  const SpeakingCard({
    super.key,
    required this.word,
    required this.coach,
    required this.stage,
    required this.onHeard,
  });

  final Word word;
  final PronunciationCoach coach;
  final int stage;
  final ValueChanged<bool> onHeard;

  @override
  State<SpeakingCard> createState() {
    return _SpeakingCardState();
  }
}

class _SpeakingCardState extends State<SpeakingCard> {
  VoiceCheck? _check;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _check ??= VoiceCheck(
      coach: widget.coach,
      speaker: ServicesScope.of(context).speaker,
      invitation: 'Нажми и скажи слово',
      onHeard: (report) {
        widget.onHeard(report.isGood);
      },
    );
  }

  @override
  void dispose() {
    _check?.dispose();
    super.dispose();
  }

  List<Syllable> get _expected {
    final syllables = Syllable.split(
      widget.word.pinyin,
      count: widget.word.characters.length,
    );
    return Syllable.spoken(widget.word.hanzi, syllables);
  }

  @override
  Widget build(BuildContext context) {
    final check = _check!;
    return ListenableBuilder(
      listenable: check,
      builder: (context, child) {
        final report = check.report;
        return Column(
          children: [
            Expanded(
              child: report == null
                  ? LessonCardText(
                      word: widget.word,
                      glossFirst: true,
                      showsGloss: true,
                      showsHanzi: widget.stage >= 1,
                      showsPinyin: widget.stage >= 2,
                    )
                  : _Report(word: widget.word, report: report),
            ),
            MicrophoneButton(
              check: check,
              tooltip: 'Сказать слово',
              sampleAsset: SpeechAssets.word(widget.word),
              sampleLabel: widget.word.pinyin,
              onPressed: () {
                check.toggle(_expected);
              },
            ),
          ],
        );
      },
    );
  }
}

class _Report extends StatelessWidget {
  const _Report({required this.word, required this.report});

  final Word word;
  final PronunciationReport report;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(26, 20, 26, 6),
        child: Column(
          children: [
            ScoreSummary(report: report),
            const SizedBox(height: 10),
            _ScoredWord(word: word, report: report),
            const SizedBox(height: 8),
            Text(
              word.gloss,
              textAlign: TextAlign.center,
              style: AppText.body(context),
            ),
            if (report.advice.isNotEmpty) ...[
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: palette.cardMark,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  report.advice.join('\n'),
                  style: AppText.body(context),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TonePair extends StatelessWidget {
  const _TonePair({required this.score});

  final SyllableScore score;

  String _title(int tone) {
    if (!score.hasRightTone) {
      return 'нужно';
    }
    if (tone == Syllable.neutralTone) {
      return 'нейтральный';
    }
    return 'тон';
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final expected = score.expected.tone;
    final heard = score.heard?.tone;
    return Row(
      children: [
        _NamedTone(
          title: _title(expected),
          tone: expected,
          color: palette.toneColor(expected),
        ),
        if (!score.hasRightTone && heard != null) ...[
          const SizedBox(width: 14),
          _NamedTone(
            title: 'слышно',
            tone: heard,
            color: palette.toneColor(heard),
          ),
        ],
      ],
    );
  }
}

class _NamedTone extends StatelessWidget {
  const _NamedTone({
    required this.title,
    required this.tone,
    required this.color,
  });

  final String title;
  final int tone;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ToneShape(tone: tone, color: color, size: const Size(40, 28)),
        const SizedBox(height: 2),
        Text(title, style: AppText.muted(context).copyWith(fontSize: 12)),
      ],
    );
  }
}

class _ScoredWord extends StatelessWidget {
  const _ScoredWord({required this.word, required this.report});

  final Word word;
  final PronunciationReport report;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final characters = word.characters;
    final scores = report.syllables;
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var index = 0; index < scores.length; index += 1)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Column(
                children: [
                  Text(
                    index < characters.length ? characters[index] : '',
                    style: AppText.hanzi(context, size: 48),
                  ),
                  Container(
                    width: 58,
                    height: 4,
                    margin: const EdgeInsets.only(top: 4, bottom: 6),
                    decoration: BoxDecoration(
                      color: scoreColor(palette, scores[index].total),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Row(
                    children: [
                      Text(
                        scores[index].expected.text,
                        style: AppText.pinyin(context, size: 18),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${scores[index].total}',
                        style: AppText.muted(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  _TonePair(score: scores[index]),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
