import 'package:material_ui/material_ui.dart';

import '../../domain/study_settings.dart';
import 'folder_colors.dart';

class Palette extends ThemeExtension<Palette> {
  const Palette({
    required this.isDaydoshi,
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.text,
    required this.textMuted,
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
    required this.shade,
    required this.shadeStrength,
    required this.rim,
    required this.seal,
    required this.onSeal,
    required this.danger,
    required this.papers,
  });

  static const Palette mint = Palette(
    isDaydoshi: false,
    background: Color(0xFFE4F4EE),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFE2F1EB),
    text: Color(0xFF0A2C2A),
    textMuted: Color(0xFF4C6B66),
    accent: Color(0xFF0B7F55),
    onAccent: Color(0xFFFFFFFF),
    highlight: Color(0xFFFFC938),
    onHighlight: Color(0xFF2A1E00),
    strong: Color(0xFF0B3B39),
    onStrong: Color(0xFFFFFFFF),
    training: Color(0xFFBDE8DA),
    wrong: Color(0xFFFF8A6E),
    onWrong: Color(0xFF3A0B05),
    right: Color(0xFF45D69D),
    onRight: Color(0xFF04291C),
    track: Color(0xFFD2E8DF),
    wordCards: [
      Color(0xFFFFFFFF),
      Color(0xFFFF9E88),
      Color(0xFFFFD25A),
      Color(0xFFC3B0FF),
      Color(0xFF8FE3F2),
    ],
    onWordCard: Color(0xFF0A2C2A),
    card: Color(0xFFFFFFFF),
    cardButton: Color(0xFFFFFFFF),
    cardMark: Color(0xFFD6EDE4),
    outline: Color(0xFFD9ECE4),
    ink: Color(0xFF1466E6),
    page: Color(0xFFE4F4EE),
    rowLine: Color(0xFFDCEDE6),
    tones: [
      Color(0xFFC62F3B),
      Color(0xFFA85400),
      Color(0xFF19713F),
      Color(0xFF2F50C8),
      Color(0xFF5A6070),
    ],
    shade: Color(0xFF063A33),
    shadeStrength: 0.15,
    rim: Color(0x00FFFFFF),
    seal: Color(0xFFD23B2C),
    onSeal: Color(0xFFFFF4E4),
    danger: Color(0xFFBF2331),
    papers: [
      FolderColors(
        folder: Color(0xFFEBA900),
        pocket: Color(0xFFFFC938),
        onPocket: Color(0xFF2A1E00),
        sheet: Color(0xFFFFFFFF),
        onSheet: Color(0xFF0A2C2A),
      ),
      FolderColors(
        folder: Color(0xFFE2603F),
        pocket: Color(0xFFFF8A6E),
        onPocket: Color(0xFF3A0B05),
        sheet: Color(0xFFFFFFFF),
        onSheet: Color(0xFF0A2C2A),
      ),
      FolderColors(
        folder: Color(0xFF12A06B),
        pocket: Color(0xFF45D69D),
        onPocket: Color(0xFF04291C),
        sheet: Color(0xFFFFFFFF),
        onSheet: Color(0xFF0A2C2A),
      ),
      FolderColors(
        folder: Color(0xFF1D87B3),
        pocket: Color(0xFF63C9EC),
        onPocket: Color(0xFF04293A),
        sheet: Color(0xFFFFFFFF),
        onSheet: Color(0xFF0A2C2A),
      ),
      FolderColors(
        folder: Color(0xFF7D5AD4),
        pocket: Color(0xFFB9A0FC),
        onPocket: Color(0xFF1E0F47),
        sheet: Color(0xFFFFFFFF),
        onSheet: Color(0xFF0A2C2A),
      ),
    ],
  );

  static const Palette daydoshi = Palette(
    isDaydoshi: true,
    background: Color(0xFF140B0E),
    surface: Color(0xFF25161B),
    surfaceMuted: Color(0xFF38242B),
    text: Color(0xFFFBEFE2),
    textMuted: Color(0xFFC4ABA2),
    accent: Color(0xFFD42631),
    onAccent: Color(0xFFFFFFFF),
    highlight: Color(0xFFF6BD45),
    onHighlight: Color(0xFF24180A),
    strong: Color(0xFFFBEFE2),
    onStrong: Color(0xFF25161B),
    training: Color(0xFF1D0D12),
    wrong: Color(0xFFD42631),
    onWrong: Color(0xFFFFFFFF),
    right: Color(0xFFF6BD45),
    onRight: Color(0xFF24180A),
    track: Color(0xFF432C34),
    wordCards: [
      Color(0xFFE23A3A),
      Color(0xFFF0602F),
      Color(0xFFC9202C),
      Color(0xFFEF8A2B),
      Color(0xFFD8323A),
    ],
    onWordCard: Color(0xFF24180A),
    card: Color(0xFF2B191F),
    cardButton: Color(0xFF3D262E),
    cardMark: Color(0xFF4F323C),
    outline: Color(0xFF48303A),
    ink: Color(0xFFF6BD45),
    page: Color(0xFF140B0E),
    rowLine: Color(0xFF3C272E),
    tones: [
      Color(0xFFFF8178),
      Color(0xFFFFB84D),
      Color(0xFF7FD893),
      Color(0xFF8DB8FF),
      Color(0xFFBDB0AA),
    ],
    shade: Color(0xFF000000),
    shadeStrength: 0.5,
    rim: Color(0x14FFDDB8),
    seal: Color(0xFFE8392F),
    onSeal: Color(0xFFFFF1DC),
    danger: Color(0xFFFF8178),
    papers: [
      FolderColors(
        folder: Color(0xFFB9801A),
        pocket: Color(0xFFF6BD45),
        onPocket: Color(0xFF24180A),
        sheet: Color(0xFFFFF4E1),
        onSheet: Color(0xFF2B1613),
      ),
      FolderColors(
        folder: Color(0xFF8F1420),
        pocket: Color(0xFFD42631),
        onPocket: Color(0xFFFFFFFF),
        sheet: Color(0xFFFFF4E1),
        onSheet: Color(0xFF2B1613),
      ),
      FolderColors(
        folder: Color(0xFFCDAE86),
        pocket: Color(0xFFF6E3C5),
        onPocket: Color(0xFF2B1613),
        sheet: Color(0xFFD42631),
        onSheet: Color(0xFFFFFFFF),
      ),
      FolderColors(
        folder: Color(0xFF571737),
        pocket: Color(0xFF85274F),
        onPocket: Color(0xFFFFECF3),
        sheet: Color(0xFFFFF4E1),
        onSheet: Color(0xFF2B1613),
      ),
      FolderColors(
        folder: Color(0xFF2C1A20),
        pocket: Color(0xFF432A33),
        onPocket: Color(0xFFF6BD45),
        sheet: Color(0xFFFFF4E1),
        onSheet: Color(0xFF2B1613),
      ),
    ],
  );

  static const List<Color> _dayInks = [
    Color(0xFF00897B),
    Color(0xFF7A3FC4),
    Color(0xFFB86A00),
    Color(0xFFC22F7C),
    Color(0xFF2F6FD0),
    Color(0xFF6E7A00),
  ];

  static const List<Color> _nightInks = [
    Color(0xFF25A99A),
    Color(0xFFA884F5),
    Color(0xFFD08A2A),
    Color(0xFFE5609F),
    Color(0xFF5F9BF0),
    Color(0xFF9C9B35),
  ];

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
  final Color shade;
  final double shadeStrength;
  final Color rim;
  final Color seal;
  final Color onSeal;
  final Color danger;
  final List<FolderColors> papers;

  Color get tile {
    return isDaydoshi ? const Color(0xFF331E26) : const Color(0xFFF5FBF9);
  }

  Color partInk(int index) {
    final inks = isDaydoshi ? _nightInks : _dayInks;
    return inks[index % inks.length];
  }

  Color toneColor(int? tone) {
    if (tone == null) {
      return text;
    }
    return tones[tone - 1];
  }

  FolderColors paper(int index) {
    return papers[index % papers.length];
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
