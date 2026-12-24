import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../domain/pinyin_table.dart';
import '../../domain/syllable.dart';
import '../../domain/word.dart';
import '../services_scope.dart';
import '../../domain/study_settings.dart';
import '../study_scope.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../theme/paper_depth.dart';
import '../widgets/pressable.dart';
import '../widgets/sub_page.dart';
import '../widgets/tone_shape.dart';

class PinyinScreen extends StatefulWidget {
  const PinyinScreen({super.key});

  @override
  State<PinyinScreen> createState() {
    return _PinyinScreenState();
  }
}

class _PinyinScreenState extends State<PinyinScreen> {
  PinyinTable? _table;
  String _initial = PinyinTable.groups.first.first;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _table ??= PinyinTable(StudyScope.of(context).courseWords);
  }

  @override
  Widget build(BuildContext context) {
    final rows = _table!.rowsOf(_initial);
    return SubPage(
      title: 'Таблица пиньиня',
      sign: '音',
      paper: 4,
      note: 'звучат слова из HSK 1–${StudySettings.highestLevel}',
      children: [
        Text(
          'Выбери начало слога и нажимай на клетки. В клетке слово, где этот '
          'слог стоит с таким тоном. Прочерк значит, что в словах '
          'HSK 1–${StudySettings.highestLevel} такого сочетания нет.',
          style: AppText.muted(context),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 18,
          runSpacing: 10,
          children: [
            for (final group in PinyinTable.groups)
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [for (final initial in group) _choice(initial)],
              ),
          ],
        ),
        const SizedBox(height: 18),
        PaperSheet(
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 18),
          child: Column(
            children: [
              const _ToneHeader(),
              for (final row in rows) _SyllableRow(row: row),
            ],
          ),
        ),
      ],
    );
  }

  Widget _choice(String initial) {
    final palette = Palette.of(context);
    final chosen = initial == _initial;
    final none = initial == PinyinTable.withoutInitial;
    return Pressable(
      semanticLabel: none ? 'Без согласного' : 'Начало $initial',
      color: chosen ? palette.strong : palette.surface,
      radius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
      onPressed: () {
        setState(() {
          _initial = initial;
        });
      },
      child: ExcludeSemantics(
        child: Text(
          none ? 'без согласного' : initial,
          style: AppText.body(context)
              .copyWith(color: chosen ? palette.onStrong : palette.text),
        ),
      ),
    );
  }
}

class _ToneHeader extends StatelessWidget {
  const _ToneHeader();

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          const SizedBox(width: _SyllableRow._plainWidth),
          for (final tone in _SyllableRow._tones)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Center(
                  child: ToneShape(
                    tone: tone,
                    color: palette.toneColor(tone),
                    size: const Size(30, 22),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SyllableRow extends StatelessWidget {
  const _SyllableRow({required this.row});

  static const double _plainWidth = 86;
  static const List<int> _tones = [1, 2, 3, 4, Syllable.neutralTone];

  final PinyinRow row;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: _plainWidth,
            child: Text(row.plain, style: AppText.title(context)),
          ),
          for (final tone in _tones)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(left: 8),
                child: _ToneCell(
                  plain: row.plain,
                  tone: tone,
                  word: row.words[tone],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ToneCell extends StatelessWidget {
  const _ToneCell({
    required this.plain,
    required this.tone,
    required this.word,
  });

  static const double _height = 58;

  final String plain;
  final int tone;
  final Word? word;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final shown = word;
    if (shown == null) {
      return SizedBox(
        height: _height,
        child: Center(child: Text('–', style: AppText.muted(context))),
      );
    }
    final speaker = ServicesScope.of(context).speaker;
    final asset = SpeechAssets.word(shown)!;
    final syllable = Syllable.split(plain).single.copyWith(tone: tone);
    return ValueListenableBuilder<String?>(
      valueListenable: speaker.playing,
      builder: (context, playing, child) {
        return Pressable(
          semanticLabel: '${syllable.text}, ${shown.hanzi}',
          color: playing == asset ? palette.track : palette.surfaceMuted,
          radius: 16,
          onPressed: () {
            speaker.play(asset);
          },
          child: child!,
        );
      },
      child: ExcludeSemantics(
        child: SizedBox(
          height: _height,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                syllable.text,
                style: AppText.pinyin(
                  context,
                  size: 15,
                ).copyWith(color: palette.toneColor(tone)),
              ),
              Text(shown.hanzi, style: AppText.hanzi(context, size: 19)),
            ],
          ),
        ),
      ),
    );
  }
}
