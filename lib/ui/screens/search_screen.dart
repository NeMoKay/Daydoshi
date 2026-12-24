import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../domain/dictionary_entry.dart';
import '../lesson/meaning_card.dart';
import '../scene/lighthouse_scene.dart';
import '../scene/sea_look.dart';
import '../study_scope.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../theme/paper_depth.dart';
import '../widgets/copy_button.dart';
import '../widgets/level_badge.dart';
import '../widgets/pressable.dart';
import '../widgets/rounded_field.dart';
import '../widgets/word_cover.dart';
import '../widgets/word_details.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() {
    return _SearchScreenState();
  }
}

class _SearchScreenState extends State<SearchScreen> {
  static const Duration _delay = Duration(milliseconds: 180);

  final TextEditingController _text = TextEditingController();
  Timer? _timer;
  String _query = '';
  List<DictionaryEntry> _results = const [];
  DictionaryEntry? _selected;

  @override
  void dispose() {
    _timer?.cancel();
    _text.dispose();
    super.dispose();
  }

  void _schedule(String query) {
    _timer?.cancel();
    _timer = Timer(_delay, () {
      _search(query);
    });
  }

  void _search(String query) {
    final results = StudyScope.of(context).search(query);
    setState(() {
      _query = query.trim();
      _results = results;
      _selected = results.isEmpty ? null : results.first;
    });
  }

  void _searchExample(String query) {
    _timer?.cancel();
    _text.text = query;
    _search(query);
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selected;
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 28, 28, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text('Поиск', style: AppText.display(context, size: 32)),
              const SizedBox(width: 30),
              Expanded(
                child: RoundedField(
                  controller: _text,
                  hint: 'Иероглиф, пиньинь или перевод',
                  autofocus: true,
                  onChanged: _schedule,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Expanded(
            child: selected == null
                ? _SearchPlaceholder(query: _query, onExample: _searchExample)
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        flex: 9,
                        child: ListView.builder(
                          key: ValueKey(_query),
                          itemCount: _results.length,
                          itemBuilder: (context, index) {
                            final entry = _results[index];
                            return _ResultRow(
                              entry: entry,
                              selected: entry.id == selected.id,
                              onPressed: () {
                                setState(() {
                                  _selected = entry;
                                });
                              },
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 18),
                      Expanded(
                        flex: 11,
                        child: _EntryPanel(
                          key: ValueKey(selected.id),
                          entry: selected,
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _SearchPlaceholder extends StatelessWidget {
  const _SearchPlaceholder({required this.query, required this.onExample});

  static const double _textWidth = 440;
  static const List<String> _examples = ['море', 'chuan', '朋友', 'nǐ hǎo'];

  final String query;
  final ValueChanged<String> onExample;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final ink = SeaLook.nightOf(palette).onSky;
    return PaperSheet(
      radius: 34,
      clips: true,
      child: LighthouseScene(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(40, 38, 40, 40),
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: _textWidth,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    query.isEmpty ? 'Найди любое слово' : 'Ничего не нашлось',
                    style: AppText.display(
                      context,
                      size: 32,
                    ).copyWith(color: ink),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    query.isEmpty
                        ? 'В словаре почти сто тысяч слов, и интернет ему не '
                              'нужен. Пиши иероглифами, пиньинем или '
                              'по-русски. Попробуй, например:'
                        : 'По запросу «$query» слов нет. '
                              'Попробуй, например:',
                    style: AppText.body(context)
                        .copyWith(fontSize: 17, color: ink),
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final example in _examples)
                        ChoicePill(
                          label: example,
                          selected: false,
                          onPressed: () {
                            onExample(example);
                          },
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({
    required this.entry,
    required this.selected,
    required this.onPressed,
  });

  static const double _widestWord = 190;

  final DictionaryEntry entry;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final level = entry.level;
    return Pressable(
      onPressed: onPressed,
      color: selected ? palette.surface : palette.background,
      radius: 20,
      depth: selected ? PaperDepth.low : PaperDepth.flat,
      selected: selected,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _widestWord),
                child: Text(
                  entry.simplified,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.hanzi(context, size: 26),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  entry.pinyin,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body(context),
                ),
              ),
              if (level != null) LevelBadge(level: level),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            entry.summary,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.muted(context),
          ),
        ],
      ),
    );
  }
}

class _EntryPanel extends StatelessWidget {
  const _EntryPanel({super.key, required this.entry});

  final DictionaryEntry entry;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final words = StudyScope.of(context).studyWordsFor(entry.simplified);
    final hasTraditional = entry.traditional != entry.simplified;
    final senses = entry.distinctSenses;
    final word =
        words.firstOrNull ?? StudyScope.of(context).wordFromEntry(entry);
    return PaperSheet(
      radius: 32,
      clips: true,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            WordCover(
              word: word,
              cell: 96,
              actions: [
                CopyButton(
                  text: entry.simplified,
                  tooltip: 'Скопировать слово',
                  size: 44,
                  color: palette.surface,
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(30, 8, 30, 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (words.length != 1)
                    SelectableText(
                      entry.pinyin,
                      style: AppText.pinyin(context, size: 22),
                    )
                  else
                    WordSound(word: words.first, size: 22),
                  if (hasTraditional) ...[
                    const SizedBox(height: 4),
                    SelectableText(
                      'Традиционные: ${entry.traditional}',
                      style: AppText.muted(context),
                    ),
                  ],
                  const SizedBox(height: 20),
                  for (var index = 0; index < senses.length; index += 1)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 26,
                            child: Text(
                              '${index + 1}',
                              style: AppText.muted(context)
                                  .copyWith(height: 1.55),
                            ),
                          ),
                          Expanded(
                            child: SelectableText(
                              senses[index],
                              style: AppText.body(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (words.isEmpty) ...[
                    const SizedBox(height: 12),
                    WordButtons(word: word),
                  ],
                  for (final word in words) ...[
                    const SizedBox(height: 12),
                    Divider(color: palette.track),
                    const SizedBox(height: 16),
                    StudyWordPanel(word: word),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
