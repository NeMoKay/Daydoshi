import 'package:material_ui/material_ui.dart';

import '../theme/palette.dart';

enum DayPart {
  morning,
  day,
  evening,
  night;

  static DayPart at(DateTime moment) {
    final hour = moment.hour;
    if (hour >= 5 && hour < 11) {
      return DayPart.morning;
    }
    if (hour >= 11 && hour < 17) {
      return DayPart.day;
    }
    if (hour >= 17 && hour < 22) {
      return DayPart.evening;
    }
    return DayPart.night;
  }
}

class BoatColors {
  const BoatColors({
    required this.hull,
    required this.hullShade,
    required this.inside,
    required this.sail,
    required this.sailShade,
    required this.fold,
    required this.flag,
  });

  static const BoatColors coral = BoatColors(
    hull: Color(0xFFFF8468),
    hullShade: Color(0xFFE85A40),
    inside: Color(0xFFB93D28),
    sail: Color(0xFFFFFFFF),
    sailShade: Color(0xFFD5EDE8),
    fold: Color(0xFFFFC2B1),
    flag: Color(0xFFFFC938),
  );

  static const BoatColors scarlet = BoatColors(
    hull: Color(0xFFFFF3E0),
    hullShade: Color(0xFFDDC4A3),
    inside: Color(0xFF8A6A50),
    sail: Color(0xFFEF3B3F),
    sailShade: Color(0xFFB0141F),
    fold: Color(0xFFFFFFFF),
    flag: Color(0xFFF6BD45),
  );

  static BoatColors of(Palette palette) {
    return palette.isDaydoshi ? scarlet : coral;
  }

  final Color hull;
  final Color hullShade;
  final Color inside;
  final Color sail;
  final Color sailShade;
  final Color fold;
  final Color flag;
}

class SeaLook {
  const SeaLook({
    required this.sky,
    required this.onSky,
    required this.light,
    required this.lightPlace,
    required this.mountains,
    required this.cloud,
    required this.waves,
    required this.crest,
    required this.shade,
    required this.boat,
    this.isNight = false,
  });

  static const SeaLook _morning = SeaLook(
    sky: [Color(0xFF8ADFD6), Color(0xFFD9F3DD), Color(0xFFFFE0B0)],
    onSky: Color(0xFF07332F),
    light: Color(0xFFFFB347),
    lightPlace: Offset(0.45, 0.52),
    mountains: [Color(0xFFB4E3D3), Color(0xFF86CFBC)],
    cloud: Color(0xFFFFFBF2),
    waves: [Color(0xFF63CDB5), Color(0xFF35B497), Color(0xFF129078)],
    crest: Color(0xFFE4FFF5),
    shade: Color(0xFF063A33),
    boat: BoatColors.coral,
  );

  static const SeaLook _day = SeaLook(
    sky: [Color(0xFF6FDACB), Color(0xFFADEFDD), Color(0xFFF1FBDD)],
    onSky: Color(0xFF07332F),
    light: Color(0xFFFFD34F),
    lightPlace: Offset(0.47, 0.24),
    mountains: [Color(0xFF9FE5D5), Color(0xFF6FD0BC)],
    cloud: Color(0xFFFFFFFF),
    waves: [Color(0xFF4FCBB0), Color(0xFF25B092), Color(0xFF0E8D73)],
    crest: Color(0xFFE4FFF5),
    shade: Color(0xFF063A33),
    boat: BoatColors.coral,
  );

  static const SeaLook _evening = SeaLook(
    sky: [Color(0xFF1C6B7A), Color(0xFFE9967A), Color(0xFFFFD79B)],
    onSky: Color(0xFFFFFAF0),
    light: Color(0xFFFFE08A),
    lightPlace: Offset(0.47, 0.54),
    mountains: [Color(0xFF9A7F8E), Color(0xFF5B6E82)],
    cloud: Color(0xFFFFE3CC),
    waves: [Color(0xFF3E9F9B), Color(0xFF1F817F), Color(0xFF0C6362)],
    crest: Color(0xFFFFE9CF),
    shade: Color(0xFF052E33),
    boat: BoatColors.coral,
  );

  static const SeaLook _night = SeaLook(
    sky: [Color(0xFF052733), Color(0xFF0C4754), Color(0xFF2B8A82)],
    onSky: Color(0xFFF3FFFA),
    light: Color(0xFFFFF1C4),
    lightPlace: Offset(0.47, 0.26),
    mountains: [Color(0xFF1A6E70), Color(0xFF0F5258)],
    cloud: Color(0xFF3F9C96),
    waves: [Color(0xFF12726D), Color(0xFF0B5A59), Color(0xFF074447)],
    crest: Color(0xFFA9F2DD),
    shade: Color(0xFF021A20),
    boat: BoatColors.coral,
    isNight: true,
  );

  static const SeaLook _crimsonDusk = SeaLook(
    sky: [Color(0xFF2B0913), Color(0xFF8C1421), Color(0xFFF0643A)],
    onSky: Color(0xFFFFF3E2),
    light: Color(0xFFFFDF9E),
    lightPlace: Offset(0.47, 0.42),
    mountains: [Color(0xFF7D1622), Color(0xFF450C18)],
    cloud: Color(0xFFC2333A),
    waves: [Color(0xFFA01A27), Color(0xFF6B101D), Color(0xFF3A0A14)],
    crest: Color(0xFFF6BD45),
    shade: Color(0xFF12040A),
    boat: BoatColors.scarlet,
    isNight: true,
  );

  static const SeaLook _crimsonNight = SeaLook(
    sky: [Color(0xFF12060B), Color(0xFF4D0B17), Color(0xFFB4202A)],
    onSky: Color(0xFFFFF3E2),
    light: Color(0xFFFFEBC2),
    lightPlace: Offset(0.47, 0.26),
    mountains: [Color(0xFF6A121E), Color(0xFF390A15)],
    cloud: Color(0xFF8F1C27),
    waves: [Color(0xFF8C1723), Color(0xFF5C0E1A), Color(0xFF320911)],
    crest: Color(0xFFF6BD45),
    shade: Color(0xFF0C0306),
    boat: BoatColors.scarlet,
    isNight: true,
  );

  static SeaLook nightOf(Palette palette) {
    return palette.isDaydoshi ? _crimsonNight : _night;
  }

  static SeaLook of(Palette palette, DateTime moment) {
    final part = DayPart.at(moment);
    if (palette.isDaydoshi) {
      return part == DayPart.night || part == DayPart.day
          ? _crimsonNight
          : _crimsonDusk;
    }
    switch (part) {
      case DayPart.morning:
        return _morning;
      case DayPart.day:
        return _day;
      case DayPart.evening:
        return _evening;
      case DayPart.night:
        return _night;
    }
  }

  final List<Color> sky;
  final Color onSky;
  final Color light;
  final Offset lightPlace;
  final List<Color> mountains;
  final Color cloud;
  final List<Color> waves;
  final Color crest;
  final Color shade;
  final BoatColors boat;
  final bool isNight;
}
