import 'sentence_part.dart';

class Sentence {
  const Sentence({
    required this.number,
    required this.parts,
    this.translation = '',
    this.isMachineTranslated = false,
    this.audio,
  });

  static const Map<String, String> _marks = {
    '。': '.',
    '，': ',',
    '、': ',',
    '？': '?',
    '！': '!',
    '：': ':',
    '；': ';',
    '（': '(',
    '）': ')',
    '《': '«',
    '》': '»',
    '……': '…',
  };

  static final RegExp _notes = RegExp(r'\([^)]*\)');
  static final RegExp _shortenings = RegExp(r'[а-яё-]+\.');
  static final RegExp _senses = RegExp('[;,:]');
  static const String _opening = '“‘(«';
  static const List<String> _attached = ['了', '着', '过'];

  final int number;
  final List<SentencePart> parts;
  final String translation;
  final bool isMachineTranslated;
  final String? audio;

  Sentence withTranslation(String value) {
    return Sentence(
      number: number,
      parts: parts,
      translation: value,
      isMachineTranslated: true,
      audio: audio,
    );
  }

  String get chinese {
    return parts.map((part) {
      return part.text;
    }).join();
  }

  String get spaced {
    final buffer = StringBuffer();
    for (final part in parts) {
      if (buffer.isNotEmpty && !part.isPunctuation) {
        buffer.write(' ');
      }
      buffer.write(part.text);
    }
    return buffer.toString();
  }

  List<SentencePart> get words {
    return parts.where((part) {
      return !part.isPunctuation;
    }).toList();
  }

  String get literal {
    final buffer = StringBuffer();
    for (var index = 0; index < parts.length; index += 1) {
      final part = parts[index];
      if (part.isPunctuation) {
        buffer.write(_marks[part.text] ?? part.text);
        continue;
      }
      final meaning = _literalAt(index);
      if (meaning.isEmpty) {
        continue;
      }
      if (buffer.isNotEmpty) {
        buffer.write(' ');
      }
      buffer.write(meaning);
    }
    return buffer.toString();
  }

  String _literalAt(int index) {
    final part = parts[index];
    if (part.text == '在') {
      return 'в';
    }
    final counts =
        index > 0 &&
        index + 1 < parts.length &&
        part.isKind(WordKind.measure) &&
        parts[index + 1].isKind(WordKind.noun) &&
        (parts[index - 1].isKind(WordKind.number) ||
            '这那哪几每'.contains(parts[index - 1].text));
    if (counts || part.text == '把' || part.isKind(WordKind.particle)) {
      return '';
    }
    final senses = part.gloss.replaceAll(_notes, '').split(_senses);
    final first = senses.first.replaceAll(_shortenings, '').trim();
    return first.isEmpty ? '[${part.text}]' : first;
  }

  String get pinyin {
    final buffer = StringBuffer();
    var opensPhrase = true;
    var joins = true;
    for (var index = 0; index < parts.length; index += 1) {
      final part = parts[index];
      if (part.isPunctuation) {
        final mark = _marks[part.text] ?? part.text;
        final opens = _opening.contains(mark);
        if (opens && buffer.isNotEmpty) {
          buffer.write(' ');
        }
        buffer.write(mark);
        joins = opens;
        opensPhrase = opensPhrase || '.?!…'.contains(mark) || opens;
        continue;
      }
      final reading = part.pinyin.isEmpty ? part.text : part.pinyin;
      if (!joins && !_isAttached(index)) {
        buffer.write(' ');
      }
      buffer.write(opensPhrase ? _capitalized(reading) : reading);
      opensPhrase = false;
      joins = false;
    }
    return buffer.toString();
  }

  bool _isAttached(int index) {
    if (parts[index].text == '们') {
      return true;
    }
    if (index == 0 || !_attached.contains(parts[index].text)) {
      return false;
    }
    if (parts[index - 1].kinds.first != WordKind.verb) {
      return false;
    }
    final closes = index + 1 == parts.length || parts[index + 1].isPunctuation;
    return parts[index].text != '了' || !closes;
  }

  static String _capitalized(String text) {
    return text[0].toUpperCase() + text.substring(1);
  }
}
