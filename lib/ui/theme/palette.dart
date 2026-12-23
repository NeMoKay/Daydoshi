import 'package:material_ui/material_ui.dart';

import '../../domain/study_settings.dart';

class Palette extends ThemeExtension<Palette> {
  const Palette({
    required this.isDaydoshi,
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.text,
    required this.textMuted,
    required this.header,
    required this.headerEnd,
    required this.onHeader,
    required this.accent,
    required this.onAccent,
    required this.highlight,
    required this.onHighlight,
    required this.strong,
    required this.onStrong,
    required this.training,
    required this.wrong,
    required this.onWrong,
    required this.right,
    required this.onRight,
    required this.track,
    required this.wordCards,
    required this.onWordCard,
  });

  static const Palette mint = Palette(
    isDaydoshi: false,
    background: Color(0xFFF0F1F5),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFE6E8EF),
    text: Color(0xFF1B1B1F),
    textMuted: Color(0xFF666875),
    header: Color(0xFFCCF1DA),
    headerEnd: Color(0xFF9FE3DC),
    onHeader: Color(0xFF14241B),
    accent: Color(0xFF67C56B),
    onAccent: Color(0xFF0D2410),
    highlight: Color(0xFFF7DC54),
    onHighlight: Color(0xFF26210A),
    strong: Color(0xFF17171A),
    onStrong: Color(0xFFFFFFFF),
    training: Color(0xFFC9CADA),
    wrong: Color(0xFF7D68DB),
    onWrong: Color(0xFFFFFFFF),
    right: Color(0xFF67C56B),
    onRight: Color(0xFF0D2410),
    track: Color(0xFFDDE0E8),
    wordCards: [
      Color(0xFFFFC2CF),
      Color(0xFFB9D8FF),
      Color(0xFFFFE593),
      Color(0xFFD0C4F7),
      Color(0xFFFFFFFF),
    ],
    onWordCard: Color(0xFF1B1B1F),
  );

  static const Palette daydoshi = Palette(
    isDaydoshi: true,
    background: Color(0xFF121012),
    surface: Color(0xFF1F1A1B),
    surfaceMuted: Color(0xFF2E2627),
    text: Color(0xFFF6EEE6),
    textMuted: Color(0xFFAC9D97),
    header: Color(0xFFB3161F),
    headerEnd: Color(0xFF5C0D14),
    onHeader: Color(0xFFFFF4E8),
    accent: Color(0xFFD7232C),
    onAccent: Color(0xFFFFFFFF),
    highlight: Color(0xFFF2B63C),
    onHighlight: Color(0xFF24180A),
    strong: Color(0xFFF6EEE6),
    onStrong: Color(0xFF1A1214),
    training: Color(0xFF1B1012),
    wrong: Color(0xFFD7232C),
    onWrong: Color(0xFFFFFFFF),
    right: Color(0xFFF2B63C),
    onRight: Color(0xFF24180A),
    track: Color(0xFF3A3031),
    wordCards: [
      Color(0xFFF3E3C6),
      Color(0xFFF2B63C),
      Color(0xFF1F1A1B),
      Color(0xFFE8D2AC),
      Color(0xFFFFF4E8),
    ],
    onWordCard: Color(0xFF24180A),
  );

  static Palette of(BuildContext context) {
    return Theme.of(context).extension<Palette>()!;
  }

  static Palette forTheme(AppTheme theme) {
    switch (theme) {
      case AppTheme.mint:
        return mint;
      case AppTheme.daydoshi:
        return daydoshi;
    }
  }

  final bool isDaydoshi;
  final Color background;
  final Color surface;
  final Color surfaceMuted;
  final Color text;
  final Color textMuted;
  final Color header;
  final Color headerEnd;
  final Color onHeader;
  final Color accent;
  final Color onAccent;
  final Color highlight;
  final Color onHighlight;
  final Color strong;
  final Color onStrong;
  final Color training;
  final Color wrong;
  final Color onWrong;
  final Color right;
  final Color onRight;
  final Color track;
  final List<Color> wordCards;
  final Color onWordCard;

  Color textOn(Color background) {
    if (background.computeLuminance() > 0.35) {
      return onWordCard;
    }
    return const Color(0xFFFFF4E8);
  }

  @override
  Palette copyWith() {
    return this;
  }

  @override
  Palette lerp(Palette? other, double t) {
    if (other == null || t < 0.5) {
      return this;
    }
    return other;
  }
}
