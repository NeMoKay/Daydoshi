class StudyFacts {
  const StudyFacts({
    this.words = 0,
    this.tones = 0,
    this.written = 0,
    this.spoken = 0,
    this.answers = 0,
    this.bestRun = 0,
    this.bestStreak = 0,
    this.nightAnswers = 0,
    this.dawnAnswers = 0,
    this.stories = 0,
    this.tonePairs = 0,
    this.phrases = 0,
    this.gaps = 0,
    this.hearings = 0,
    this.speeches = 0,
    this.exams = 0,
    this.bestExam = 0,
    this.surprises = 0,
    this.ownWords = 0,
    this.listShares = const {},
  });

  final int words;
  final int tones;
  final int written;
  final int spoken;
  final int answers;
  final int bestRun;
  final int bestStreak;
  final int nightAnswers;
  final int dawnAnswers;
  final int stories;
  final int tonePairs;
  final int phrases;
  final int gaps;
  final int hearings;
  final int speeches;
  final int exams;
  final int bestExam;
  final int surprises;
  final int ownWords;
  final Map<String, int> listShares;

  int shareOf(String listId) {
    return listShares[listId] ?? 0;
  }
}

enum AchievementGroup {
  words('Слова'),
  habit('Привычка'),
  skills('Навыки'),
  paths('Пройденные пути');

  const AchievementGroup(this.title);

  final String title;
}

class Achievement {
  const Achievement({
    required this.code,
    required this.sign,
    required this.title,
    required this.description,
    required this.group,
    required this.goal,
    required this.count,
    this.isSecret = false,
    this.note = '',
  });

  final String code;
  final String sign;
  final String title;
  final String description;
  final String note;
  final AchievementGroup group;
  final int goal;
  final int Function(StudyFacts facts) count;
  final bool isSecret;

  int reached(StudyFacts facts) {
    return count(facts).clamp(0, goal);
  }

  bool isEarned(StudyFacts facts) {
    return count(facts) >= goal;
  }

  static Achievement? byCode(String code) {
    for (final achievement in all) {
      if (achievement.code == code) {
        return achievement;
      }
    }
    return null;
  }

  static final List<Achievement> all = [
    Achievement(
      code: 'word-1',
      sign: '始',
      title: 'Начало',
      description: 'Выучи первое слово',
      group: AchievementGroup.words,
      goal: 1,
      count: (facts) {
        return facts.words;
      },
    ),
    Achievement(
      code: 'word-10',
      sign: '十',
      title: 'Десятка',
      description: 'Выучи 10 слов',
      group: AchievementGroup.words,
      goal: 10,
      count: (facts) {
        return facts.words;
      },
    ),
    Achievement(
      code: 'word-50',
      sign: '五十',
      title: 'Полсотни',
      description: 'Выучи 50 слов',
      group: AchievementGroup.words,
      goal: 50,
      count: (facts) {
        return facts.words;
      },
    ),
    Achievement(
      code: 'word-100',
      sign: '百',
      title: 'Сотня',
      description: 'Выучи 100 слов',
      group: AchievementGroup.words,
      goal: 100,
      count: (facts) {
        return facts.words;
      },
    ),
    Achievement(
      code: 'word-300',
      sign: '三百',
      title: 'Три сотни',
      description: 'Выучи 300 слов',
      group: AchievementGroup.words,
      goal: 300,
      count: (facts) {
        return facts.words;
      },
    ),
    Achievement(
      code: 'word-1000',
      sign: '千',
      title: 'Тысяча',
      description: 'Выучи 1000 слов',
      group: AchievementGroup.words,
      goal: 1000,
      count: (facts) {
        return facts.words;
      },
    ),
    Achievement(
      code: 'word-3000',
      sign: '三千',
      title: 'Три тысячи',
      description: 'Выучи 3000 слов',
      group: AchievementGroup.words,
      goal: 3000,
      count: (facts) {
        return facts.words;
      },
    ),
    Achievement(
      code: 'own-20',
      sign: '集',
      title: 'Коллекционер',
      description: 'Собери 20 слов в своих списках',
      group: AchievementGroup.words,
      goal: 20,
      count: (facts) {
        return facts.ownWords;
      },
    ),
    Achievement(
      code: 'streak-3',
      sign: '三天',
      title: 'Три дня',
      description: 'Занимайся 3 дня подряд',
      group: AchievementGroup.habit,
      goal: 3,
      count: (facts) {
        return facts.bestStreak;
      },
    ),
    Achievement(
      code: 'streak-7',
      sign: '一周',
      title: 'Неделя',
      description: 'Занимайся 7 дней подряд',
      group: AchievementGroup.habit,
      goal: 7,
      count: (facts) {
        return facts.bestStreak;
      },
    ),
    Achievement(
      code: 'streak-30',
      sign: '满月',
      title: 'Полная луна',
      description: 'Занимайся 30 дней подряд',
      group: AchievementGroup.habit,
      goal: 30,
      count: (facts) {
        return facts.bestStreak;
      },
    ),
    Achievement(
      code: 'streak-100',
      sign: '百日',
      title: 'Сто дней',
      description: 'Занимайся 100 дней подряд',
      group: AchievementGroup.habit,
      goal: 100,
      count: (facts) {
        return facts.bestStreak;
      },
    ),
    Achievement(
      code: 'run-30',
      sign: '连胜',
      title: 'Без промаха',
      description: 'Дай 30 верных ответов подряд',
      group: AchievementGroup.habit,
      goal: 30,
      count: (facts) {
        return facts.bestRun;
      },
    ),
    Achievement(
      code: 'answers-1000',
      sign: '勤',
      title: 'Трудяга',
      description: 'Ответь на 1000 карточек',
      group: AchievementGroup.habit,
      goal: 1000,
      count: (facts) {
        return facts.answers;
      },
    ),
    Achievement(
      code: 'dawn',
      sign: '早鸟',
      title: 'Ранняя пташка',
      description: 'Ответь на 10 карточек до восьми утра',
      group: AchievementGroup.habit,
      goal: 10,
      count: (facts) {
        return facts.dawnAnswers;
      },
    ),
    Achievement(
      code: 'night',
      sign: '夜猫',
      title: 'Ночная кошка',
      description: 'Ответь на 10 карточек после одиннадцати вечера',
      group: AchievementGroup.habit,
      goal: 10,
      count: (facts) {
        return facts.nightAnswers;
      },
    ),
    Achievement(
      code: 'tones-100',
      sign: '五声',
      title: 'Пять тонов',
      description: 'Запомни тоны 100 слов',
      group: AchievementGroup.skills,
      goal: 100,
      count: (facts) {
        return facts.tones;
      },
    ),
    Achievement(
      code: 'pairs-50',
      sign: '听音',
      title: 'Тонкий слух',
      description: 'Угадай на слух 50 пар тонов',
      group: AchievementGroup.skills,
      goal: 50,
      count: (facts) {
        return facts.tonePairs;
      },
    ),
    Achievement(
      code: 'written-50',
      sign: '书法',
      title: 'Каллиграф',
      description: 'Научись писать 50 слов',
      group: AchievementGroup.skills,
      goal: 50,
      count: (facts) {
        return facts.written;
      },
    ),
    Achievement(
      code: 'spoken-50',
      sign: '朗读',
      title: 'Свой голос',
      description: 'Научись произносить 50 слов',
      group: AchievementGroup.skills,
      goal: 50,
      count: (facts) {
        return facts.spoken;
      },
    ),
    Achievement(
      code: 'phrases-50',
      sign: '造句',
      title: 'Мастер фраз',
      description: 'Собери 50 фраз',
      group: AchievementGroup.skills,
      goal: 50,
      count: (facts) {
        return facts.phrases;
      },
    ),
    Achievement(
      code: 'gaps-50',
      sign: '填空',
      title: 'Нет пробелов',
      description: 'Вставь 50 пропущенных слов',
      group: AchievementGroup.skills,
      goal: 50,
      count: (facts) {
        return facts.gaps;
      },
    ),
    Achievement(
      code: 'hearings-50',
      sign: '听写',
      title: 'Диктант',
      description: 'Запиши 50 фраз на слух',
      group: AchievementGroup.skills,
      goal: 50,
      count: (facts) {
        return facts.hearings;
      },
    ),
    Achievement(
      code: 'speeches-50',
      sign: '口才',
      title: 'Красноречие',
      description: 'Произнеси 50 фраз с хорошей оценкой',
      group: AchievementGroup.skills,
      goal: 50,
      count: (facts) {
        return facts.speeches;
      },
    ),
    Achievement(
      code: 'stories-10',
      sign: '书虫',
      title: 'Книжный червь',
      description: 'Прочитай 10 историй',
      group: AchievementGroup.skills,
      goal: 10,
      count: (facts) {
        return facts.stories;
      },
    ),
    Achievement(
      code: 'exam-1',
      sign: '及第',
      title: 'Экзамен сдан',
      description: 'Сдай пробный экзамен',
      group: AchievementGroup.skills,
      goal: 1,
      count: (facts) {
        return facts.exams;
      },
    ),
    Achievement(
      code: 'exam-95',
      sign: '状元',
      title: 'Чжуанъюань',
      description: 'Набери 95 баллов на пробном экзамене',
      note: 'Так звали лучшего на императорском экзамене',
      group: AchievementGroup.skills,
      goal: 95,
      count: (facts) {
        return facts.bestExam;
      },
    ),
    for (final (index, sign) in ['一级', '二级', '三级', '四级', '五级'].indexed)
      Achievement(
        code: 'hsk${index + 1}',
        sign: sign,
        title: 'HSK ${index + 1}',
        description: 'Выучи все слова HSK ${index + 1}',
        group: AchievementGroup.paths,
        goal: 100,
        count: (facts) {
          return facts.shareOf('hsk${index + 1}');
        },
      ),
    Achievement(
      code: 'naruto',
      sign: '忍者',
      title: 'Путь ниндзя',
      description: 'Выучи коллекцию «Наруто»',
      group: AchievementGroup.paths,
      goal: 100,
      count: (facts) {
        return facts.shareOf('naruto');
      },
    ),
    Achievement(
      code: 'onepiece',
      sign: '海贼',
      title: 'Гроза морей',
      description: 'Выучи коллекцию «Ван-Пис»',
      group: AchievementGroup.paths,
      goal: 100,
      count: (facts) {
        return facts.shareOf('onepiece');
      },
    ),
    Achievement(
      code: 'sales',
      sign: '成交',
      title: 'Сделка закрыта',
      description: 'Выучи коллекцию «Менеджер по продажам»',
      group: AchievementGroup.paths,
      goal: 100,
      count: (facts) {
        return facts.shareOf('sales');
      },
    ),
    Achievement(
      code: 'surprise',
      sign: '好奇',
      title: 'Любопытство',
      description: 'Найди того, кто прячется в кнопке звука',
      group: AchievementGroup.paths,
      goal: 1,
      isSecret: true,
      count: (facts) {
        return facts.surprises;
      },
    ),
  ];
}
