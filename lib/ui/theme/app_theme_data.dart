import 'package:material_ui/material_ui.dart';

import 'palette.dart';
import 'reading_style.dart';

class AppFonts {
  static const String text = 'DaydoshiSans';
  static const String display = 'Unbounded';
  static const String chinese = 'DaydoshiKai';
  static const List<String> fallback = [
    'DaydoshiKai',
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
    textTheme: base.textTheme.apply(
      bodyColor: palette.text,
      displayColor: palette.text,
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
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      textStyle: TextStyle(
        fontFamily: AppFonts.text,
        fontSize: 15,
        color: palette.text,
      ),
    ),
    tooltipTheme: TooltipThemeData(
      waitDuration: const Duration(milliseconds: 400),
      decoration: BoxDecoration(
        color: palette.strong,
        borderRadius: BorderRadius.circular(10),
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
    final palette = Palette.of(context);
    return TextStyle(
      fontFamily: palette.isDaydoshi ? AppFonts.display : AppFonts.text,
      fontFamilyFallback: AppFonts.fallback,
      fontWeight: palette.isDaydoshi ? FontWeight.w500 : FontWeight.w400,
      fontSize: palette.isDaydoshi ? size * 0.88 : size,
      height: 1.22,
      color: palette.text,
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
