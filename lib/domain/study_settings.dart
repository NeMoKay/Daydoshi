import 'study_event.dart';

enum AppTheme { mint, daydoshi }

enum HanziFont { calligraphic, printed }

enum PinyinSize { small, standard, large }

enum StrokeRule { lenient, strict }

enum WritingLevel { easy, hard }

enum SpeechSpeed { slow, normal }

class StudySettings {
  const StudySettings({
    this.dailyGoal = 5,
    this.targetLevel = 1,
    this.knownLevel = 0,
    this.theme = AppTheme.mint,
    this.onboarded = false,
    this.lessonModes = StudyMode.values,
    this.speaksWords = true,
    this.showsExamplePinyin = true,
    this.colorsTones = true,
    this.hanziFont = HanziFont.calligraphic,
    this.pinyinSize = PinyinSize.standard,
    this.strokeRule = StrokeRule.lenient,
    this.writingLevel = WritingLevel.easy,
    this.movesScenes = true,
    this.speechSpeed = SpeechSpeed.normal,
    this.chineseName = '',
  });

  static const int minimumGoal = 1;
  static const int maximumGoal = 50;
  static const int lowestLevel = 1;
  static const int highestLevel = 5;
  static const String _firstModes = 'meaning,writing,pronunciation';

  final int dailyGoal;
  final int targetLevel;
  final int knownLevel;
  final AppTheme theme;
  final bool onboarded;
  final List<StudyMode> lessonModes;
  final bool speaksWords;
  final bool showsExamplePinyin;
  final bool colorsTones;
  final HanziFont hanziFont;
  final PinyinSize pinyinSize;
  final StrokeRule strokeRule;
  final WritingLevel writingLevel;
  final bool movesScenes;
  final SpeechSpeed speechSpeed;
  final String chineseName;

  StudySettings copyWith({
    int? dailyGoal,
    int? targetLevel,
    int? knownLevel,
    AppTheme? theme,
    bool? onboarded,
    List<StudyMode>? lessonModes,
    bool? speaksWords,
    bool? showsExamplePinyin,
    bool? colorsTones,
    HanziFont? hanziFont,
    PinyinSize? pinyinSize,
    StrokeRule? strokeRule,
    WritingLevel? writingLevel,
    bool? movesScenes,
    SpeechSpeed? speechSpeed,
    String? chineseName,
  }) {
    return StudySettings(
      dailyGoal: dailyGoal ?? this.dailyGoal,
      targetLevel: targetLevel ?? this.targetLevel,
      knownLevel: knownLevel ?? this.knownLevel,
      theme: theme ?? this.theme,
      onboarded: onboarded ?? this.onboarded,
      lessonModes: lessonModes ?? this.lessonModes,
      speaksWords: speaksWords ?? this.speaksWords,
      showsExamplePinyin: showsExamplePinyin ?? this.showsExamplePinyin,
      colorsTones: colorsTones ?? this.colorsTones,
      hanziFont: hanziFont ?? this.hanziFont,
      pinyinSize: pinyinSize ?? this.pinyinSize,
      strokeRule: strokeRule ?? this.strokeRule,
      writingLevel: writingLevel ?? this.writingLevel,
      movesScenes: movesScenes ?? this.movesScenes,
      speechSpeed: speechSpeed ?? this.speechSpeed,
      chineseName: chineseName ?? this.chineseName,
    );
  }

  StudySettings toggleLessonMode(StudyMode mode) {
    final modes = StudyMode.values.where((other) {
      return lessonModes.contains(other) != (other == mode);
    }).toList();
    if (modes.isEmpty) {
      return this;
    }
    return copyWith(lessonModes: modes);
  }

  static String _joined(List<StudyMode> modes) {
    return modes
        .map((mode) {
          return mode.name;
        })
        .join(',');
  }

  Map<String, String> toMap() {
    return {
      'daily_goal': '$dailyGoal',
      'target_level': '$targetLevel',
      'known_level': '$knownLevel',
      'theme': theme.name,
      'onboarded': '$onboarded',
      'lesson_modes': _joined(lessonModes),
      'offered_modes': _joined(StudyMode.values),
      'speaks_words': '$speaksWords',
      'example_pinyin': '$showsExamplePinyin',
      'tone_colors': '$colorsTones',
      'hanzi_font': hanziFont.name,
      'pinyin_size': pinyinSize.name,
      'stroke_check': strokeRule.name,
      'writing_level': writingLevel.name,
      'moving_scenes': '$movesScenes',
      'speech_speed': speechSpeed.name,
      'chinese_name': chineseName,
    };
  }

  factory StudySettings.fromMap(Map<String, String> values) {
    const defaults = StudySettings();
    final goal = int.tryParse(values['daily_goal'] ?? '');
    final target = int.tryParse(values['target_level'] ?? '');
    final known = int.tryParse(values['known_level'] ?? '');
    final savedModes = (values['lesson_modes'] ?? '').split(',');
    final offeredModes = (values['offered_modes'] ?? _firstModes).split(',');
    final modes = StudyMode.values.where((mode) {
      return savedModes.contains(mode.name) ||
          !offeredModes.contains(mode.name);
    }).toList();
    return StudySettings(
      dailyGoal: (goal ?? defaults.dailyGoal).clamp(minimumGoal, maximumGoal),
      targetLevel: (target ?? defaults.targetLevel).clamp(
        lowestLevel,
        highestLevel,
      ),
      knownLevel: (known ?? defaults.knownLevel).clamp(0, highestLevel),
      theme: AppTheme.values.asNameMap()[values['theme']] ?? defaults.theme,
      onboarded: values['onboarded'] == 'true',
      lessonModes: values['lesson_modes'] == null || modes.isEmpty
          ? defaults.lessonModes
          : modes,
      speaksWords: values['speaks_words'] != 'false',
      showsExamplePinyin: values['example_pinyin'] != 'false',
      colorsTones: values['tone_colors'] != 'false',
      hanziFont:
          HanziFont.values.asNameMap()[values['hanzi_font']] ??
          defaults.hanziFont,
      pinyinSize:
          PinyinSize.values.asNameMap()[values['pinyin_size']] ??
          defaults.pinyinSize,
      strokeRule:
          StrokeRule.values.asNameMap()[values['stroke_check']] ??
          defaults.strokeRule,
      writingLevel:
          WritingLevel.values.asNameMap()[values['writing_level']] ??
          defaults.writingLevel,
      movesScenes: values['moving_scenes'] != 'false',
      speechSpeed:
          SpeechSpeed.values.asNameMap()[values['speech_speed']] ??
          defaults.speechSpeed,
      chineseName: values['chinese_name'] ?? defaults.chineseName,
    );
  }
}
