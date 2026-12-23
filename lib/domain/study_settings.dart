enum AppTheme { mint, daydoshi }

class StudySettings {
  const StudySettings({
    this.dailyGoal = 5,
    this.targetLevel = 1,
    this.knownLevel = 0,
    this.theme = AppTheme.mint,
    this.onboarded = false,
  });

  static const int minimumGoal = 1;
  static const int maximumGoal = 50;
  static const int lowestLevel = 1;
  static const int highestLevel = 4;

  final int dailyGoal;
  final int targetLevel;
  final int knownLevel;
  final AppTheme theme;
  final bool onboarded;

  StudySettings copyWith({
    int? dailyGoal,
    int? targetLevel,
    int? knownLevel,
    AppTheme? theme,
    bool? onboarded,
  }) {
    return StudySettings(
      dailyGoal: dailyGoal ?? this.dailyGoal,
      targetLevel: targetLevel ?? this.targetLevel,
      knownLevel: knownLevel ?? this.knownLevel,
      theme: theme ?? this.theme,
      onboarded: onboarded ?? this.onboarded,
    );
  }

  Map<String, String> toMap() {
    return {
      'daily_goal': '$dailyGoal',
      'target_level': '$targetLevel',
      'known_level': '$knownLevel',
      'theme': theme.name,
      'onboarded': '$onboarded',
    };
  }

  factory StudySettings.fromMap(Map<String, String> values) {
    const defaults = StudySettings();
    final goal = int.tryParse(values['daily_goal'] ?? '');
    final target = int.tryParse(values['target_level'] ?? '');
    final known = int.tryParse(values['known_level'] ?? '');
    return StudySettings(
      dailyGoal: (goal ?? defaults.dailyGoal).clamp(minimumGoal, maximumGoal),
      targetLevel: (target ?? defaults.targetLevel).clamp(
        lowestLevel,
        highestLevel,
      ),
      knownLevel: (known ?? defaults.knownLevel).clamp(0, highestLevel),
      theme: AppTheme.values.asNameMap()[values['theme']] ?? defaults.theme,
      onboarded: values['onboarded'] == 'true',
    );
  }
}
