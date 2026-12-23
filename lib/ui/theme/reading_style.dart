import 'package:material_ui/material_ui.dart';

import '../../domain/study_settings.dart';
import 'app_theme_data.dart';

class ReadingStyle extends ThemeExtension<ReadingStyle> {
  const ReadingStyle({required this.hanziFont, required this.pinyinSize});

  factory ReadingStyle.from(StudySettings settings) {
    return ReadingStyle(
      hanziFont: settings.hanziFont,
      pinyinSize: settings.pinyinSize,
    );
  }

  static const List<String> _printedFonts = [
    'Microsoft YaHei',
    'PingFang SC',
    'Noto Sans SC',
    AppFonts.chinese,
  ];

  final HanziFont hanziFont;
  final PinyinSize pinyinSize;

  static ReadingStyle of(BuildContext context) {
    return Theme.of(context).extension<ReadingStyle>()!;
  }

  double get pinyinScale {
    switch (pinyinSize) {
      case PinyinSize.small:
        return 0.88;
      case PinyinSize.standard:
        return 1;
      case PinyinSize.large:
        return 1.22;
    }
  }

  String get hanziFamily {
    switch (hanziFont) {
      case HanziFont.calligraphic:
        return AppFonts.chinese;
      case HanziFont.printed:
        return _printedFonts.first;
    }
  }

  List<String> get hanziFallback {
    switch (hanziFont) {
      case HanziFont.calligraphic:
        return AppFonts.fallback;
      case HanziFont.printed:
        return _printedFonts;
    }
  }

  @override
  ReadingStyle copyWith() {
    return this;
  }

  @override
  ReadingStyle lerp(ReadingStyle? other, double t) {
    if (other == null || t < 0.5) {
      return this;
    }
    return other;
  }
}
