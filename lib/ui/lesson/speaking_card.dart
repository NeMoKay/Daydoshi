import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../domain/pronunciation.dart';
import '../../domain/syllable.dart';
import '../../domain/word.dart';
import '../speaking/microphone_button.dart';
import '../speaking/score_summary.dart';
import '../speaking/voice_check.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../widgets/fading_scroll.dart';
import '../widgets/tone_shape.dart';

class SpeakingCard extends StatelessWidget {
  const SpeakingCard({
    super.key,
    required this.word,
    required this.check,
    required this.face,
  });

  static const double _roomyHeight = 400;

  final Word word;
  final VoiceCheck check;
  final Widget face;

  static List<Syllable> expectedOf(Word word) {
    final syllables = Syllable.split(
      word.pinyin,
      count: word.characters.length,
    );
    return Syllable.spoken(word.hanzi, syllables);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxHeight < _roomyHeight;
        return ListenableBuilder(
          listenable: check,
          builder: (context, child) {
            return _page(compact);
          },
        );
      },
    );
  }

  Widget _page(bool compact) {
    final report = check.report;
    return Column(
      children: [
        Expanded(
          child: report == null
              ? face
              : _Report(word: word, report: report, compact: compact),
        ),
        MicrophoneButton(
          check: check,
          tooltip: 'Сказать слово',
          sampleAsset: SpeechAssets.word(word),
          sampleLabel: word.pinyin,
          compact: compact,
          onPressed: () {
            check.toggle(expectedOf(word));
          },
        ),
      ],
    );
  }
}

class _Report extends StatelessWidget {
  const _Report({
    required this.word,
    required this.report,
    required this.compact,
  });

  final Word word;
  final PronunciationReport report;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Center(
      child: FadingScroll(
        color: palette.card,
        padding: EdgeInsets.fromLTRB(26, compact ? 12 : 20, 26, 22),
        child: Column(
          children: [
            Row(
              children: [
                SizedBox(
                  width: ScoreSummary.widthBeside(compact: compact),
                  child: ScoreSummary(
                    report: report,
                    stacked: !compact,
                    compact: compact,
                  ),
                ),
                const SizedBox(width: 24),
                Expanded(
                  child: Column(
                    children: [
                      _ScoredWord(word: word, report: report),
                      const SizedBox(height: 8),
                      Text(
                        word.gloss,
                        textAlign: TextAlign.center,
                        style: AppText.body(context),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (report.advice.isNotEmpty) ...[
              SizedBox(height: compact ? 8 : 14),
              Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: compact ? 8 : 14,
                ),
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
