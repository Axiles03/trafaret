import 'package:flutter/material.dart';

import '../../models/stencil_design.dart';
import '../../rendering/stencil_renderer.dart';

/// Renders a design at its aspect ratio, with a checkerboard behind it when
/// the background is transparent. Colors animate smoothly between changes.
class StencilView extends StatelessWidget {
  const StencilView({
    super.key,
    required this.design,
    this.borderRadius = 16,
    this.animate = true,
    this.showBorder = true,
  });

  final StencilDesign design;
  final double borderRadius;
  final bool animate;
  final bool showBorder;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    final canvas = animate
        ? _AnimatedStencil(design: design)
        : CustomPaint(painter: StencilPainter(design), size: Size.infinite);

    return AspectRatio(
      aspectRatio: design.aspect.ratio,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: radius,
          border: showBorder
              ? Border.all(color: const Color(0x1F000000), width: 1)
              : null,
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: RepaintBoundary(
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (design.isTransparent)
                  const CustomPaint(painter: CheckerboardPainter()),
                canvas,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Interpolates colors and glow so preset switches feel smooth, while
/// geometry (size, spacing, position) follows sliders instantly.
class _AnimatedStencil extends ImplicitlyAnimatedWidget {
  const _AnimatedStencil({required this.design})
    : super(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );

  final StencilDesign design;

  @override
  AnimatedWidgetBaseState<_AnimatedStencil> createState() =>
      _AnimatedStencilState();
}

class _AnimatedStencilState extends AnimatedWidgetBaseState<_AnimatedStencil> {
  ColorTween? _digit;
  ColorTween? _bg;
  Tween<double>? _glow;

  @override
  void forEachTween(TweenVisitor<dynamic> visitor) {
    final d = widget.design;
    _digit = visitor(
      _digit,
      d.digitColor,
      (v) => ColorTween(begin: v as Color),
    ) as ColorTween?;
    _bg = visitor(
      _bg,
      d.backgroundColor,
      (v) => ColorTween(begin: v as Color),
    ) as ColorTween?;
    _glow = visitor(
      _glow,
      d.glowEnabled ? d.glowIntensity : 0.0,
      (v) => Tween<double>(begin: v as double),
    ) as Tween<double>?;
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.design;
    final glow = _glow?.evaluate(animation) ?? 0;
    final shown = d.copyWith(
      digitColor: _digit?.evaluate(animation) ?? d.digitColor,
      backgroundColor: _bg?.evaluate(animation) ?? d.backgroundColor,
      glowEnabled: glow > 0.001,
      glowIntensity: glow,
    );
    return CustomPaint(painter: StencilPainter(shown), size: Size.infinite);
  }
}
