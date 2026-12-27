import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trafaret/core/color_utils.dart';
import 'package:trafaret/l10n/strings_ru.dart';
import 'package:trafaret/models/color_preset.dart';

void main() {
  test('contains the 12 required presets with exact colors', () {
    final expected = <String, (int, int)>{
      'classic_red': (0xFFFF0000, 0xFFFFFFFF),
      'neon_green': (0xFF39FF14, 0xFF000000),
      'electric_blue': (0xFF0066FF, 0xFFFFFFFF),
      'hot_pink': (0xFFFF1493, 0xFFFFFFFF),
      'orange_glow': (0xFFFF5A00, 0xFF000000),
      'yellow_power': (0xFFFFFF00, 0xFF000000),
      'purple_neon': (0xFFBF00FF, 0xFF000000),
      'cyan': (0xFF00FFFF, 0xFF071426),
      'white_classic': (0xFFFFFFFF, 0xFF000000),
      'red_black': (0xFFFF2020, 0xFF000000),
      'turquoise': (0xFF00E5C7, 0xFFFFFFFF),
      'gold': (0xFFFFD700, 0xFF000000),
    };
    expect(ColorPresets.all, hasLength(12));
    for (final e in expected.entries) {
      final p = ColorPresets.byId(e.key);
      expect(p, isNotNull, reason: e.key);
      expect(p!.digit.toARGB32(), e.value.$1, reason: '${e.key} digit');
      expect(p.background.toARGB32(), e.value.$2, reason: '${e.key} bg');
    }
  });

  test('ids are unique and localized', () {
    final ids = ColorPresets.all.map((p) => p.id).toSet();
    expect(ids, hasLength(ColorPresets.all.length));
    for (final id in ids) {
      expect(ruStrings.containsKey('preset_$id'), isTrue, reason: id);
    }
  });

  test('recommended + others partition all presets', () {
    final rec = ColorPresets.recommended.toSet();
    final others = ColorPresets.others.toSet();
    expect(rec.intersection(others), isEmpty);
    expect(rec.union(others), ColorPresets.all.toSet());
    expect(rec.every((p) => p.recommended), isTrue);
  });

  test('match finds a preset by exact colors only', () {
    expect(
      ColorPresets.match(const Color(0xFF39FF14), const Color(0xFF000000)),
      ColorPresets.neonGreen,
    );
    expect(
      ColorPresets.match(const Color(0xFF39FF15), const Color(0xFF000000)),
      isNull,
    );
  });

  group('hex utils', () {
    test('round trip', () {
      expect(ColorUtils.toHex(const Color(0xFF0066FF)), '#0066FF');
      expect(ColorUtils.parseHex('#0066ff'), const Color(0xFF0066FF));
      expect(ColorUtils.parseHex('fff'), const Color(0xFFFFFFFF));
      expect(ColorUtils.parseHex('80FF0000'), const Color(0x80FF0000));
    });

    test('invalid input', () {
      for (final s in ['', '#12', 'GGGGGG', '#12345', '1234567']) {
        expect(ColorUtils.parseHex(s), isNull, reason: s);
      }
    });
  });
}
