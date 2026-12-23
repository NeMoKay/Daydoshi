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
    required this.card,
    required this.cardButton,
    required this.cardMark,
    required this.outline,
    required this.ink,
    required this.page,
    required this.rowLine,
    required this.tones,
  });

  static const Palette mint = Palette(
    isDaydoshi: false,
    background: Color(0xFFEDEDF1),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFE9EBF1),
    text: Color(0xFF0C0C0E),
    textMuted: Color(0xFF6B6D76),
    header: Color(0xFFB4EECE),
    headerEnd: Color(0xFFB4EECE),
    onHeader: Color(0xFF0C0C0E),
    accent: Color(0xFF2FBE52),
    onAccent: Color(0xFFFFFFFF),
    highlight: Color(0xFFFBD526),
    onHighlight: Color(0xFF0C0C0E),
    strong: Color(0xFF000000),
    onStrong: Color(0xFFFFFFFF),
    training: Color(0xFFC0C6D7),
    wrong: Color(0xFFE9DBFE),
    onWrong: Color(0xFF0C0C0E),
    right: Color(0xFFB7FECB),
    onRight: Color(0xFF0C0C0E),
    track: Color(0xFFDEE1E8),
    wordCards: [
      Color(0xFFFFFFFF),
      Color(0xFFFF9BC4),
      Color(0xFF7BE9A5),
      Color(0xFFD6B4F9),
      Color(0xFFA5F3EC),
    ],
    onWordCard: Color(0xFF0C0C0E),
    card: Color(0xFFD4D7E2),
    cardButton: Color(0xFFEAECF2),
    cardMark: Color(0xFFE6E8EF),
    outline: Color(0xFFEDEFF4),
    ink: Color(0xFF0070FF),
    page: Color(0xFFF3F4F4),
    rowLine: Color(0xFFA7B3C7),
    tones: [
      Color(0xFFC62F3B),
      Color(0xFFA85400),
      Color(0xFF19713F),
      Color(0xFF2F50C8),
      Color(0xFF5A6070),
    ],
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
    card: Color(0xFF2B1D1F),
    cardButton: Color(0xFF3B2A2C),
    cardMark: Color(0xFF4A3638),
    outline: Color(0xFF4A3638),
    ink: Color(0xFFF2B63C),
    page: Color(0xFF181415),
    rowLine: Color(0xFFD7232C),
    tones: [
      Color(0xFFFF8178),
      Color(0xFFFFB84D),
      Color(0xFF7FD893),
      Color(0xFF8DB8FF),
      Color(0xFFBDB0AA),
    ],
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
  final Color card;
  final Color cardButton;
  final Color cardMark;
  final Color outline;
  final Color ink;
  final Color page;
  final Color rowLine;
  final List<Color> tones;

  Color toneColor(int? tone) {
    if (tone == null) {
      return text;
    }
    return tones[tone - 1];
  }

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
