import 'package:material_ui/material_ui.dart';

import '../../domain/pronunciation.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../widgets/progress_ring.dart';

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

class ScoreSummary extends StatelessWidget {
  const ScoreSummary({
    super.key,
    required this.report,
    this.stacked = false,
    this.compact = false,
  });

  static const double _stackedWidth = 178;
  static const double _compactWidth = 250;

  final PronunciationReport report;
  final bool stacked;
  final bool compact;

  static double widthBeside({required bool compact}) {
    return compact ? _compactWidth : _stackedWidth;
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final ring = ProgressRing(
      value: report.total / 100,
      size: compact ? 68 : 86,
      thickness: 7,
      color: scoreColor(palette, report.total),
      trackColor: palette.cardMark,
      child: Text(
        '${report.total}',
        style: AppText.display(context, size: compact ? 22 : 28),
      ),
    );
    final bars = Column(
      children: [
        _ScoreBar(title: 'Произношение', score: report.sound),
        SizedBox(height: compact ? 6 : 10),
        _ScoreBar(title: 'Тон', score: report.tone),
      ],
    );
    if (stacked) {
      return Column(children: [ring, const SizedBox(height: 10), bars]);
    }
    return Row(
      children: [
        ring,
        SizedBox(width: compact ? 14 : 24),
        Expanded(child: bars),
      ],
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
