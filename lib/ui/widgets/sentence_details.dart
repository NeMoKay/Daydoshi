import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../domain/analysis/sentence.dart';
import '../../domain/analysis/sentence_guide.dart';
import '../../domain/analysis/sentence_part.dart';
import '../../domain/analysis/word_order.dart';
import '../study_scope.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import 'copy_button.dart';
import 'example_row.dart';
import 'folding_card.dart';
import 'formula_plate.dart';
import 'paper_cover.dart';
import 'pressable.dart';
import 'sentence_words.dart';
import 'sound_button.dart';
import 'toned_pinyin.dart';

class SentenceDetails extends StatefulWidget {
  const SentenceDetails({
    super.key,
    required this.sentence,
    this.translating = false,
  });

  final Sentence sentence;
  final bool translating;

  @override
  State<SentenceDetails> createState() {
    return _SentenceDetailsState();
  }
}

class _SentenceDetailsState extends State<SentenceDetails> {
  static const double _headerShare = 0.52;
  static const int _paper = 3;

  List<WordNote>? _words;
  List<GrammarNote> _grammar = const [];
  WordOrder? _order;
  WordNote? _chosen;
  GrammarNote? _opened;
  bool _showsOrder = false;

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

  List<GrammarNote> _grammarOf(SentencePart part) {
    return _grammar.where((note) {
      return note.use.uses(part);
    }).toList();
  }

  List<int> _numbersOf(SentencePart part) {
    return [
      for (var index = 0; index < _grammar.length; index += 1)
        if (_grammar[index].use.uses(part)) index + 1,
    ];
  }

  void _choose(SentencePart part) {
    final chosen = _chosen;
    if (chosen != null && identical(chosen.part, part)) {
      _showGrammar();
      return;
    }
    final grammar = _grammarOf(part);
    setState(() {
      _chosen = _words!.firstWhere((note) {
        return identical(note.part, part);
      });
      _opened = grammar.length == 1 ? grammar.first : null;
      _showsOrder = false;
    });
  }

  void _showGrammar() {
    setState(() {
      _chosen = null;
      _opened = null;
    });
  }

  void _toggle(GrammarNote note) {
    setState(() {
      _opened = _opened == note ? null : note;
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final chosen = _chosen;
    return LayoutBuilder(
      builder: (context, size) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            WavyCover(
              paper: palette.paper(_paper),
              sign: '句',
              signSize: 230,
              signPlace: const Alignment(1.08, 0.1),
              edge: palette.surface,
              edgeHeight: 26,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: size.maxHeight * _headerShare,
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                  child: _header(context),
                ),
              ),
            ),
            Expanded(
              child: ListView(
                key: ValueKey(chosen?.part),
                padding: const EdgeInsets.fromLTRB(24, 10, 24, 24),
                children: chosen == null
                    ? _grammarView(context)
                    : _wordView(context, chosen),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _header(BuildContext context) {
    final palette = Palette.of(context);
    final sentence = widget.sentence;
    final audio = sentence.audio;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: SentenceWords(
                parts: sentence.parts,
                chosen: _chosen?.part,
                marked: _opened?.use.parts ?? const [],
                numbersOf: _numbersOf,
                onChosen: _choose,
                ink: palette.paper(_paper).onPocket,
              ),
            ),
            const SizedBox(width: 12),
            CopyButton(
              text: sentence.chinese,
              size: 40,
              color: palette.surface,
            ),
            if (audio != null) ...[
              const SizedBox(width: 8),
              SoundButton.round(asset: audio, size: 40),
            ],
          ],
        ),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: _translation(context),
        ),
      ],
    );
  }

  Widget _translation(BuildContext context) {
    final sentence = widget.sentence;
    final ink = Palette.of(context).paper(_paper).onPocket;
    if (sentence.translation.isNotEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SelectableText(
            sentence.translation,
            style: AppText.heading(context, size: 19).copyWith(color: ink),
          ),
          if (sentence.isMachineTranslated)
            Text(
              'Перевёл компьютер, возможны неточности',
              style: AppText.muted(context).copyWith(fontSize: 13, color: ink),
            ),
        ],
      );
    }
    return Text(
      widget.translating ? 'Перевожу…' : 'По словам: ${sentence.literal}',
      style: AppText.muted(context).copyWith(fontSize: 15, color: ink),
    );
  }

  List<Widget> _grammarView(BuildContext context) {
    final order = _order;
    return [
      Text('Грамматика', style: AppText.display(context, size: 20)),
      const SizedBox(height: 6),
      Text(
        _grammar.isEmpty
            ? 'Особых конструкций здесь нет. Нажми на слово в предложении, '
                  'и появится объяснение.'
            : 'Цифры под словами показывают, к какому правилу они относятся. '
                  'Нажми на слово, чтобы прочитать только про него.',
        style: AppText.muted(context),
      ),
      const SizedBox(height: 14),
      for (var index = 0; index < _grammar.length; index += 1)
        _grammarCard(_grammar[index]),
      if (order != null && order.steps.length > 1)
        FoldingCard(
          title: 'Порядок слов',
          subtitle: 'Почему слова стоят именно так',
          open: _showsOrder,
          onPressed: () {
            setState(() {
              _showsOrder = !_showsOrder;
            });
          },
          child: _OrderCard(order: order),
        ),
      const SizedBox(height: 8),
      Text(
        'Разбор делает само приложение, без интернета. В сложных фразах оно '
        'может ошибиться.',
        style: AppText.muted(context),
      ),
    ];
  }

  Widget _grammarCard(GrammarNote note) {
    return FoldingCard(
      number: _grammar.indexOf(note) + 1,
      title: note.point.title,
      subtitle: 'Здесь: ${note.use.fragment}',
      open: _opened == note,
      onPressed: () {
        _toggle(note);
      },
      child: _GrammarText(note: note),
    );
  }

  List<Widget> _wordView(BuildContext context, WordNote note) {
    final grammar = _grammarOf(note.part);
    return [
      _WordCard(note: note, onClose: _showGrammar),
      if (grammar.isNotEmpty) ...[
        const SizedBox(height: 24),
        Text(
          grammar.length == 1
              ? 'Правило с этим словом'
              : 'Правила с этим словом',
          style: AppText.display(context, size: 18),
        ),
        const SizedBox(height: 12),
        for (final rule in grammar) _grammarCard(rule),
      ],
    ];
  }
}

class _WordCard extends StatelessWidget {
  const _WordCard({required this.note, required this.onClose});

  static const int _glossLimit = 140;

  final WordNote note;
  final VoidCallback onClose;

  String get _gloss {
    final gloss = note.part.gloss;
    if (gloss.isEmpty) {
      return 'Перевода в словаре нет';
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Wrap(
                spacing: 14,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(part.text, style: AppText.hanzi(context, size: 44)),
                  if (audio != null) SoundButton.round(asset: audio, size: 40),
                  CopyButton(
                    text: part.text,
                    tooltip: 'Скопировать слово',
                    size: 40,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            RoundIconButton(
              icon: AppIcons.x,
              tooltip: 'Вернуться к грамматике',
              size: 40,
              color: palette.surfaceMuted,
              foreground: palette.text,
              onPressed: onClose,
            ),
          ],
        ),
        if (part.pinyin.isNotEmpty)
          TonedPinyin(pinyin: part.pinyin, size: 20, count: part.text.length),
        const SizedBox(height: 10),
        SelectableText(
          _gloss,
          style: AppText.body(context).copyWith(fontSize: 18),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            _Tag(text: note.partOfSpeech),
            _Tag(text: note.role.title, strong: true),
          ],
        ),
        const SizedBox(height: 10),
        Text(_reason, style: AppText.body(context)),
      ],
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

class _GrammarText extends StatelessWidget {
  const _GrammarText({required this.note});

  final GrammarNote note;

  @override
  Widget build(BuildContext context) {
    final point = note.point;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FormulaPlate(formula: point.formula),
        _Reason(title: 'Почему она здесь', text: note.use.reason),
        _Reason(title: 'Почему не другая', text: note.use.otherwise),
        _Reason(title: 'Правило', text: point.explanation),
        for (final example in note.examples) ExampleRow(example: example),
      ],
    );
  }
}
