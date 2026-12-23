import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../domain/word_example.dart';
import '../../domain/word_list.dart';
import '../services_scope.dart';
import '../study_scope.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../widgets/pressable.dart';

Future<void> openReading(BuildContext context, WordList list) {
  final variant = DateTime.now().millisecondsSinceEpoch % 100000;
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (context) {
        return ReadingScreen(list: list, firstVariant: variant);
      },
    ),
  );
}

class ReadingScreen extends StatefulWidget {
  const ReadingScreen({
    super.key,
    required this.list,
    required this.firstVariant,
  });

  final WordList list;
  final int firstVariant;

  @override
  State<ReadingScreen> createState() {
    return _ReadingScreenState();
  }
}

class _ReadingScreenState extends State<ReadingScreen> {
  late int _variant = widget.firstVariant;
  List<WordExample> _phrases = const [];
  Speaker? _speaker;
  bool _pinyin = false;
  bool _translation = false;
  bool _spaces = false;
  bool _playing = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _speaker = ServicesScope.of(context).speaker;
    if (_phrases.isEmpty) {
      _phrases = _load();
    }
  }

  @override
  void dispose() {
    _playing = false;
    _speaker?.stop();
    super.dispose();
  }

  List<WordExample> _load() {
    return StudyScope.of(context).readingFor(widget.list, variant: _variant);
  }

  void _renew() {
    _stop();
    setState(() {
      _variant += 1;
      _phrases = _load();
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
    final phrases = _phrases;
    for (final phrase in phrases) {
      final finished = await _speaker!.play(SpeechAssets.example(phrase));
      if (!mounted || !_playing || !finished || phrases != _phrases) {
        break;
      }
    }
    if (mounted && phrases == _phrases) {
      setState(() {
        _playing = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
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
                    PillButton(
                      label: 'Другие фразы',
                      icon: AppIcons.arrowClockwise,
                      color: palette.surface,
                      foreground: palette.text,
                      compact: true,
                      onPressed: _renew,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  'Чтение',
                  style: AppText.display(
                    context,
                    size: 30,
                  ).copyWith(fontWeight: FontWeight.w700),
                ),
                Text(widget.list.title, style: AppText.muted(context)),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoicePill(
                      label: 'Пиньинь',
                      selected: _pinyin,
                      onPressed: () {
                        setState(() {
                          _pinyin = !_pinyin;
                        });
                      },
                    ),
                    ChoicePill(
                      label: 'Перевод',
                      selected: _translation,
                      onPressed: () {
                        setState(() {
                          _translation = !_translation;
                        });
                      },
                    ),
                    ChoicePill(
                      label: 'Пробелы',
                      selected: _spaces,
                      onPressed: () {
                        setState(() {
                          _spaces = !_spaces;
                        });
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: Container(
                    width: double.infinity,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: palette.surface,
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: ListView(
                      key: ValueKey(_variant),
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                      children: [
                        for (final phrase in _phrases)
                          _PhraseBlock(
                            phrase: phrase,
                            showsPinyin: _pinyin,
                            showsTranslation: _translation,
                            showsSpaces: _spaces,
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Pressable(
                  semanticLabel: _playing ? 'Остановить' : 'Слушать все фразы',
                  color: palette.strong,
                  radius: 22,
                  onPressed: _togglePlaying,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _playing
                            ? AppIcons.stopCircleFill
                            : AppIcons.playCircleFill,
                        size: 38,
                        color: palette.onStrong,
                      ),
                      const SizedBox(width: 14),
                      Text(
                        _playing ? 'остановить' : 'слушать подряд',
                        style: AppText.body(context)
                            .copyWith(color: palette.onStrong),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PhraseBlock extends StatelessWidget {
  const _PhraseBlock({
    required this.phrase,
    required this.showsPinyin,
    required this.showsTranslation,
    required this.showsSpaces,
  });

  final WordExample phrase;
  final bool showsPinyin;
  final bool showsTranslation;
  final bool showsSpaces;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final speaker = ServicesScope.of(context).speaker;
    final asset = SpeechAssets.example(phrase);
    return ValueListenableBuilder<String?>(
      valueListenable: speaker.playing,
      builder: (context, playing, child) {
        return Pressable(
          color: playing == asset ? palette.surfaceMuted : palette.surface,
          radius: 18,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          onPressed: () {
            speaker.play(asset);
          },
          child: child!,
        );
      },
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              showsSpaces ? phrase.parts.join(' ') : phrase.chinese,
              style: AppText.hanzi(context, size: 27),
            ),
            if (showsPinyin) ...[
              const SizedBox(height: 4),
              Text(
                phrase.pinyin,
                style: AppText.pinyin(
                  context,
                  size: 16,
                ).copyWith(color: palette.textMuted),
              ),
            ],
            if (showsTranslation) ...[
              const SizedBox(height: 8),
              Divider(height: 1, color: palette.track),
              const SizedBox(height: 8),
              Text(phrase.translation, style: AppText.muted(context)),
            ],
          ],
        ),
      ),
    );
  }
}
