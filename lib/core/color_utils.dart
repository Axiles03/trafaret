import 'package:flutter/painting.dart';

/// Color helpers shared by the picker and the UI.
class ColorUtils {
  ColorUtils._();

  /// `#RRGGBB` (alpha ignored).
  static String toHex(Color c) {
    final v = c.toARGB32() & 0xFFFFFF;
    return '#${v.toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  /// Parses `#RGB`, `RGB`, `#RRGGBB`, `RRGGBB` or `#AARRGGBB`.
  /// Returns `null` for invalid input.
  static Color? parseHex(String input) {
    var s = input.trim().replaceFirst('#', '');
    if (!RegExp(r'^[0-9a-fA-F]+$').hasMatch(s)) return null;
    if (s.length == 3) {
      s = s.split('').map((c) => '$c$c').join();
    }
    if (s.length == 6) s = 'FF$s';
    if (s.length != 8) return null;
    return Color(int.parse(s, radix: 16));
  }

  static int red8(Color c) => (c.toARGB32() >> 16) & 0xFF;
  static int green8(Color c) => (c.toARGB32() >> 8) & 0xFF;
  static int blue8(Color c) => c.toARGB32() & 0xFF;

  static Color fromRgb(int r, int g, int b) =>
      Color.fromARGB(255, r.clamp(0, 255), g.clamp(0, 255), b.clamp(0, 255));

  static bool isLight(Color c) => c.computeLuminance() > 0.6;

  /// A readable foreground for text placed on top of [c].
  static Color onColor(Color c) => c.computeLuminance() > 0.45
      ? const Color(0xFF0E0F12)
      : const Color(0xFFFFFFFF);
}
