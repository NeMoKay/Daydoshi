import 'package:material_ui/material_ui.dart';

import '../../domain/pronunciation.dart';
import '../../domain/spoken_phrase.dart';
import '../practice/listening_buttons.dart';
import '../study_scope.dart';
import '../theme/app_icons.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../widgets/fading_scroll.dart';
import '../widgets/tone_shape.dart';
import 'microphone_button.dart';
import 'score_summary.dart';
import 'voice_check.dart';

class PhraseCard extends StatelessWidget {
  const PhraseCard({
    super.key,
    required this.phrase,
    required this.translation,
    required this.asset,
    required this.check,
    this.background,
  });

  static const double _roomyHeight = 500;
  static const double _translatedHeight = 425;

  final SpokenPhrase phrase;
  final String translation;
  final String? asset;
  final VoiceCheck? check;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return _card(context, constraints.maxHeight);
      },
    );
  }

  Widget _card(BuildContext context, double height) {
    final compact = height < _roomyHeight;
    final check = this.check;
    final background = this.background ?? Palette.of(context).card;
    if (check == null) {
      return _PhraseLayout(
        phrase: phrase,
        translation: translation,
        asset: asset,
        background: background,
        compact: compact,
        footer: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 22),
          child: Text(
            'Проверка через микрофон есть в программе, в браузере её нет.',
            textAlign: TextAlign.center,
            style: AppText.muted(context),
          ),
        ),
      );
    }
    return ListenableBuilder(
      listenable: check,
      builder: (context, child) {
        return _PhraseLayout(
          phrase: phrase,
          translation: check.report == null || height >= _translatedHeight
              ? translation
              : null,
          asset: asset,
          background: background,
          compact: compact,
          report: check.report,
          footer: MicrophoneButton(
            check: check,
            compact: compact,
            tooltip: 'Сказать фразу',
            sampleAsset: asset,
            sampleLabel: 'Образец',
            onPressed: () {
              check.toggle(phrase.spoken);
            },
          ),
        );
      },
    );
  }
}

class _PhraseLayout extends StatelessWidget {
  const _PhraseLayout({
    required this.phrase,
    required this.translation,
    required this.asset,
    required this.background,
    required this.compact,
    required this.footer,
    this.report,
  });

  final SpokenPhrase phrase;
  final String? translation;
  final String? asset;
  final Color background;
  final bool compact;
  final Widget footer;
  final PronunciationReport? report;

  @override
  Widget build(BuildContext context) {
    final asset = this.asset;
    final report = this.report;
    final translation = this.translation;
    return Column(
      children: [
        Expanded(
          child: Center(
            child: FadingScroll(
              color: background,
              padding: EdgeInsets.fromLTRB(26, compact ? 12 : 20, 26, 24),
              child: Column(
                children: [
                  ScoredPhrase(
                    phrase: phrase,
                    report: report,
                    compact: compact,
                  ),
                  if (translation != null) ...[
                    SizedBox(height: compact ? 6 : 10),
                    Text(
                      translation,
                      textAlign: TextAlign.center,
                      style: AppText.body(context)
                          .copyWith(fontSize: compact ? 16 : 18),
                    ),
                  ],
                  if (report == null && asset != null) ...[
                    SizedBox(height: compact ? 12 : 18),
                    ListeningButtons(asset: asset, size: compact ? 48 : 56),
                  ],
                  if (report != null) ...[
                    SizedBox(height: compact ? 10 : 14),
                    PhraseVerdict(
                      phrase: phrase,
                      report: report,
                      compact: compact,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        footer,
      ],
    );
  }
}

class ScoredPhrase extends StatelessWidget {
  const ScoredPhrase({
    super.key,
    required this.phrase,
    this.report,
    this.compact = false,
  });

  static const List<int> _lengths = [7, 11, 16];
  static const List<double> _sizes = [50, 42, 36, 31, 28];

  final SpokenPhrase phrase;
  final PronunciationReport? report;
  final bool compact;

  double get _size {
    final step = _lengths.where((length) {
      return phrase.signs.length > length;
    }).length;
    return _sizes[compact ? step + 1 : step];
  }

  @override
  Widget build(BuildContext context) {
    final scores = report?.syllables;
    return Wrap(
      alignment: WrapAlignment.center,
      runSpacing: compact ? 6 : 12,
      children: [
        for (final clause in phrase.clauses)
          Wrap(
            alignment: WrapAlignment.center,
            runSpacing: compact ? 6 : 12,
            children: [
              for (final index in clause)
                _ScoredSign(
                  sign: phrase.signs[index],
                  score: scores?[index],
                  size: _size,
                ),
            ],
          ),
      ],
    );
  }
}

class _ScoredSign extends StatelessWidget {
  const _ScoredSign({
    required this.sign,
    required this.score,
    required this.size,
  });

  final SpokenSign sign;
  final SyllableScore? score;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final score = this.score;
    final hanzi = AppText.hanzi(context, size: size);
    final aside = hanzi.copyWith(color: palette.textMuted);
    final colorsTones = StudyScope.of(context).settings.colorsTones;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (sign.opening.isNotEmpty) Text(sign.opening, style: aside),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Column(
            children: [
              Text(
                sign.text,
                style: score != null && score.isSkipped ? aside : hanzi,
              ),
              AnimatedContainer(
                duration: AppMotion.change,
                width: size,
                height: 4,
                margin: const EdgeInsets.only(top: 3, bottom: 5),
                decoration: BoxDecoration(
                  color: score == null
                      ? palette.cardMark
                      : scoreColor(palette, score.total),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Text(
                sign.written.text,
                style: AppText.pinyin(context, size: 16).copyWith(
                  color: colorsTones
                      ? palette.toneColor(sign.written.tone)
                      : null,
                ),
              ),
              if (score != null)
                Text(
                  score.isSkipped ? 'нет' : '${score.total}',
                  style: AppText.muted(context).copyWith(fontSize: 13),
                ),
            ],
          ),
        ),
        if (sign.closing.isNotEmpty) Text(sign.closing, style: aside),
      ],
    );
  }
}

class PhraseVerdict extends StatelessWidget {
  const PhraseVerdict({
    super.key,
    required this.phrase,
    required this.report,
    this.compact = false,
  });

  static const double _widest = 460;
  static const double _scoresWidth = 178;
  static const double _compactScoresWidth = 236;

  final SpokenPhrase phrase;
  final PronunciationReport report;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (report.advice.isEmpty) {
      return ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _widest),
        child: Column(
          children: [
            ScoreSummary(report: report, compact: compact),
            SizedBox(height: compact ? 8 : 14),
            Text(
              'Все звуки и тоны на месте.',
              textAlign: TextAlign.center,
              style: AppText.title(context),
            ),
          ],
        ),
      );
    }
    return Row(
      children: [
        SizedBox(
          width: compact ? _compactScoresWidth : _scoresWidth,
          child: ScoreSummary(
            report: report,
            stacked: !compact,
            compact: compact,
          ),
        ),
        const SizedBox(width: 24),
        Expanded(
          child: PhraseRemarks(
            phrase: phrase,
            report: report,
            count: compact ? 2 : 3,
          ),
        ),
      ],
    );
  }
}

class PhraseRemarks extends StatelessWidget {
  const PhraseRemarks({
    super.key,
    required this.phrase,
    required this.report,
    required this.count,
  });

  final SpokenPhrase phrase;
  final PronunciationReport report;
  final int count;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final worst = report.worst(count);
    final hasMore = report.advice.length > worst.length;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.cardMark,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final index in worst)
              _Remark(
                sign: phrase.signs[index],
                score: report.syllables[index],
              ),
            if (hasMore) ...[
              const SizedBox(height: 6),
              Text(
                'Начни с этого, остальное подтянется следом.',
                style: AppText.muted(context).copyWith(color: palette.text),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Remark extends StatelessWidget {
  const _Remark({required this.sign, required this.score});

  static const Size _shape = Size(32, 22);

  final SpokenSign sign;
  final SyllableScore score;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final heard = score.heard;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          SizedBox(
            width: 44,
            child: Text(sign.text, style: AppText.hanzi(context, size: 28)),
          ),
          Expanded(child: Text(score.advice!, style: AppText.body(context))),
          if (heard != null && !score.hasRightTone) ...[
            const SizedBox(width: 14),
            ToneShape(tone: heard.tone, color: palette.textMuted, size: _shape),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Icon(AppIcons.caretRight, size: 14, color: palette.text),
            ),
            ToneShape(
              tone: score.expected.tone,
              color: palette.text,
              size: _shape,
            ),
          ],
        ],
      ),
    );
  }
}
