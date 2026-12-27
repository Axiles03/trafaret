import 'package:flutter/material.dart';

/// Brand colors of the Трафарет logo.
class LogoColors {
  LogoColors._();
  static const bgTop = Color(0xFF1C1F27);
  static const bgBottom = Color(0xFF060709);
  static const neon = Color(0xFF39FF14);
  static const taxi = Color(0xFFFFC400);
}

/// The app logo: a glowing neon "8" above a taxi checker band, on a dark
/// rounded tile. Drawn in code so it is crisp at every size; the same painter
/// produces the launcher icons and store graphics (see `tool/brand`).
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 32});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: const CustomPaint(painter: LogoPainter()),
    );
  }
}

class LogoPainter extends CustomPainter {
  const LogoPainter({
    this.drawBackground = true,
    this.rounded = true,
    this.contentScale = 1.0,
  });

  /// Paint the dark tile. Off for Android adaptive-icon foregrounds.
  final bool drawBackground;

  /// Rounded corners (off for full-bleed iOS / Play Store icons, which the
  /// platform masks itself).
  final bool rounded;

  /// Scales the "8" + checker band around the center (for safe zones).
  final double contentScale;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final rect = Offset.zero & Size.square(s);

    if (drawBackground) {
      final bg = Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [LogoColors.bgTop, LogoColors.bgBottom],
        ).createShader(rect);
      if (rounded) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, Radius.circular(s * 0.225)),
          bg,
        );
      } else {
        canvas.drawRect(rect, bg);
      }
      // Soft green light behind the digit.
      canvas.drawCircle(
        Offset(s * 0.5, s * 0.42),
        s * 0.36,
        Paint()
          ..shader =
              RadialGradient(
                colors: [
                  LogoColors.neon.withValues(alpha: 0.20),
                  LogoColors.neon.withValues(alpha: 0),
                ],
              ).createShader(
                Rect.fromCircle(
                  center: Offset(s * 0.5, s * 0.42),
                  radius: s * 0.36,
                ),
              ),
      );
    }

    canvas.save();
    canvas.translate(s / 2, s / 2);
    canvas.scale(contentScale);
    canvas.translate(-s / 2, -s / 2);

    // The "8": Archivo Black digit ink spans -0.012..0.700 em.
    const digitTop = 0.700, digitBottom = -0.012;
    final digitHeight = s * 0.50;
    final fontSize = digitHeight / (digitTop - digitBottom);
    final style = TextStyle(
      fontFamily: 'ArchivoBlack',
      fontSize: fontSize,
      height: 1,
      color: LogoColors.neon,
      shadows: [
        Shadow(
          color: LogoColors.neon.withValues(alpha: 0.9),
          blurRadius: s * 0.035,
        ),
        Shadow(
          color: LogoColors.neon.withValues(alpha: 0.55),
          blurRadius: s * 0.10,
        ),
      ],
    );
    final tp = TextPainter(
      text: TextSpan(text: '8', style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    final baseline = tp.computeDistanceToActualBaseline(
      TextBaseline.alphabetic,
    );
    const centerY = 0.42;
    final baselineY = s * centerY + (digitTop + digitBottom) / 2 * fontSize;
    tp.paint(canvas, Offset((s - tp.width) / 2, baselineY - baseline));
    tp.dispose();

    // Taxi checker band: 2 rows x 8 squares.
    const cols = 8, rows = 2;
    final cell = s * 0.06;
    final left = (s - cols * cell) / 2;
    final top = s * 0.74;
    final band = RRect.fromRectAndRadius(
      Rect.fromLTWH(left, top, cols * cell, rows * cell),
      Radius.circular(cell * 0.35),
    );
    canvas.save();
    canvas.clipRRect(band);
    canvas.drawRRect(band, Paint()..color = const Color(0xFF111111));
    final yellow = Paint()..color = LogoColors.taxi;
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        if ((r + c).isEven) {
          canvas.drawRect(
            Rect.fromLTWH(left + c * cell, top + r * cell, cell, cell),
            yellow,
          );
        }
      }
    }
    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(LogoPainter old) =>
      old.drawBackground != drawBackground ||
      old.rounded != rounded ||
      old.contentScale != contentScale;
}

/// "Создано с помощью TojikSoft" credit.
class TojikSoftCredit extends StatelessWidget {
  const TojikSoftCredit({super.key, required this.label, this.dark = false});

  /// Localized "Made with" text shown above the wordmark.
  final String label;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final muted = dark ? Colors.white54 : const Color(0xFF9AA0AE);
    return Semantics(
      label: '$label TojikSoft',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label.toUpperCase(),
            style: TextStyle(
              fontSize: 10.5,
              letterSpacing: 1.6,
              fontWeight: FontWeight.w600,
              color: muted,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: LogoColors.neon,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: LogoColors.neon.withValues(alpha: 0.7),
                      blurRadius: 6,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 7),
              ShaderMask(
                shaderCallback: (r) => const LinearGradient(
                  colors: [Color(0xFF1DB954), Color(0xFF0EA5E9)],
                ).createShader(r),
                blendMode: BlendMode.srcIn,
                child: const Text(
                  'TojikSoft',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
