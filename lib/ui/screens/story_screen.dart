import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../app/text_studio.dart';
import '../../domain/analysis/study_prompts.dart';
import '../../domain/word_list.dart';
import '../plural.dart';
import '../services_scope.dart';
import '../study_scope.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../widgets/dialogs.dart';
import '../widgets/pressable.dart';
import '../widgets/reading_switches.dart';
import '../widgets/sentence_block.dart';
import 'analysis_screen.dart';

Future<void> openStory(BuildContext context, WordList list) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (context) {
        return StoryScreen(list: list);
      },
    ),
  );
}

class StoryScreen extends StatefulWidget {
  const StoryScreen({super.key, required this.list});

  final WordList list;

  @override
  State<StoryScreen> createState() {
    return _StoryScreenState();
  }
}

class _StoryScreenState extends State<StoryScreen> {
  static const Duration _change = Duration(milliseconds: 320);

  ReadingText? _opened;
  Speaker? _speaker;
  final Set<ReadingLayer> _layers = {};
  int _position = 0;
  bool _playing = false;

  ReadingText get _text {
    return _opened!;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _speaker = ServicesScope.of(context).speaker;
    _opened ??= StudyScope.of(context).openStory(widget.list);
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  void _writeNew() {
    _stop();
    final story = StudyScope.of(context).writeStory(widget.list, after: _text);
    setState(() {
      _opened = story;
      _position = 0;
    });
  }

  void _toggleLayer(ReadingLayer layer) {
    setState(() {
      if (!_layers.remove(layer)) {
        _layers.add(layer);
      }
    });
  }

  void _stop() {
    _playing = false;
    _speaker?.stop();
  }

  Future<void> _togglePlaying() async {
    if (_playing) {
      setState(_stop);
      return;
    }
    setState(() {
      _playing = true;
    });
    final text = _text;
    while (_position < text.sentences.length) {
      final audio = text.sentences[_position].audio;
      final finished = audio == null || await _speaker!.play(audio);
      if (!mounted || !_playing || !finished || text != _text) {
        break;
      }
      setState(() {
        _position += 1;
      });
    }
    if (mounted && text == _text) {
      setState(() {
        _playing = false;
        if (_position == text.sentences.length) {
          _position = 0;
        }
      });
    }
  }

  void _startOver() {
    setState(() {
      _stop();
      _position = 0;
    });
  }

  void _playOne(int index) {
    setState(() {
      _playing = false;
      _position = index;
    });
    _speaker!.play(_text.sentences[index].audio!);
  }

  void _explain(int number) {
    setState(_stop);
    openAnalysis(context, sentences: _text.sentences, number: number);
  }

  Future<void> _copyPrompt() async {
    final prompt = StudyPrompts.story(widget.list);
    await Clipboard.setData(ClipboardData(text: prompt));
    if (mounted) {
      showNote(
        context,
        'Запрос со словами списка скопирован. Вставь его в любую нейросеть, '
        'а её ответ вставь на вкладке «разбор».',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final text = _text;
    final words = wordsCount(text.listWords);
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    RoundIconButton(
                      icon: AppIcons.x,
                      tooltip: 'Назад',
                      color: palette.surface,
                      foreground: palette.text,
                      onPressed: () {
                        Navigator.of(context).pop();
                      },
                    ),
                    const Spacer(),
                    RoundIconButton(
                      icon: AppIcons.copy,
                      tooltip: 'Скопировать запрос для нейросети',
                      color: palette.surface,
                      foreground: palette.text,
                      onPressed: _copyPrompt,
                    ),
                    const SizedBox(width: 8),
                    PillButton(
                      label: 'Новая история',
                      icon: AppIcons.starFour,
                      color: palette.highlight,
                      foreground: palette.onHighlight,
                      compact: true,
                      onPressed: _writeNew,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(text.title, style: AppText.hanzi(context, size: 32)),
                const SizedBox(height: 4),
                Text(
                  '${text.translation} · из списка «${widget.list.title}» '
                  'здесь $words',
                  style: AppText.muted(context),
                ),
                const SizedBox(height: 14),
                ReadingSwitches(layers: _layers, onToggled: _toggleLayer),
                const SizedBox(height: 14),
                Expanded(
                  child: Container(
                    width: double.infinity,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: palette.surface,
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: ValueListenableBuilder<String?>(
                      valueListenable: _speaker!.playing,
                      builder: (context, playing, child) {
                        return AnimatedSwitcher(
                          duration: _change,
                          child: ListView(
                            key: ValueKey(text.code),
                            padding: const EdgeInsets.all(14),
                            children: [
                              for (final sentence in text.sentences)
                                SentenceBlock(
                                  sentence: sentence,
                                  layers: _layers,
                                  highlighted: playing == sentence.audio,
                                  onPressed: () {
                                    _playOne(sentence.number - 1);
                                  },
                                  action: RoundIconButton(
                                    icon: AppIcons.lightbulb,
                                    tooltip:
                                        'Разобрать предложение '
                                        '${sentence.number}',
                                    size: 38,
                                    color: palette.surfaceMuted,
                                    foreground: palette.text,
                                    onPressed: () {
                                      _explain(sentence.number);
                                    },
                                  ),
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(child: _player(context)),
                    if (_position > 0 && !_playing) ...[
                      const SizedBox(width: 10),
                      RoundIconButton(
                        icon: AppIcons.arrowCounterClockwise,
                        tooltip: 'Слушать сначала',
                        size: 62,
                        color: palette.surface,
                        foreground: palette.text,
                        onPressed: _startOver,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _player(BuildContext context) {
    final palette = Palette.of(context);
    final waiting = _position == 0
        ? 'слушать подряд'
        : 'продолжить с предложения ${_position + 1}';
    return Pressable(
      semanticLabel: _playing ? 'Остановить' : 'Слушать историю',
      color: palette.strong,
      radius: 22,
      onPressed: _togglePlaying,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      child: Row(
        children: [
          Icon(
            _playing ? AppIcons.stopCircleFill : AppIcons.playCircleFill,
            size: 38,
            color: palette.onStrong,
          ),
          const SizedBox(width: 14),
          Text(
            _playing ? 'остановить' : waiting,
            style: AppText.body(context).copyWith(color: palette.onStrong),
          ),
        ],
      ),
    );
  }
}
