import 'package:material_ui/material_ui.dart';

import 'palette.dart';

class AppFonts {
  static const String text = 'Onest';
  static const String display = 'Unbounded';
  static const String chinese = 'DaydoshiKai';
  static const List<String> fallback = [
    'DaydoshiKai',
    'Microsoft YaHei',
    'PingFang SC',
  ];
}

ThemeData buildTheme(Palette palette) {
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
    extensions: [palette],
    textTheme: base.textTheme.apply(
      bodyColor: palette.text,
      displayColor: palette.text,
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
    return TextStyle(
      fontFamily: AppFonts.display,
      fontFamilyFallback: AppFonts.fallback,
      fontWeight: FontWeight.w500,
      fontSize: size,
      height: 1.2,
      color: Palette.of(context).text,
    );
  }

  static TextStyle title(BuildContext context) {
    return TextStyle(
      fontWeight: FontWeight.w600,
      fontSize: 17,
      height: 1.3,
      color: Palette.of(context).text,
    );
  }

  static TextStyle body(BuildContext context) {
    return TextStyle(
      fontSize: 15,
      height: 1.45,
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

  static TextStyle hanzi(BuildContext context, {double size = 32}) {
    return TextStyle(
      fontFamily: AppFonts.chinese,
      fontFamilyFallback: AppFonts.fallback,
      fontSize: size,
      height: 1.2,
      color: Palette.of(context).text,
    );
  }
}
