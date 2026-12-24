import 'package:material_ui/material_ui.dart';

import 'app_motion.dart';
import 'palette.dart';
import 'reading_style.dart';

class AppFonts {
  static const String text = 'ShilaoSans';
  static const String display = 'ShilaoDisplay';
  static const String chinese = 'ShilaoKai';
  static const List<String> fallback = [
    'ShilaoKai',
    'Microsoft YaHei',
    'PingFang SC',
  ];
}

ThemeData buildTheme(Palette palette, ReadingStyle reading) {
  final brightness = palette.isDaydoshi ? Brightness.dark : Brightness.light;
  final base = ThemeData(
    brightness: brightness,
    fontFamily: AppFonts.text,
    fontFamilyFallback: AppFonts.fallback,
    scaffoldBackgroundColor: palette.background,
    colorScheme: ColorScheme.fromSeed(
      seedColor: palette.accent,
      brightness: brightness,
      primary: palette.accent,
      onPrimary: palette.onAccent,
      surface: palette.surface,
      onSurface: palette.text,
    ),
  );
  return base.copyWith(
    extensions: [palette, reading],
    pageTransitionsTheme: PageTransitionsTheme(
      builders: {
        for (final platform in TargetPlatform.values)
          platform: const PaperPageTransitions(),
      },
    ),
    textTheme: base.textTheme.apply(
      bodyColor: palette.text,
      displayColor: palette.text,
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: palette.accent,
      selectionColor: palette.highlight.withValues(alpha: 0.42),
      selectionHandleColor: palette.accent,
    ),
    scrollbarTheme: ScrollbarThemeData(
      thickness: const WidgetStatePropertyAll(8),
      radius: const Radius.circular(8),
      crossAxisMargin: 4,
      mainAxisMargin: 8,
      thumbColor: WidgetStateProperty.resolveWith((states) {
        final held =
            states.contains(WidgetState.hovered) ||
            states.contains(WidgetState.dragged);
        return palette.text.withValues(alpha: held ? 0.4 : 0.2);
      }),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      width: 460,
      backgroundColor: palette.strong,
      contentTextStyle: TextStyle(
        fontFamily: AppFonts.text,
        fontSize: 15,
        color: palette.onStrong,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: palette.surface,
      surfaceTintColor: palette.surface,
      elevation: 14,
      shadowColor: palette.shade.withValues(alpha: 0.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      textStyle: TextStyle(
        fontFamily: AppFonts.text,
        fontSize: 15,
        color: palette.text,
      ),
    ),
    tooltipTheme: TooltipThemeData(
      waitDuration: const Duration(milliseconds: 400),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: palette.strong,
        borderRadius: BorderRadius.circular(12),
      ),
      textStyle: TextStyle(
        color: palette.onStrong,
        fontFamily: AppFonts.text,
        fontSize: 13,
      ),
    ),
  );
}

class AppText {
  static TextStyle display(BuildContext context, {double size = 28}) {
    return TextStyle(
      fontFamily: AppFonts.display,
      fontFamilyFallback: AppFonts.fallback,
      fontSize: size * 0.9,
      height: 1.14,
      leadingDistribution: TextLeadingDistribution.even,
      color: Palette.of(context).text,
    );
  }

  static TextStyle heading(BuildContext context, {double size = 22}) {
    return TextStyle(
      fontSize: size,
      height: 1.22,
      fontWeight: FontWeight.w700,
      color: Palette.of(context).text,
    );
  }

  static TextStyle title(BuildContext context) {
    return TextStyle(
      fontSize: 18,
      height: 1.28,
      color: Palette.of(context).text,
    );
  }

  static TextStyle body(BuildContext context) {
    return TextStyle(
      fontSize: 16,
      height: 1.4,
      color: Palette.of(context).text,
    );
  }

  static TextStyle muted(BuildContext context) {
    return TextStyle(
      fontSize: 14,
      height: 1.4,
      color: Palette.of(context).textMuted,
    );
  }

  static TextStyle pinyin(BuildContext context, {double size = 16}) {
    return TextStyle(
      fontSize: size * ReadingStyle.of(context).pinyinScale,
      height: 1.3,
      color: Palette.of(context).text,
    );
  }

  static TextStyle hanzi(BuildContext context, {double size = 32}) {
    final reading = ReadingStyle.of(context);
    return TextStyle(
      fontFamily: reading.hanziFamily,
      fontFamilyFallback: reading.hanziFallback,
      fontSize: size,
      height: 1.2,
      color: Palette.of(context).text,
    );
  }
}
