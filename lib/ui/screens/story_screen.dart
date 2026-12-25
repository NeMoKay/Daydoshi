import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../app/study_controller.dart';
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
  static const double _placeHeight = 0.3;

  ReadingText? _opened;
  Speaker? _speaker;
  StudyController? _controller;
  final Set<ReadingLayer> _layers = {};
  List<GlobalKey> _places = const [];
  int _position = 0;
  int _run = 0;
  bool _playing = false;

  ReadingText get _text {
    return _opened!;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _speaker = ServicesScope.of(context).speaker;
    final controller = StudyScope.of(context);
    _controller = controller;
    if (_opened == null) {
      _open(controller.openStory(widget.list));
      _showPlace(AppMotion.none);
    }
  }

  void _open(ReadingText text) {
    _opened = text;
    _position = _controller!.placeInStory(widget.list, text);
    _places = [for (final _ in text.sentences) GlobalKey()];
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  void _writeNew() {
    _stop();
    final story = _controller!.writeStory(widget.list, after: _text);
    setState(() {
      _open(story);
    });
  }

  void _moveTo(int position) {
    _position = position;
    _controller!.keepPlaceInStory(widget.list, _text, position);
  }

  void _showPlace(Duration duration) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final place = mounted ? _places[_position].currentContext : null;
      if (place == null) {
        return;
      }
      final isStill = MediaQuery.disableAnimationsOf(place);
      Scrollable.ensureVisible(
        place,
        alignment: _placeHeight,
        duration: isStill ? AppMotion.none : duration,
        curve: AppMotion.travel,
      );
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
    _run += 1;
    _playing = false;
    _speaker?.stop();
  }

  void _togglePlaying() {
    if (_playing) {
      setState(_stop);
    } else {
      _play();
    }
  }

  Future<void> _play() async {
    final sentences = _text.sentences;
    final run = _run += 1;
    setState(() {
      _playing = true;
    });
    var finished = true;
    while (finished && _playing) {
      _showPlace(AppMotion.page);
      final audio = sentences[_position].audio;
      finished = audio == null || await _speaker!.play(audio);
      if (!mounted || run != _run) {
        return;
      }
      final isLast = _position + 1 == sentences.length;
      setState(() {
        if (finished) {
          _moveTo(isLast ? 0 : _position + 1);
        }
        _playing = finished && !isLast;
      });
    }
  }

  void _startOver() {
    final continues = _playing;
    setState(() {
      _stop();
      _moveTo(0);
    });
    _showPlace(AppMotion.page);
    if (continues) {
      _play();
    }
  }

  void _playOne(int index) {
    setState(() {
      _run += 1;
      _playing = false;
      _moveTo(index);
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
                if (_position > 0) ...[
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
                  child: SizedBox.expand(
                    key: ValueKey(text.code),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final (index, place) in _places.indexed)
                            KeyedSubtree(
                              key: place,
                              child: _sentence(context, index, playing),
                            ),
                        ],
                      ),
                    ),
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
      marked: index == _position && _position > 0,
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
