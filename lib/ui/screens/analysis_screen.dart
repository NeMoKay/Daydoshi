import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../domain/analysis/sentence.dart';
import '../../domain/analysis/study_prompts.dart';
import '../../domain/spoken_phrase.dart';
import '../copy_text.dart';
import '../services_scope.dart';
import '../speaking/phrase_dialog.dart';
import '../study_scope.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../theme/paper_depth.dart';
import '../widgets/analysis_invitation.dart';
import '../widgets/dialogs.dart';
import '../widgets/phrase_choice.dart';
import '../widgets/pressable.dart';
import '../widgets/reading_switches.dart';
import '../widgets/sentence_block.dart';
import '../widgets/sentence_details.dart';

Future<void> openAnalysis(
  BuildContext context, {
  required List<Sentence> sentences,
  required int number,
}) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (context) {
        return Scaffold(
          body: AnalysisScreen(
            sentences: sentences,
            number: number,
            onClose: () {
              Navigator.of(context).pop();
            },
          ),
        );
      },
    ),
  );
}

class AnalysisScreen extends StatefulWidget {
  const AnalysisScreen({
    super.key,
    this.sentences = const [],
    this.number = 1,
    this.text = '',
    this.onTextChanged,
    this.onClose,
  });

  final List<Sentence> sentences;
  final int number;
  final String text;
  final ValueChanged<String>? onTextChanged;
  final VoidCallback? onClose;

  @override
  State<AnalysisScreen> createState() {
    return _AnalysisScreenState();
  }
}

class _AnalysisScreenState extends State<AnalysisScreen> {
  static const Duration _delay = Duration(milliseconds: 250);
  static const double _fieldRadius = 26;

  late final TextEditingController _field = TextEditingController(
    text: widget.text,
  );
  late List<Sentence> _sentences = widget.sentences;
  late int _number = widget.number;
  final Set<ReadingLayer> _layers = {};
  Speaker? _speaker;
  Translator? _translator;
  Timer? _timer;
  int _version = 0;
  int _reading = 0;

  Sentence? get _selected {
    for (final sentence in _sentences) {
      if (sentence.number == _number) {
        return sentence;
      }
    }
    return null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _speaker = ServicesScope.of(context).speaker;
    _translator = ServicesScope.of(context).translator;
    if (_version == 0 && widget.text.isNotEmpty) {
      _sentences = StudyScope.of(context).texts.readPasted(widget.text);
      _translate();
    }
    _version += 1;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _speaker?.stop();
    _field.dispose();
    super.dispose();
  }

  void _schedule(String text) {
    widget.onTextChanged?.call(text);
    _timer?.cancel();
    _timer = Timer(_delay, _read);
  }

  void _read() {
    final text = _field.text;
    final texts = StudyScope.of(context).texts;
    setState(() {
      _sentences = text.trim().isEmpty
          ? widget.sentences
          : texts.readPasted(text);
      _number = 1;
      _version += 1;
    });
    _translate();
  }

  void _insert(String text) {
    _timer?.cancel();
    _field.text = text;
    widget.onTextChanged?.call(text);
    _read();
  }

  Sentence? get _untranslated {
    final selected = _selected;
    if (selected != null && selected.translation.isEmpty) {
      return selected;
    }
    for (final sentence in _sentences) {
      if (sentence.translation.isEmpty) {
        return sentence;
      }
    }
    return null;
  }

  Future<void> _translate() async {
    _reading += 1;
    final reading = _reading;
    while (true) {
      final translator = _translator;
      final sentence = _untranslated;
      if (translator == null || sentence == null) {
        return;
      }
      final translation = await translator.translate(sentence.chinese);
      if (!mounted || reading != _reading) {
        return;
      }
      setState(() {
        if (translation == null) {
          _translator = null;
          return;
        }
        final readable = [translation, sentence.literal, '…'].firstWhere((
          text,
        ) {
          return text.isNotEmpty;
        });
        _sentences = [
          for (final other in _sentences)
            other.number == sentence.number
                ? other.withTranslation(readable)
                : other,
        ];
      });
    }
  }

  void _toggleLayer(ReadingLayer layer) {
    setState(() {
      if (!_layers.remove(layer)) {
        _layers.add(layer);
      }
    });
  }

  void _select(Sentence sentence) {
    setState(() {
      _number = sentence.number;
    });
  }

  Future<void> _copyPrompt(Sentence sentence) async {
    final prompt = StudyPrompts.explanation(sentence, _sentences);
    final isCopied = await copyText(context, prompt);
    if (isCopied && mounted) {
      showNote(
        context,
        'Запрос о предложении ${sentence.number} скопирован. '
        'Вставь его в любую нейросеть.',
      );
    }
  }

  void _sayAloud(Sentence sentence, SpokenPhrase phrase) {
    showPhraseDialog(
      context,
      phrase: phrase,
      translation: sentence.translation,
      topic: sentence.chinese,
      asset: sentence.audio,
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final selected = _selected;
    final phrase = selected == null
        ? null
        : SpokenPhrase.read(selected.chinese, selected.pinyin);
    final close = widget.onClose;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1240),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  if (close != null) ...[
                    RoundIconButton(
                      icon: AppIcons.x,
                      tooltip: 'Назад',
                      color: palette.surface,
                      foreground: palette.text,
                      onPressed: close,
                    ),
                    const SizedBox(width: 16),
                  ],
                  Text('Разбор', style: AppText.display(context, size: 32)),
                  const Spacer(),
                  if (phrase != null && phrase.isComfortable) ...[
                    PillButton(
                      label: 'Сказать вслух',
                      icon: AppIcons.microphone,
                      color: palette.surface,
                      foreground: palette.text,
                      compact: true,
                      onPressed: () {
                        _sayAloud(selected!, phrase);
                      },
                    ),
                    const SizedBox(width: 10),
                  ],
                  PillButton(
                    label: 'Запрос для нейросети',
                    icon: AppIcons.copy,
                    color: palette.surface,
                    foreground: palette.text,
                    compact: true,
                    onPressed: selected == null
                        ? null
                        : () {
                            _copyPrompt(selected);
                          },
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(flex: 9, child: _source(context)),
                    const SizedBox(width: 18),
                    Expanded(flex: 11, child: _details(context, selected)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _source(BuildContext context) {
    final palette = Palette.of(context);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(_fieldRadius),
      borderSide: BorderSide(color: palette.surface, width: 2),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(_fieldRadius),
            boxShadow: PaperShadow.of(palette, PaperDepth.low),
          ),
          child: TextField(
            controller: _field,
            autofocus: _sentences.isEmpty,
            minLines: 3,
            maxLines: 6,
            onChanged: _schedule,
            cursorColor: palette.accent,
            style: AppText.body(context).copyWith(fontSize: 19),
            decoration: InputDecoration(
              hintText:
                  'Вставь сюда предложение или целый текст на китайском. '
                  'Можно вместе с номерами, пиньинем и переводом.',
              hintStyle: AppText.muted(context).copyWith(fontSize: 16),
              hintMaxLines: 4,
              filled: true,
              fillColor: palette.surface,
              hoverColor: palette.surface,
              contentPadding: const EdgeInsets.all(20),
              enabledBorder: border,
              focusedBorder: border.copyWith(
                borderSide: BorderSide(color: palette.accent, width: 2),
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        if (_sentences.isEmpty)
          Flexible(child: _phrases(context))
        else ...[
          ReadingSwitches(layers: _layers, onToggled: _toggleLayer),
          const SizedBox(height: 14),
          Flexible(child: _list(context)),
        ],
      ],
    );
  }

  Widget _phrases(BuildContext context) {
    final controller = StudyScope.of(context);
    return PhraseChoice(
      title: controller.learnedHere() == 0
          ? 'Фразы для начала'
          : 'Фразы с твоими словами',
      words: controller.phraseWords(),
      onChosen: (word) {
        _insert(word.exampleChinese);
      },
    );
  }

  Widget _list(BuildContext context) {
    return PaperSheet(
      radius: 32,
      clips: true,
      child: ListView(
        key: ValueKey(_version),
        shrinkWrap: true,
        padding: const EdgeInsets.all(12),
        children: [
          for (final sentence in _sentences)
            SentenceBlock(
              sentence: sentence,
              layers: _layers,
              size: 23,
              highlighted: sentence.number == _number,
              onPressed: () {
                _select(sentence);
              },
            ),
        ],
      ),
    );
  }

  Widget _details(BuildContext context, Sentence? selected) {
    if (selected == null) {
      return AnalysisInvitation(
        nothingFound: _field.text.trim().isNotEmpty,
        onExample: () {
          _insert(AnalysisInvitation.example);
        },
      );
    }
    return PaperSheet(
      radius: 34,
      clips: true,
      child: SentenceDetails(
        key: ValueKey('$_version-${selected.number}'),
        sentence: selected,
        translating: _translator != null,
      ),
    );
  }
}
