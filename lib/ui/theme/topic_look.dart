import '../../domain/word_list.dart';

class TopicLook {
  const TopicLook(this.sign, this.paper);

  static const Map<String, TopicLook> _topics = {
    'people': TopicLook('家', 1),
    'polite': TopicLook('礼', 0),
    'pronouns': TopicLook('谁', 3),
    'numbers': TopicLook('数', 4),
    'measure': TopicLook('个', 2),
    'time': TopicLook('时', 3),
    'food': TopicLook('食', 1),
    'home': TopicLook('屋', 0),
    'clothes': TopicLook('衣', 4),
    'health': TopicLook('体', 1),
    'nature': TopicLook('山', 2),
    'city': TopicLook('城', 3),
    'transport': TopicLook('车', 0),
    'study': TopicLook('学', 2),
    'work': TopicLook('工', 4),
    'money': TopicLook('钱', 0),
    'tech': TopicLook('电', 3),
    'leisure': TopicLook('乐', 1),
    'feelings': TopicLook('心', 1),
    'speech': TopicLook('说', 3),
    'actions': TopicLook('动', 2),
    'describe': TopicLook('美', 4),
    'society': TopicLook('社', 0),
    'grammar': TopicLook('的', 2),
    'heroes': TopicLook('侠', 1),
    'world': TopicLook('世', 3),
    'techniques': TopicLook('术', 4),
    'spirit': TopicLook('志', 0),
    'ship': TopicLook('船', 2),
    'power': TopicLook('梦', 4),
    'clients': TopicLook('客', 3),
    'deal': TopicLook('约', 2),
    'office': TopicLook('日', 1),
  };

  final String sign;
  final int paper;

  static TopicLook of(WordList list) {
    final topic = _topics[list.id.split('/').last];
    if (topic != null && !list.isOwn) {
      return topic;
    }
    if (list.words.isEmpty) {
      return const TopicLook('空', 2);
    }
    if (list.id.startsWith('hsk')) {
      return TopicLook('全', list.level - 1);
    }
    final signs = list.words.first.hanzi;
    return TopicLook(signs.substring(0, 1), list.words.first.id % 5);
  }
}
