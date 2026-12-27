import 'package:flutter/painting.dart';

/// A ready-made digit/background color combination.
class ColorPreset {
  const ColorPreset({
    required this.id,
    required this.digit,
    required this.background,
    this.recommended = false,
  });

  /// Stable identifier, also used as localization key (`preset_<id>`).
  final String id;
  final Color digit;
  final Color background;

  /// Shown in the "Recommended" row.
  final bool recommended;

  bool matches(Color d, Color b) =>
      d.toARGB32() == digit.toARGB32() && b.toARGB32() == background.toARGB32();
}

class ColorPresets {
  ColorPresets._();

  static const classicRed = ColorPreset(
    id: 'classic_red',
    digit: Color(0xFFFF0000),
    background: Color(0xFFFFFFFF),
    recommended: true,
  );
  static const neonGreen = ColorPreset(
    id: 'neon_green',
    digit: Color(0xFF39FF14),
    background: Color(0xFF000000),
    recommended: true,
  );
  static const electricBlue = ColorPreset(
    id: 'electric_blue',
    digit: Color(0xFF0066FF),
    background: Color(0xFFFFFFFF),
  );
  static const hotPink = ColorPreset(
    id: 'hot_pink',
    digit: Color(0xFFFF1493),
    background: Color(0xFFFFFFFF),
    recommended: true,
  );
  static const orangeGlow = ColorPreset(
    id: 'orange_glow',
    digit: Color(0xFFFF5A00),
    background: Color(0xFF000000),
    recommended: true,
  );
  static const yellowPower = ColorPreset(
    id: 'yellow_power',
    digit: Color(0xFFFFFF00),
    background: Color(0xFF000000),
  );
  static const purpleNeon = ColorPreset(
    id: 'purple_neon',
    digit: Color(0xFFBF00FF),
    background: Color(0xFF000000),
    recommended: true,
  );
  static const cyan = ColorPreset(
    id: 'cyan',
    digit: Color(0xFF00FFFF),
    background: Color(0xFF071426),
    recommended: true,
  );
  static const whiteClassic = ColorPreset(
    id: 'white_classic',
    digit: Color(0xFFFFFFFF),
    background: Color(0xFF000000),
  );
  static const redBlack = ColorPreset(
    id: 'red_black',
    digit: Color(0xFFFF2020),
    background: Color(0xFF000000),
    recommended: true,
  );
  static const turquoise = ColorPreset(
    id: 'turquoise',
    digit: Color(0xFF00E5C7),
    background: Color(0xFFFFFFFF),
  );
  static const gold = ColorPreset(
    id: 'gold',
    digit: Color(0xFFFFD700),
    background: Color(0xFF000000),
    recommended: true,
  );

  /// All presets in display order.
  static const List<ColorPreset> all = [
    classicRed,
    neonGreen,
    electricBlue,
    hotPink,
    orangeGlow,
    yellowPower,
    purpleNeon,
    cyan,
    whiteClassic,
    redBlack,
    turquoise,
    gold,
  ];

  /// The most visually striking combinations, in priority order.
  static const List<ColorPreset> recommended = [
    neonGreen,
    classicRed,
    redBlack,
    cyan,
    purpleNeon,
    gold,
    orangeGlow,
    hotPink,
  ];

  static List<ColorPreset> get others =>
      all.where((p) => !recommended.contains(p)).toList(growable: false);

  static const ColorPreset defaultPreset = neonGreen;

  static ColorPreset? byId(String? id) {
    if (id == null) return null;
    for (final p in all) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// Finds the preset that exactly matches the given colors, if any.
  static ColorPreset? match(Color digit, Color background) {
    for (final p in all) {
      if (p.matches(digit, background)) return p;
    }
    return null;
  }
}
