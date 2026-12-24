import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../domain/analysis/sentence.dart';
import '../../domain/analysis/sentence_guide.dart';
import '../../domain/analysis/word_order.dart';
import '../../domain/word_example.dart';
import '../study_scope.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import 'sound_button.dart';
import 'toned_pinyin.dart';

class SentenceDetails extends StatefulWidget {
  const SentenceDetails({super.key, required this.sentence});

  final Sentence sentence;

  @override
  State<SentenceDetails> createState() {
    return _SentenceDetailsState();
  }
}

class _SentenceDetailsState extends State<SentenceDetails> {
  List<WordNote>? _words;
  List<GrammarNote> _grammar = const [];
  WordOrder? _order;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_words == null) {
      final guide = StudyScope.of(context).texts.guide;
      _words = guide.wordNotes(widget.sentence);
      _grammar = guide.grammarNotes(widget.sentence);
      _order = guide.orderOf(widget.sentence);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sentence = widget.sentence;
    final palette = Palette.of(context);
    final audio = sentence.audio;
    final order = _order;
    return ListView(
      padding: const EdgeInsets.fromLTRB(28, 26, 28, 28),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: SelectableText(
                sentence.chinese,
                style: AppText.hanzi(context, size: 32),
              ),
            ),
            if (audio != null) ...[
              const SizedBox(width: 12),
              SoundButton.round(asset: audio, size: 40),
            ],
          ],
        ),
        const SizedBox(height: 8),
        TonedPinyin(pinyin: sentence.pinyin, size: 18),
        const SizedBox(height: 8),
        if (sentence.translation.isEmpty)
          SelectableText(
            'Дословно: ${sentence.literal}',
            style: AppText.muted(context).copyWith(fontSize: 15),
          )
        else
          SelectableText(sentence.translation, style: AppText.body(context)),
        const SizedBox(height: 26),
        Text('Разбор по словам', style: AppText.display(context, size: 20)),
        const SizedBox(height: 4),
        Text(
          'Слово, часть речи, роль в предложении и объяснение',
          style: AppText.muted(context),
        ),
        const SizedBox(height: 12),
        for (final note in _words ?? const <WordNote>[]) _WordRow(note: note),
        const SizedBox(height: 24),
        if (order != null && order.steps.length > 1) ...[
          Text(
            'Почему такой порядок слов',
            style: AppText.display(context, size: 20),
          ),
          const SizedBox(height: 12),
          _OrderCard(order: order),
          const SizedBox(height: 24),
        ],
        if (_grammar.isNotEmpty) ...[
          Text(
            'Почему выбраны эти конструкции',
            style: AppText.display(context, size: 20),
          ),
          const SizedBox(height: 12),
          for (final note in _grammar) _GrammarCard(note: note),
        ],
        const SizedBox(height: 10),
        Text(
          'Разбор делает само приложение по правилам, без интернета. В сложных '
          'фразах оно может ошибиться. Тогда скопируй запрос для нейросети '
          'кнопкой сверху.',
          style: AppText.muted(context).copyWith(color: palette.textMuted),
        ),
      ],
    );
  }
}

class _WordRow extends StatelessWidget {
  const _WordRow({required this.note});

  static const int _glossLimit = 90;

  final WordNote note;

  String get _gloss {
    final gloss = note.part.gloss;
    if (gloss.isEmpty) {
      return 'перевода в словаре нет';
    }
    if (gloss.length <= _glossLimit) {
      return gloss;
    }
    final cut = gloss.lastIndexOf(RegExp('[;,]'), _glossLimit);
    return '${gloss.substring(0, cut < 1 ? _glossLimit : cut)}…';
  }

  String get _reason {
    final reason = note.role.reason;
    return reason[0].toUpperCase() + reason.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final part = note.part;
    final word = part.word;
    final audio = word == null ? null : SpeechAssets.word(word);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: palette.track)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 118,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(part.text, style: AppText.hanzi(context, size: 25)),
                if (part.pinyin.isNotEmpty)
                  TonedPinyin(
                    pinyin: part.pinyin,
                    size: 15,
                    count: part.text.length,
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_gloss, style: AppText.body(context)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _Tag(text: note.partOfSpeech),
                    _Tag(text: note.role.title, strong: true),
                  ],
                ),
                const SizedBox(height: 6),
                Text(_reason, style: AppText.muted(context)),
              ],
            ),
          ),
          SizedBox(
            width: 40,
            child: audio == null
                ? null
                : Align(
                    alignment: Alignment.topRight,
                    child: SoundButton.inline(asset: audio),
                  ),
          ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.text, this.strong = false});

  final String text;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: strong ? palette.surfaceMuted : null,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: palette.cardMark),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        child: Text(text, style: AppText.body(context).copyWith(fontSize: 13)),
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order});

  final WordOrder order;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final step in order.steps)
              DecoratedBox(
                decoration: BoxDecoration(
                  color: palette.surfaceMuted,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 7, 12, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        step.title,
                        style: AppText.muted(context).copyWith(fontSize: 13),
                      ),
                      const SizedBox(height: 2),
                      Text(step.text, style: AppText.hanzi(context, size: 21)),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        for (final reason in order.reasons)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(reason, style: AppText.body(context)),
          ),
      ],
    );
  }
}

class _Reason extends StatelessWidget {
  const _Reason({required this.title, required this.text});

  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppText.muted(context)),
          const SizedBox(height: 2),
          Text(text, style: AppText.body(context)),
        ],
      ),
    );
  }
}

class _GrammarCard extends StatelessWidget {
  const _GrammarCard({required this.note});

  final GrammarNote note;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final point = note.point;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(20, 18, 16, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: palette.cardMark, width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            point.title,
            style: AppText.title(context).copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          DecoratedBox(
            decoration: BoxDecoration(
              color: palette.surfaceMuted,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              child: Text(point.formula, style: AppText.body(context)),
            ),
          ),
          _Reason(
            title: 'Почему она здесь: ${note.use.fragment}',
            text: note.use.reason,
          ),
          _Reason(title: 'Почему не другая', text: note.use.otherwise),
          _Reason(title: 'Правило', text: point.explanation),
          for (final example in note.examples) _ExampleRow(example: example),
        ],
      ),
    );
  }
}

class _ExampleRow extends StatelessWidget {
  const _ExampleRow({required this.example});

  final WordExample example;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(example.chinese, style: AppText.hanzi(context, size: 22)),
                TonedPinyin(pinyin: example.pinyin, size: 14),
                Text(example.translation, style: AppText.muted(context)),
              ],
            ),
          ),
          SoundButton.inline(asset: SpeechAssets.example(example)),
        ],
      ),
    );
  }
}
