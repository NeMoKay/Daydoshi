import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../app/text_studio.dart';
import '../../domain/analysis/study_prompts.dart';
import '../../domain/word_list.dart';
import '../copy_text.dart';
import '../plural.dart';
import '../services_scope.dart';
import '../study_scope.dart';
import '../theme/app_icons.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../theme/paper_depth.dart';
import '../theme/topic_look.dart';
import '../widgets/dialogs.dart';
import '../widgets/copy_button.dart';
import '../widgets/paper_cover.dart';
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
    final isCopied = await copyText(context, prompt);
    if (isCopied && mounted) {
      showNote(
        context,
        'Запрос со словами списка скопирован. Вставь его в любую нейросеть, '
        'а её ответ вставь на вкладке «разбор».',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1240),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(width: 340, child: _cover(context)),
                const SizedBox(width: 20),
                Expanded(child: _page(context)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _cover(BuildContext context) {
    final palette = Palette.of(context);
    final look = TopicLook.of(widget.list);
    final paper = palette.paper(look.paper);
    final text = _text;
    return PaperCover(
      paper: paper,
      sign: look.sign,
      signPlace: const Alignment(1.5, 0.1),
      waveHeight: 170,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(26, 24, 26, 26),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: RoundIconButton(
                icon: AppIcons.x,
                tooltip: 'Назад',
                color: palette.surface,
                foreground: palette.text,
                onPressed: () {
                  Navigator.of(context).pop();
                },
              ),
            ),
            const SizedBox(height: 22),
            Text(
              text.title,
              style: AppText.hanzi(
                context,
                size: 40,
              ).copyWith(height: 1.2, color: paper.onPocket),
            ),
            const SizedBox(height: 8),
            Text(
              text.translation,
              style: AppText.heading(
                context,
                size: 19,
              ).copyWith(color: paper.onPocket),
            ),
            const SizedBox(height: 10),
            Text(
              'Из списка «${widget.list.title}» здесь '
              '${wordsCount(text.listWords)}.',
              style: AppText.body(context).copyWith(color: paper.onPocket),
            ),
            const Spacer(),
            _player(context),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: PillButton(
                    label: 'Новая история',
                    icon: AppIcons.starFour,
                    color: palette.surface,
                    foreground: palette.text,
                    compact: true,
                    onPressed: _writeNew,
                  ),
                ),
                if (_position > 0 && !_playing) ...[
                  const SizedBox(width: 10),
                  RoundIconButton(
                    icon: AppIcons.arrowCounterClockwise,
                    tooltip: 'Слушать сначала',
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
    );
  }

  Widget _page(BuildContext context) {
    final palette = Palette.of(context);
    final text = _text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: ReadingSwitches(layers: _layers, onToggled: _toggleLayer),
            ),
            PillButton(
              label: 'Запрос для нейросети',
              color: palette.surface,
              foreground: palette.text,
              compact: true,
              onPressed: _copyPrompt,
            ),
            const SizedBox(width: 10),
            CopyButton(
              text: [for (final sentence in text.sentences) sentence.chinese]
                  .join('\n'),
              tooltip: 'Скопировать историю',
              size: 44,
              color: palette.surface,
            ),
          ],
        ),
        const SizedBox(height: 16),
        Expanded(
          child: PaperSheet(
            radius: 32,
            clips: true,
            child: ValueListenableBuilder<String?>(
              valueListenable: _speaker!.playing,
              builder: (context, playing, child) {
                return AnimatedSwitcher(
                  duration: AppMotion.change,
                  switchInCurve: AppMotion.arrive,
                  child: ListView.builder(
                    key: ValueKey(text.code),
                    padding: const EdgeInsets.all(16),
                    itemCount: text.sentences.length,
                    itemBuilder: (context, index) {
                      return _sentence(context, index, playing);
                    },
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _sentence(BuildContext context, int index, String? playing) {
    final palette = Palette.of(context);
    final sentence = _text.sentences[index];
    return SentenceBlock(
      sentence: sentence,
      layers: _layers,
      highlighted: playing == sentence.audio,
      onPressed: () {
        _playOne(index);
      },
      action: Row(
        children: [
          CopyButton(
            text: sentence.chinese,
            tooltip: 'Скопировать предложение ${sentence.number}',
          ),
          const SizedBox(width: 8),
          RoundIconButton(
            icon: AppIcons.lightbulb,
            tooltip: 'Разобрать предложение ${sentence.number}',
            size: 38,
            color: palette.surfaceMuted,
            foreground: palette.text,
            onPressed: () {
              _explain(sentence.number);
            },
          ),
        ],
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
      radius: 26,
      depth: PaperDepth.lifted,
      onPressed: _togglePlaying,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
      child: Row(
        children: [
          Icon(
            _playing ? AppIcons.stopCircleFill : AppIcons.playCircleFill,
            size: 40,
            color: palette.onStrong,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              _playing ? 'остановить' : waiting,
              style: AppText.title(context)
                  .copyWith(height: 1.2, color: palette.onStrong),
            ),
          ),
        ],
      ),
    );
  }
}
