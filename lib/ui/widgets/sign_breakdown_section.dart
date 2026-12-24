import 'package:material_ui/material_ui.dart';

import '../../domain/sign_breakdown.dart';
import '../../domain/word.dart';
import '../study_scope.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import 'part_dialog.dart';
import 'pressable.dart';
import 'sign_portrait.dart';

class SignBreakdownSection extends StatelessWidget {
  const SignBreakdownSection({super.key, required this.word});

  final Word word;

  @override
  Widget build(BuildContext context) {
    final breakdowns = StudyScope.of(context).signs.breakdownsOf(word);
    if (breakdowns.isEmpty) {
      return const SizedBox.shrink();
    }
    final hasParts = breakdowns.any((breakdown) {
      return breakdown.hasParts;
    });
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
            child: Semantics(
              header: true,
              child: Text(
                hasParts ? 'Из чего состоит' : 'Как запомнить',
                style: AppText.heading(context, size: 18),
              ),
            ),
          ),
          _CardGrid(breakdowns: breakdowns),
        ],
      ),
    );
  }
}

class _CardGrid extends StatelessWidget {
  const _CardGrid({required this.breakdowns});

  static const double _twoColumns = 500;
  static const double _gap = 12;

  final List<SignBreakdown> breakdowns;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= _twoColumns ? 2 : 1;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var start = 0; start < breakdowns.length; start += columns)
              Padding(
                padding: EdgeInsets.only(top: start == 0 ? 0 : _gap),
                child: _row(breakdowns.skip(start).take(columns).toList()),
              ),
          ],
        );
      },
    );
  }

  Widget _row(List<SignBreakdown> shown) {
    if (shown.length == 1) {
      return SignBreakdownCard(breakdown: shown.single);
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: _gap,
        children: [
          for (final breakdown in shown)
            Expanded(child: SignBreakdownCard(breakdown: breakdown)),
        ],
      ),
    );
  }
}

class SignBreakdownCard extends StatefulWidget {
  const SignBreakdownCard({super.key, required this.breakdown});

  final SignBreakdown breakdown;

  @override
  State<SignBreakdownCard> createState() {
    return _SignBreakdownCardState();
  }
}

class _SignBreakdownCardState extends State<SignBreakdownCard> {
  static const double _portrait = 92;

  int? _focus;

  void _point(int part, bool hovered) {
    setState(() {
      if (hovered) {
        _focus = part;
      } else if (_focus == part) {
        _focus = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final breakdown = widget.breakdown;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.surfaceMuted,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _picture(context),
              const SizedBox(width: 6),
              Expanded(
                child: breakdown.hasParts
                    ? _PartList(breakdown: breakdown, onPoint: _point)
                    : const _WholeSign(),
              ),
            ],
          ),
          if (breakdown.soundHint.isNotEmpty)
            _Hint(icon: AppIcons.speakerHigh, text: breakdown.soundHint),
          if (breakdown.note.isNotEmpty)
            _Hint(icon: AppIcons.lightbulb, text: breakdown.note),
        ],
      ),
    );
  }

  Widget _picture(BuildContext context) {
    final sign = widget.breakdown.sign;
    final strokes = StudyScope.of(context).strokesFor(sign);
    if (strokes == null) {
      return SizedBox.square(
        dimension: _portrait,
        child: Center(
          child: Text(
            sign,
            style: AppText.hanzi(context, size: _portrait * 0.8),
          ),
        ),
      );
    }
    return SignPortrait(
      breakdown: widget.breakdown,
      strokes: strokes,
      size: _portrait,
      focus: _focus,
    );
  }
}

class _WholeSign extends StatelessWidget {
  const _WholeSign();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Text('Цельный знак, частей нет', style: AppText.muted(context)),
    );
  }
}

class _PartList extends StatelessWidget {
  const _PartList({required this.breakdown, required this.onPoint});

  final SignBreakdown breakdown;
  final void Function(int part, bool hovered) onPoint;

  String _roleOf(SignPart part) {
    switch (part.role) {
      case PartRole.none:
        return '';
      case PartRole.meaning:
        return 'смысл';
      case PartRole.sound:
        return 'звук ${breakdown.soundReading}';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, part) in breakdown.parts.indexed)
          _PartRow(
            part: part,
            index: index,
            role: _roleOf(part),
            onHover: (hovered) {
              onPoint(index, hovered);
            },
          ),
      ],
    );
  }
}

class _PartRow extends StatelessWidget {
  const _PartRow({
    required this.part,
    required this.index,
    required this.role,
    required this.onHover,
  });

  static const double _glyph = 34;

  final SignPart part;
  final int index;
  final String role;
  final ValueChanged<bool> onHover;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Tooltip(
      message: 'Где ещё есть ${part.sign}',
      child: Pressable(
        semanticLabel: [
          part.sign,
          if (part.name.isNotEmpty) part.name,
          if (role.isNotEmpty) role,
        ].join(', '),
        color: palette.surfaceMuted,
        radius: 16,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
        onHover: onHover,
        onPressed: () {
          showPartDialog(context, part);
        },
        child: ExcludeSemantics(
          child: Row(
            children: [
              SizedBox(
                width: _glyph,
                child: Text(
                  part.sign,
                  textAlign: TextAlign.center,
                  style: AppText.hanzi(
                    context,
                    size: 27,
                  ).copyWith(color: palette.partInk(index), height: 1.1),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(child: _texts(context)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _texts(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (part.name.isNotEmpty)
          Text(
            part.name,
            style: AppText.body(context).copyWith(fontSize: 15, height: 1.2),
          ),
        if (role.isNotEmpty)
          Text(
            role,
            style: AppText.muted(context).copyWith(fontSize: 13, height: 1.25),
          ),
      ],
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 10, 6, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 18, color: palette.textMuted),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: SelectableText(
              text,
              style: AppText.body(context)
                  .copyWith(fontSize: 14.5, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}
