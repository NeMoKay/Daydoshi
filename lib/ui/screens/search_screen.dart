import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../domain/analysis/pasted_text.dart';
import '../../domain/dictionary_entry.dart';
import '../lesson/meaning_card.dart';
import '../study_scope.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../widgets/level_badge.dart';
import '../widgets/pressable.dart';
import '../widgets/rounded_field.dart';
import '../widgets/word_details.dart';
import 'analysis_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() {
    return _SearchScreenState();
  }
}

class _SearchScreenState extends State<SearchScreen> {
  static const Duration _delay = Duration(milliseconds: 180);
  static const int _sentenceLength = 4;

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
          RoundedField(
            controller: _text,
            hint: 'Иероглиф, пиньинь или перевод',
            autofocus: true,
            onChanged: _schedule,
          ),
          const SizedBox(height: 12),
          _AnalysisButton(
            text: PastedText.countChinese(_query) >= _sentenceLength
                ? _query
                : '',
          ),
          const SizedBox(height: 14),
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

class _AnalysisButton extends StatelessWidget {
  const _AnalysisButton({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final empty = text.isEmpty;
    final color = empty ? palette.surface : palette.highlight;
    final foreground = empty ? palette.text : palette.onHighlight;
    return Pressable(
      color: color,
      radius: 22,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
      onPressed: () {
        openAnalysis(context, text: text);
      },
      child: Row(
        children: [
          Icon(AppIcons.lightbulb, size: 22, color: foreground),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              empty
                  ? 'Разобрать предложение: значение и место каждого слова'
                  : 'Разобрать «$text»',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.body(context).copyWith(color: foreground),
            ),
          ),
          Icon(AppIcons.caretRight, size: 18, color: foreground),
        ],
      ),
    );
  }
}

class _SearchPlaceholder extends StatelessWidget {
  const _SearchPlaceholder({required this.query, required this.onExample});

  static const List<String> _examples = ['море', 'chuan', '朋友', 'nǐ hǎo'];

  final String query;
  final ValueChanged<String> onExample;

  @override
  Widget build(BuildContext context) {
    final message = query.isEmpty
        ? 'Попробуй, например:'
        : 'По запросу «$query» ничего не нашлось. Попробуй, например:';
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, style: AppText.body(context)),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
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
    );
  }
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({
    required this.entry,
    required this.selected,
    required this.onPressed,
  });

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
      selected: selected,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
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
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(32),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SelectableText(
              entry.simplified,
              style: AppText.hanzi(
                context,
                size: entry.simplified.length > 4 ? 40 : 68,
              ),
            ),
            const SizedBox(height: 6),
            if (words.length != 1)
              SelectableText(
                entry.pinyin,
                style: AppText.pinyin(context, size: 20),
              )
            else
              WordSound(word: words.first, size: 20),
            if (hasTraditional) ...[
              const SizedBox(height: 4),
              SelectableText(
                'Традиционные: ${entry.traditional}',
                style: AppText.muted(context),
              ),
            ],
            const SizedBox(height: 20),
            for (var index = 0; index < entry.senses.length; index += 1)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 26,
                      child: Text(
                        '${index + 1}',
                        style: AppText.muted(context).copyWith(height: 1.55),
                      ),
                    ),
                    Expanded(
                      child: SelectableText(
                        entry.senses[index],
                        style: AppText.body(context),
                      ),
                    ),
                  ],
                ),
              ),
            if (words.isEmpty) ...[
              const SizedBox(height: 12),
              WordButtons(word: StudyScope.of(context).wordFromEntry(entry)),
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
    );
  }
}
