import 'package:material_ui/material_ui.dart';

import '../../domain/analysis/grammar_point.dart';
import '../../domain/analysis/grammar_points.dart';
import '../study_scope.dart';
import '../theme/app_theme_data.dart';
import '../widgets/example_row.dart';
import '../widgets/folding_card.dart';
import '../widgets/formula_plate.dart';
import '../widgets/rounded_field.dart';
import '../widgets/setting_rows.dart';
import '../widgets/sub_page.dart';

class GrammarScreen extends StatefulWidget {
  const GrammarScreen({super.key});

  @override
  State<GrammarScreen> createState() {
    return _GrammarScreenState();
  }
}

class _GrammarScreenState extends State<GrammarScreen> {
  static final List<GrammarPoint> _points = grammarPoints.reversed.toList();

  final TextEditingController _text = TextEditingController();
  GrammarPoint? _opened;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  List<GrammarPoint> get _found {
    final query = _text.text.trim().toLowerCase();
    return _points.where((point) {
      return '${point.title} ${point.formula}'.toLowerCase().contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final points = _found;
    return SubPage(
      title: 'Грамматика',
      note: '${_points.length} правил',
      children: [
        RoundedField(
          controller: _text,
          hint: 'Иероглиф или слово: 把, сравнение, время',
          onChanged: (value) {
            setState(() {
              _opened = null;
            });
          },
        ),
        const SizedBox(height: 18),
        if (points.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: Text(
              'Такого правила здесь нет. Попробуй другое слово.',
              textAlign: TextAlign.center,
              style: AppText.muted(context),
            ),
          )
        else
          SettingBlock(
            children: [
              const SizedBox(height: 12),
              for (final point in points)
                FoldingCard(
                  title: point.title,
                  subtitle: point.formula,
                  open: _opened == point,
                  onPressed: () {
                    setState(() {
                      _opened = _opened == point ? null : point;
                    });
                  },
                  child: _PointBody(point: point),
                ),
            ],
          ),
      ],
    );
  }
}

class _PointBody extends StatelessWidget {
  const _PointBody({required this.point});

  final GrammarPoint point;

  @override
  Widget build(BuildContext context) {
    final guide = StudyScope.of(context).texts.guide;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FormulaPlate(formula: point.formula),
        const SizedBox(height: 12),
        Text(point.explanation, style: AppText.body(context)),
        for (final example in guide.examplesOf(point))
          ExampleRow(example: example),
      ],
    );
  }
}
