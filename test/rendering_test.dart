import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trafaret/models/stencil_design.dart';
import 'package:trafaret/models/stencil_font.dart';
import 'package:trafaret/rendering/stencil_renderer.dart';
import 'package:trafaret/services/export_service.dart';

import 'test_fonts.dart';

/// Reads RGBA pixels of an image.
Future<(ByteData, int, int)> _pixels(ui.Image img) async {
  final data = await img.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
  return (data!, img.width, img.height);
}

int _alphaAt(ByteData d, int w, int x, int y) =>
    d.getUint8((y * w + x) * 4 + 3);
Color _colorAt(ByteData d, int w, int x, int y) {
  final i = (y * w + x) * 4;
  return Color.fromARGB(
    d.getUint8(i + 3),
    d.getUint8(i),
    d.getUint8(i + 1),
    d.getUint8(i + 2),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadStencilFonts);

  const base = StencilDesign(
    digitColor: Color(0xFFFF0000),
    backgroundColor: Color(0xFFFFFFFF),
    aspect: StencilAspect.r2x1,
  );

  group('layout', () {
    test('digits are centered horizontally and vertically', () {
      const size = Size(1000, 400);
      for (final f in StencilFont.values) {
        final l = StencilRenderer.layout(base.copyWith(font: f), size);
        expect(l.digitRect.center.dx, closeTo(500, 0.5), reason: f.name);
        expect(l.digitRect.center.dy, closeTo(200, 0.5), reason: f.name);
      }
    });

    test('digit height follows the size setting', () {
      const size = Size(1000, 400);
      final l = StencilRenderer.layout(base.copyWith(size: 0.5), size);
      expect(l.wasFitted, isFalse);
      expect(l.digitRect.height, closeTo(200, 0.5));
    });

    test('never exceeds the safe width (no clipping)', () {
      for (final f in StencilFont.values) {
        for (final a in StencilAspect.values) {
          final d = base.copyWith(
            font: f,
            aspect: a,
            size: StencilDesign.maxSize,
            letterSpacing: StencilDesign.maxLetterSpacing,
            thickness: StencilDesign.maxThickness,
          );
          final size = Size(1000, 1000 / a.ratio);
          final l = StencilRenderer.layout(d, size);
          final inkWidth = l.digitRect.width + l.strokeWidth;
          // Ink must also stay inside the canvas.
          expect(l.digitRect.left - l.strokeWidth / 2, greaterThanOrEqualTo(0));
          expect(
            l.digitRect.right + l.strokeWidth / 2,
            lessThanOrEqualTo(size.width),
          );
          expect(
            inkWidth,
            lessThanOrEqualTo(
              size.width * StencilRenderer.maxWidthFraction + 1,
            ),
            reason: '${f.name} ${a.label}',
          );
        }
      }
    });

    test('layout is resolution independent (preview == export)', () {
      final d = base.copyWith(number: '1050', offsetX: 0.1, offsetY: -0.05);
      final small = StencilRenderer.layout(d, const Size(300, 120));
      final big = StencilRenderer.layout(d, const Size(3000, 1200));
      const k = 10.0;
      expect(
        big.fontSize,
        closeTo(small.fontSize * k, small.fontSize * k * 0.02),
      );
      expect(
        big.digitRect.center.dx,
        closeTo(small.digitRect.center.dx * k, 3),
      );
      expect(
        big.digitRect.center.dy,
        closeTo(small.digitRect.center.dy * k, 3),
      );
    });

    test('offsets move the digits', () {
      const size = Size(1000, 400);
      final l = StencilRenderer.layout(
        base.copyWith(offsetX: 0.1, offsetY: 0.1),
        size,
      );
      expect(l.digitRect.center.dx, closeTo(600, 0.5));
      expect(l.digitRect.center.dy, closeTo(240, 0.5));
    });
  });

  group('export', () {
    test('size follows aspect ratio exactly', () {
      for (final a in StencilAspect.values) {
        final s = StencilRenderer.exportSize(base.copyWith(aspect: a), 2400);
        expect(s.width, 2400);
        expect(s.height, (2400 / a.ratio).roundToDouble());
      }
    });

    test('solid background fills edge to edge with correct color', () async {
      final img = await StencilRenderer.renderImage(base, 500);
      final (d, w, h) = await _pixels(img);
      expect(w, 500);
      expect(h, 250);
      for (final p in [(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)]) {
        expect(_colorAt(d, w, p.$1, p.$2), const Color(0xFFFFFFFF));
      }
      // Digits are present in the digit color.
      var red = 0;
      for (var y = 0; y < h; y += 2) {
        for (var x = 0; x < w; x += 2) {
          if (_colorAt(d, w, x, y) == const Color(0xFFFF0000)) red++;
        }
      }
      expect(red, greaterThan(500));
      img.dispose();
    });

    test('transparent background has real alpha = 0', () async {
      final design = base.copyWith(backgroundMode: BackgroundMode.transparent);
      final img = await StencilRenderer.renderImage(design, 500);
      final (d, w, h) = await _pixels(img);
      for (final p in [
        (0, 0),
        (w - 1, 0),
        (0, h - 1),
        (w - 1, h - 1),
        (2, h ~/ 2),
      ]) {
        expect(_alphaAt(d, w, p.$1, p.$2), 0);
      }
      var opaque = 0;
      for (var y = 0; y < h; y += 2) {
        for (var x = 0; x < w; x += 2) {
          if (_alphaAt(d, w, x, y) == 255) opaque++;
        }
      }
      expect(opaque, greaterThan(500), reason: 'digits must stay opaque');
      img.dispose();
    });

    test('glow adds colored pixels around the digits', () async {
      final plain = base.copyWith(backgroundMode: BackgroundMode.transparent);
      final glow = plain.copyWith(
        glowEnabled: true,
        glowIntensity: 1,
        glowRadius: 0.6,
      );
      Future<int> count(StencilDesign d) async {
        final img = await StencilRenderer.renderImage(d, 400);
        final (data, w, h) = await _pixels(img);
        var n = 0;
        for (var y = 0; y < h; y++) {
          for (var x = 0; x < w; x++) {
            if (_alphaAt(data, w, x, y) > 0) n++;
          }
        }
        img.dispose();
        return n;
      }

      expect(await count(glow), greaterThan(await count(plain)));
    });

    test('PNG encoding produces a valid PNG', () async {
      final bytes = await ExportService().renderPng(
        base,
        quality: ExportQuality.standard,
        transparent: true,
      );
      expect(bytes.sublist(0, 8), [
        0x89,
        0x50,
        0x4E,
        0x47,
        0x0D,
        0x0A,
        0x1A,
        0x0A,
      ]);
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      expect(frame.image.width, ExportQuality.standard.width);
      expect(
        frame.image.height,
        (ExportQuality.standard.width / base.aspect.ratio).round(),
      );
    });
  });

  group('full-screen fill mode', () {
    const portrait = Size(390, 780);
    const landscape = Size(780, 390);

    test('stretched digits fill the screen in portrait and landscape', () {
      for (final n in ['8', '15', '105']) {
        for (final s in [portrait, landscape]) {
          final l = StencilRenderer.layout(
            base.copyWith(number: n),
            s,
            fill: true,
          );
          final r = l.digitRect;
          // Centered.
          expect(r.center.dx, closeTo(s.width / 2, 1), reason: '$n $s');
          expect(r.center.dy, closeTo(s.height / 2, 1), reason: '$n $s');
          // Inside the screen.
          expect(r.left, greaterThanOrEqualTo(0));
          expect(r.right, lessThanOrEqualTo(s.width));
          // Uses almost all of the height (unless the stretch limit hit).
          expect(r.height, greaterThan(s.height * 0.5), reason: '$n $s');
          // Width is filled when the stretch factor is within its limits.
          if (l.scaleX > StencilRenderer.minStretch &&
              l.scaleX < StencilRenderer.maxStretch) {
            expect(
              r.width,
              closeTo(s.width * StencilRenderer.fillWidthFraction, 2),
            );
            expect(
              r.height,
              closeTo(s.height * StencilRenderer.fillHeightFraction, 2),
            );
          }
        }
      }
    });

    test(
      'a single "8" in portrait becomes tall: much bigger than proportional',
      () {
        final d = base.copyWith(number: '8');
        final stretched = StencilRenderer.layout(d, portrait, fill: true);
        final proportional = StencilRenderer.layout(
          d,
          portrait,
          fill: true,
          stretch: false,
        );
        expect(stretched.scaleX, lessThan(1));
        expect(proportional.scaleX, 1);
        expect(
          stretched.digitRect.height,
          greaterThan(proportional.digitRect.height),
        );
        expect(stretched.digitRect.height, closeTo(portrait.height * 0.9, 2));
      },
    );

    test('fill ignores the editor size and offset settings', () {
      final a = StencilRenderer.layout(base, portrait, fill: true);
      final b = StencilRenderer.layout(
        base.copyWith(size: 0.3, offsetX: 0.3, offsetY: 0.3),
        portrait,
        fill: true,
      );
      expect(b.digitRect, a.digitRect);
    });

    test(
      'stretched render puts digit pixels near the top and bottom',
      () async {
        final d = base.copyWith(number: '8');
        final rec = ui.PictureRecorder();
        final c = Canvas(rec);
        StencilRenderer.paint(c, portrait, d, fill: true);
        final img = await rec.endRecording().toImage(390, 780);
        final (data, w, h) = await _pixels(img);
        bool rowHasRed(int y) {
          for (var x = 0; x < w; x++) {
            if (_colorAt(data, w, x, y) == const Color(0xFFFF0000)) return true;
          }
          return false;
        }

        expect(rowHasRed((h * 0.08).round()), isTrue);
        expect(rowHasRed((h * 0.92).round()), isTrue);
        img.dispose();
      },
    );
  });

  test('painter repaints only when the look changes', () {
    const a = StencilPainter(base);
    final same = StencilPainter(base.copyWith(name: 'x'));
    final diff = StencilPainter(base.copyWith(size: 0.4));
    expect(same.shouldRepaint(a), isFalse);
    expect(diff.shouldRepaint(a), isTrue);
  });
}
