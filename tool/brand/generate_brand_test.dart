// Renders the brand assets from LogoPainter into assets/branding/.
// Run:  flutter test tool/brand/generate_brand_test.dart
// Then: dart run flutter_launcher_icons
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trafaret/ui/common/app_logo.dart';

import '../../test/test_fonts.dart';

const _out = 'assets/branding';

Future<void> _save(String name, Size size, void Function(Canvas) draw) async {
  final rec = ui.PictureRecorder();
  draw(Canvas(rec));
  final img = await rec.endRecording().toImage(
    size.width.toInt(),
    size.height.toInt(),
  );
  final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
  File('$_out/$name').writeAsBytesSync(bytes!.buffer.asUint8List());
  img.dispose();
}

void _logo(Canvas c, double size, LogoPainter p, {Offset at = Offset.zero}) {
  c.save();
  c.translate(at.dx, at.dy);
  p.paint(c, Size.square(size));
  c.restore();
}

void _text(
  Canvas c,
  String text,
  Offset at,
  TextStyle style, {
  double maxWidth = 2000,
}) {
  final tp = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout(maxWidth: maxWidth);
  tp.paint(c, at);
  tp.dispose();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('generate brand assets', () async {
    await loadStencilFonts();
    Directory(_out).createSync(recursive: true);

    // App icon, full-bleed square (iOS + Android legacy; OS applies the mask).
    await _save('icon_1024.png', const Size(1024, 1024), (c) {
      _logo(c, 1024, const LogoPainter(rounded: false));
    });

    // Android adaptive icon foreground: content inside the 66/108 safe zone.
    await _save('icon_foreground_1024.png', const Size(1024, 1024), (c) {
      _logo(
        c,
        1024,
        const LogoPainter(drawBackground: false, contentScale: 0.66),
      );
    });

    // Rounded logo (docs / website).
    await _save('logo_512.png', const Size(512, 512), (c) {
      _logo(c, 512, const LogoPainter());
    });

    // Google Play store icon: 512x512, full square (Play applies the mask).
    await _save('play_icon_512.png', const Size(512, 512), (c) {
      _logo(c, 512, const LogoPainter(rounded: false));
    });

    // Google Play feature graphic: 1024x500.
    await _save('play_feature_graphic_1024x500.png', const Size(1024, 500), (
      c,
    ) {
      const rect = Rect.fromLTWH(0, 0, 1024, 500);
      c.drawRect(
        rect,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF15181F), Color(0xFF050608)],
          ).createShader(rect),
      );
      // Taxi checker strip along the bottom edge.
      const cell = 22.0;
      final yellow = Paint()..color = LogoColors.taxi;
      for (var x = 0; x * cell < 1024; x++) {
        for (var y = 0; y < 2; y++) {
          if ((x + y).isEven) {
            c.drawRect(
              Rect.fromLTWH(x * cell, 500 - (2 - y) * cell, cell, cell),
              yellow,
            );
          }
        }
      }
      _logo(c, 300, const LogoPainter(), at: const Offset(70, 78));
      _text(
        c,
        'Трафарет',
        const Offset(420, 120),
        const TextStyle(
          fontFamily: 'RussoOne',
          fontSize: 104,
          color: Colors.white,
          height: 1,
        ),
      );
      _text(
        c,
        'Номер для такси — крупно и ярко',
        const Offset(424, 250),
        const TextStyle(
          fontFamily: 'Oswald',
          fontVariations: [FontVariation('wght', 500)],
          fontSize: 38,
          color: Color(0xCCFFFFFF),
          height: 1,
        ),
        maxWidth: 580,
      );
      _text(
        c,
        'TojikSoft',
        const Offset(424, 330),
        const TextStyle(
          fontFamily: 'Oswald',
          fontVariations: [FontVariation('wght', 700)],
          fontSize: 28,
          letterSpacing: 1,
          color: LogoColors.neon,
          height: 1,
        ),
      );
    });
  });
}
