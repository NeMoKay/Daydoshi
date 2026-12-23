import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../domain/pronunciation.dart';
import '../../domain/syllable.dart';
import '../../domain/word.dart';
import '../services_scope.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../widgets/pressable.dart';
import '../widgets/progress_ring.dart';
import '../widgets/tone_shape.dart';
import 'meaning_card.dart';

enum _Phase { ready, listening, thinking }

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
  _Phase _phase = _Phase.ready;
  PronunciationAttempt? _attempt;
  String _message = 'Нажми и скажи слово';

  @override
  void dispose() {
    widget.coach.cancel();
    super.dispose();
  }

  List<Syllable> get _expected {
    final syllables = Syllable.split(
      widget.word.pinyin,
      count: widget.word.characters.length,
    );
    return Syllable.spoken(widget.word.hanzi, syllables);
  }

  Future<void> _toggle() async {
    switch (_phase) {
      case _Phase.ready:
        await _listen();
      case _Phase.listening:
        await _finish();
      case _Phase.thinking:
        return;
    }
  }

  void _show(_Phase phase, String message) {
    if (mounted) {
      setState(() {
        _phase = phase;
        _message = message;
      });
    }
  }

  Future<void> _listen() async {
    final speaker = ServicesScope.of(context).speaker;
    setState(() {
      _phase = _Phase.thinking;
      _attempt = null;
    });
    await speaker.stop();
    try {
      final started = await widget.coach.start(onSilence: _finish);
      if (started) {
        _show(_Phase.listening, 'Слушаю…');
      } else {
        _show(
          _Phase.ready,
          'Нет доступа к микрофону. Разреши его в настройках системы.',
        );
      }
    } on Exception catch (error) {
      debugPrint('Микрофон не включился: $error');
      _show(_Phase.ready, 'Микрофон не включился. Проверь, подключён ли он.');
    }
  }

  Future<void> _finish() async {
    if (_phase != _Phase.listening || !mounted) {
      return;
    }
    _show(_Phase.thinking, 'Проверяю…');
    try {
      final attempt = await widget.coach.finish(_expected);
      if (!mounted) {
        return;
      }
      final report = attempt.report;
      setState(() {
        _attempt = attempt;
        _phase = _Phase.ready;
        _message = report == null
            ? 'Не получилось расслышать. Скажи громче и ближе к микрофону.'
            : 'Нажми, чтобы сказать ещё раз';
      });
      if (report != null) {
        widget.onHeard(report.isGood);
      }
    } on Exception catch (error) {
      debugPrint('Произношение не проверено: $error');
      _show(_Phase.ready, 'Не получилось проверить. Попробуй ещё раз.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final report = _attempt?.report;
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
              : _Report(
                  word: widget.word,
                  report: report,
                  recording: _attempt!.recording,
                ),
        ),
        _MicrophoneButton(
          phase: _phase,
          loudness: widget.coach.loudness,
          onPressed: _toggle,
        ),
        const SizedBox(height: 8),
        Text(
          _message,
          textAlign: TextAlign.center,
          style: AppText.muted(context),
        ),
        const SizedBox(height: 14),
      ],
    );
  }
}

class _MicrophoneButton extends StatelessWidget {
  const _MicrophoneButton({
    required this.phase,
    required this.loudness,
    required this.onPressed,
  });

  static const double _size = 64;

  final _Phase phase;
  final ValueListenable<double> loudness;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final listening = phase == _Phase.listening;
    return SizedBox.square(
      dimension: _size + 26,
      child: Stack(
        alignment: Alignment.center,
        children: [
          ValueListenableBuilder<double>(
            valueListenable: loudness,
            builder: (context, level, child) {
              final growth = listening ? (level * 160).clamp(0, 26) : 0;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 90),
                width: _size + growth,
                height: _size + growth,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: palette.ink.withValues(alpha: 0.28),
                ),
              );
            },
          ),
          RoundIconButton(
            icon: listening ? AppIcons.stopFill : AppIcons.microphone,
            tooltip: listening ? 'Закончить запись' : 'Сказать слово',
            color: palette.strong,
            foreground: palette.onStrong,
            size: _size,
            onPressed: phase == _Phase.thinking ? null : onPressed,
          ),
        ],
      ),
    );
  }
}

Color scoreColor(Palette palette, int score) {
  if (score >= PronunciationReport.passingScore) {
    return palette.isDaydoshi
        ? const Color(0xFF6FCF7C)
        : const Color(0xFF2FBE52);
  }
  if (score >= 60) {
    return palette.isDaydoshi
        ? const Color(0xFFF2B63C)
        : const Color(0xFFE0A800);
  }
  return const Color(0xFFE5484D);
}

class _Report extends StatelessWidget {
  const _Report({
    required this.word,
    required this.report,
    required this.recording,
  });

  final Word word;
  final PronunciationReport report;
  final String recording;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final asset = SpeechAssets.word(word);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(26, 20, 26, 6),
        child: Column(
          children: [
            Row(
              children: [
                ProgressRing(
                  value: report.total / 100,
                  size: 86,
                  thickness: 7,
                  color: scoreColor(palette, report.total),
                  trackColor: palette.cardMark,
                  child: Text(
                    '${report.total}',
                    style: AppText.display(context, size: 28),
                  ),
                ),
                const SizedBox(width: 24),
                Expanded(
                  child: Column(
                    children: [
                      _ScoreBar(title: 'Произношение', score: report.sound),
                      const SizedBox(height: 12),
                      _ScoreBar(title: 'Тон', score: report.tone),
                    ],
                  ),
                ),
              ],
            ),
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
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                _PlayButton(
                  label: 'Моя запись',
                  color: palette.strong,
                  foreground: palette.onStrong,
                  onPressed: (speaker) {
                    speaker.playFile(recording);
                  },
                ),
                if (asset != null)
                  _PlayButton(
                    label: word.pinyin,
                    color: palette.surface,
                    foreground: palette.text,
                    onPressed: (speaker) {
                      speaker.play(asset);
                    },
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PlayButton extends StatelessWidget {
  const _PlayButton({
    required this.label,
    required this.color,
    required this.foreground,
    required this.onPressed,
  });

  final String label;
  final Color color;
  final Color foreground;
  final void Function(Speaker speaker) onPressed;

  @override
  Widget build(BuildContext context) {
    final speaker = ServicesScope.of(context).speaker;
    return PillButton(
      label: label,
      icon: AppIcons.playFill,
      color: color,
      foreground: foreground,
      compact: true,
      onPressed: () {
        onPressed(speaker);
      },
    );
  }
}

class _ScoreBar extends StatelessWidget {
  const _ScoreBar({required this.title, required this.score});

  final String title;
  final int score;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: Text(title, style: AppText.body(context))),
            Text('$score', style: AppText.body(context)),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: score / 100,
            minHeight: 6,
            color: scoreColor(palette, score),
            backgroundColor: palette.cardMark,
          ),
        ),
      ],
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
    final heard = score.heard.tone;
    return Row(
      children: [
        _NamedTone(
          title: _title(expected),
          tone: expected,
          color: palette.toneColor(expected),
        ),
        if (!score.hasRightTone) ...[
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
