import 'package:material_ui/material_ui.dart';

class DuoIconData {
  const DuoIconData({required this.fill, required this.line});

  final IconData fill;
  final IconData line;
}

class DuoIcons {
  const DuoIcons._();

  static const String _family = 'PhosphorDuotone';

  static const DuoIconData lightning = DuoIconData(
    fill: IconData(0xe2de, fontFamily: _family),
    line: IconData(0xe2df, fontFamily: _family),
  );
  static const DuoIconData search = DuoIconData(
    fill: IconData(0xe30c, fontFamily: _family),
    line: IconData(0xe30d, fontFamily: _family),
  );
  static const DuoIconData puzzle = DuoIconData(
    fill: IconData(0xe596, fontFamily: _family),
    line: IconData(0xe597, fontFamily: _family),
  );
  static const DuoIconData star = DuoIconData(
    fill: IconData(0xe6a4, fontFamily: _family),
    line: IconData(0xe6a5, fontFamily: _family),
  );
  static const DuoIconData cards = DuoIconData(
    fill: IconData(0xee50, fontFamily: _family),
    line: IconData(0xee51, fontFamily: _family),
  );
  static const DuoIconData gear = DuoIconData(
    fill: IconData(0xe272, fontFamily: _family),
    line: IconData(0xe273, fontFamily: _family),
  );
  static const DuoIconData flame = DuoIconData(
    fill: IconData(0xe624, fontFamily: _family),
    line: IconData(0xe625, fontFamily: _family),
  );
  static const DuoIconData target = DuoIconData(
    fill: IconData(0xe47c, fontFamily: _family),
    line: IconData(0xe47d, fontFamily: _family),
  );
}

class DuoIcon extends StatelessWidget {
  const DuoIcon(
    this.data, {
    super.key,
    required this.size,
    required this.color,
    required this.fill,
  });

  final DuoIconData data;
  final double size;
  final Color color;
  final Color fill;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Icon(data.fill, size: size, color: fill),
        Icon(data.line, size: size, color: color),
      ],
    );
  }
}
