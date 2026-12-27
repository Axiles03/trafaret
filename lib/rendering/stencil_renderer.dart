import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import '../models/stencil_design.dart';

/// Computed geometry for drawing a design at a specific canvas size.
class StencilLayout {
  const StencilLayout({
    required this.canvasSize,
    required this.fontSize,
    required this.letterSpacing,
    required this.strokeWidth,
    required this.origin,
    required this.textWidth,
    required this.digitRect,
    required this.wasFitted,
    this.scaleX = 1,
  });

  final Size canvasSize;
  final double fontSize;

  /// Letter spacing in pixels.
  final double letterSpacing;

  /// Outline stroke width (0 when thickness is 0).
  final double strokeWidth;

  /// Horizontal scale applied to the canvas before painting (1 = natural
  /// proportions; < 1 makes digits taller and narrower).
  final double scaleX;

  /// Top-left offset where the text paragraph is painted (in the unscaled
  /// paint space, i.e. before [scaleX] is applied).
  final Offset origin;

  /// Text advance width (without trailing letter spacing).
  final double textWidth;

  /// Ink box of the digits in canvas coordinates (after [scaleX]).
  final Rect digitRect;

  /// True when the requested size was reduced to avoid horizontal clipping.
  final bool wasFitted;
}

/// The single rendering engine used by the editor preview, the gallery
/// thumbnails and the PNG exporter. Every dimension is derived from the
/// canvas size, so output is resolution independent and identical across
/// preview and export.
class StencilRenderer {
  StencilRenderer._();

  /// Maximum fraction of the canvas width the digits may occupy.
  static const double maxWidthFraction = 0.92;

  static TextStyle _style(
    StencilDesign d,
    double fontSize,
    double letterSpacing, {
    Paint? foreground,
    Color? color,
    List<Shadow>? shadows,
  }) {
    return TextStyle(
      fontFamily: d.font.family,
      fontSize: fontSize,
      letterSpacing: letterSpacing,
      fontVariations: d.font.variations,
      height: 1.0,
      color: foreground == null ? (color ?? d.digitColor) : null,
      foreground: foreground,
      shadows: shadows,
    );
  }

  static TextPainter _painter(String text, TextStyle style) {
    return TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
  }

  /// Fraction of the screen the digits fill in full-screen ("fill") mode.
  static const double fillWidthFraction = 0.94;
  static const double fillHeightFraction = 0.90;

  /// Limits for the horizontal stretch factor in fill mode, so digits stay
  /// legible: at most 3.3x taller-than-wide distortion, at most 1.6x wider.
  static const double minStretch = 0.30;
  static const double maxStretch = 1.60;

  /// Computes where and how big the digits are drawn on a canvas of [size].
  ///
  /// * Default ("design") mode uses the design's size and position settings
  ///   and keeps glyph proportions. Used by the editor, gallery and export.
  /// * [fill] mode ignores size/position and makes the digits as large as
  ///   the canvas allows — the full-screen display for showing the number to
  ///   passengers. With [stretch] the glyphs are also scaled horizontally
  ///   (within [minStretch]..[maxStretch]) so they fill the screen in both
  ///   directions, e.g. a tall "8" on a portrait phone.
  static StencilLayout layout(
    StencilDesign d,
    Size size, {
    bool fill = false,
    bool stretch = true,
  }) {
    if (!fill) {
      return _layout(
        d,
        size,
        heightFraction: d.size,
        offsetX: d.offsetX,
        offsetY: d.offsetY,
        widthFraction: maxWidthFraction,
        scaleX: 1,
      );
    }
    double sx = 1;
    if (stretch) {
      final fs = size.height * fillHeightFraction / d.font.digitHeight;
      final ink = _inkWidth(d, fs);
      if (ink > 0) {
        sx = (size.width * fillWidthFraction / ink)
            .clamp(minStretch, maxStretch)
            .toDouble();
      }
    }
    // Lay out on a virtual canvas that is later scaled by [sx] horizontally.
    return _layout(
      d,
      Size(size.width / sx, size.height),
      heightFraction: fillHeightFraction,
      offsetX: 0,
      offsetY: 0,
      widthFraction: fillWidthFraction,
      scaleX: sx,
    );
  }

  static (double, double) _sideBearings(StencilDesign d) {
    final text = d.text;
    return (
      d.font.bearings(text[0]).$1,
      d.font.bearings(text[text.length - 1]).$2,
    );
  }

  /// Visible ink width: advance width minus trailing spacing and the empty
  /// side bearings of the first/last glyph, plus the outline.
  static double _inkWidth(StencilDesign d, double fs) {
    final (lsb, rsb) = _sideBearings(d);
    final ls = d.letterSpacing * fs;
    final tp = _painter(d.text, _style(d, fs, ls));
    final width = tp.width - ls - (lsb + rsb) * fs + 2 * d.thickness * fs;
    tp.dispose();
    return width;
  }

  static StencilLayout _layout(
    StencilDesign d,
    Size size, {
    required double heightFraction,
    required double offsetX,
    required double offsetY,
    required double widthFraction,
    required double scaleX,
  }) {
    final w = size.width;
    final h = size.height;
    final font = d.font;
    final text = d.text;
    final (lsb, rsb) = _sideBearings(d);

    double fontSize = h * heightFraction / font.digitHeight;
    bool fitted = false;

    final maxW = w * widthFraction;
    final measured = _inkWidth(d, fontSize);
    if (measured > maxW && measured > 0) {
      fontSize = fontSize * maxW / measured;
      fitted = true;
    }

    final ls = d.letterSpacing * fontSize;
    final tp = _painter(text, _style(d, fontSize, ls));
    final textWidth = tp.width - ls;
    final inkWidth = textWidth - (lsb + rsb) * fontSize;
    final baselineInBox = tp.computeDistanceToActualBaseline(
      TextBaseline.alphabetic,
    );
    tp.dispose();

    final cx = w / 2 + offsetX * w;
    final cy = h / 2 + offsetY * h;
    final baselineY = cy + (font.digitTop + font.digitBottom) / 2 * fontSize;
    final inkLeft = cx - inkWidth / 2;
    final origin = Offset(inkLeft - lsb * fontSize, baselineY - baselineInBox);

    final digitRect = Rect.fromLTRB(
      inkLeft * scaleX,
      baselineY - font.digitTop * fontSize,
      (inkLeft + inkWidth) * scaleX,
      baselineY - font.digitBottom * fontSize,
    );

    return StencilLayout(
      canvasSize: size,
      fontSize: fontSize,
      letterSpacing: ls,
      strokeWidth: 2 * d.thickness * fontSize,
      origin: origin,
      textWidth: textWidth,
      digitRect: digitRect,
      wasFitted: fitted,
      scaleX: scaleX,
    );
  }

  /// Glow blur radius in pixels for a canvas of [height].
  static double glowBlur(StencilDesign d, double height) =>
      height * (0.015 + d.glowRadius * 0.11);

  /// Paints [d] into [canvas] filling [size].
  ///
  /// When the design is transparent nothing is drawn behind the digits, so a
  /// PNG export keeps a real alpha channel.
  static void paint(
    Canvas canvas,
    Size size,
    StencilDesign d, {
    bool fill = false,
    bool stretch = true,
  }) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;

    canvas.save();
    canvas.clipRect(rect);

    if (!d.isTransparent) {
      canvas.drawRect(rect, Paint()..color = d.backgroundColor);
    }

    final l = layout(d, size, fill: fill, stretch: stretch);
    final text = d.text;
    if (l.scaleX != 1) canvas.scale(l.scaleX, 1);

    // 1. Glow (drawn underneath the digits as layered shadows).
    if (d.glowEnabled && d.glowIntensity > 0) {
      final blur = glowBlur(d, size.height);
      final a = d.glowIntensity;
      final c = d.digitColor;
      final shadows = <Shadow>[
        Shadow(
          color: c.withValues(alpha: math.min(1, a * 1.0)),
          blurRadius: blur * 0.35,
        ),
        Shadow(
          color: c.withValues(alpha: math.min(1, a * 0.85)),
          blurRadius: blur,
        ),
        if (a > 0.5)
          Shadow(
            color: c.withValues(alpha: (a - 0.5) * 1.4),
            blurRadius: blur * 2,
          ),
      ];
      final glowPaint = Paint()
        ..color = c
        ..style = l.strokeWidth > 0 ? PaintingStyle.stroke : PaintingStyle.fill
        ..strokeWidth = l.strokeWidth
        ..strokeJoin = StrokeJoin.round;
      final tp = _painter(
        text,
        _style(
          d,
          l.fontSize,
          l.letterSpacing,
          foreground: glowPaint,
          shadows: shadows,
        ),
      );
      tp.paint(canvas, l.origin);
      tp.dispose();
    }

    // 2. Extra thickness: an outline in the digit color around the glyphs.
    if (l.strokeWidth > 0) {
      final stroke = Paint()
        ..color = d.digitColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = l.strokeWidth
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round
        ..isAntiAlias = true;
      final tp = _painter(
        text,
        _style(d, l.fontSize, l.letterSpacing, foreground: stroke),
      );
      tp.paint(canvas, l.origin);
      tp.dispose();
    }

    // 3. Solid digits.
    final solid = _painter(text, _style(d, l.fontSize, l.letterSpacing));
    solid.paint(canvas, l.origin);
    solid.dispose();

    canvas.restore();
  }

  /// Pixel size for an export of [longSide] pixels wide.
  static Size exportSize(StencilDesign d, int width) =>
      Size(width.toDouble(), (width / d.aspect.ratio).roundToDouble());

  /// Renders [d] to a PNG at the given pixel [width].
  static Future<ui.Image> renderImage(StencilDesign d, int width) async {
    final size = exportSize(d, width);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, Offset.zero & size);
    paint(canvas, size, d);
    final picture = recorder.endRecording();
    try {
      return await picture.toImage(size.width.toInt(), size.height.toInt());
    } finally {
      picture.dispose();
    }
  }
}

/// [CustomPainter] adapter around [StencilRenderer].
class StencilPainter extends CustomPainter {
  const StencilPainter(this.design, {this.fill = false, this.stretch = true});

  final StencilDesign design;

  /// Full-screen mode, see [StencilRenderer.layout].
  final bool fill;
  final bool stretch;

  @override
  void paint(Canvas canvas, Size size) =>
      StencilRenderer.paint(canvas, size, design, fill: fill, stretch: stretch);

  @override
  bool shouldRepaint(StencilPainter old) =>
      old.fill != fill ||
      old.stretch != stretch ||
      !old.design.sameLook(design);
}

/// Checkerboard used in the editor to visualize transparency.
/// It is never part of an exported image.
class CheckerboardPainter extends CustomPainter {
  const CheckerboardPainter({
    this.light = const Color(0xFFFFFFFF),
    this.dark = const Color(0xFFE3E5EA),
    this.cells = 14,
  });

  final Color light;
  final Color dark;
  final int cells;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = light);
    final cell = math.max(6.0, size.height / cells);
    final p = Paint()..color = dark;
    for (var y = 0; y * cell < size.height; y++) {
      for (var x = 0; x * cell < size.width; x++) {
        if ((x + y).isOdd) {
          canvas.drawRect(Rect.fromLTWH(x * cell, y * cell, cell, cell), p);
        }
      }
    }
  }

  @override
  bool shouldRepaint(CheckerboardPainter old) =>
      old.light != light || old.dark != dark || old.cells != cells;
}
