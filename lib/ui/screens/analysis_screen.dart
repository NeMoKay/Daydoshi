import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../domain/analysis/sentence.dart';
import '../../domain/analysis/study_prompts.dart';
import '../services_scope.dart';
import '../study_scope.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../widgets/dialogs.dart';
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
    await Clipboard.setData(ClipboardData(text: prompt));
    if (mounted) {
      showNote(
        context,
        'Запрос о предложении ${sentence.number} скопирован. '
        'Вставь его в любую нейросеть.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final selected = _selected;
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
                  Text('Разбор', style: AppText.display(context, size: 28)),
                  const Spacer(),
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
      borderRadius: BorderRadius.circular(26),
      borderSide: BorderSide(color: palette.surface, width: 2),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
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
        if (_sentences.isNotEmpty) ...[
          const SizedBox(height: 14),
          ReadingSwitches(layers: _layers, onToggled: _toggleLayer),
          const SizedBox(height: 14),
          Flexible(
            child: Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: BorderRadius.circular(28),
              ),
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
            ),
          ),
        ],
      ],
    );
  }

  Widget _details(BuildContext context, Sentence? selected) {
    final palette = Palette.of(context);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(32),
      ),
      child: selected == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  _field.text.trim().isEmpty
                      ? 'Здесь появится разбор: что значит каждое слово, '
                            'почему оно стоит на своём месте и какая тут '
                            'грамматика, с примерами.'
                      : 'Китайских предложений в этом тексте не нашлось.',
                  textAlign: TextAlign.center,
                  style: AppText.muted(context).copyWith(fontSize: 16),
                ),
              ),
            )
          : SentenceDetails(
              key: ValueKey('$_version-${selected.number}'),
              sentence: selected,
              translating: _translator != null,
            ),
    );
  }
}
