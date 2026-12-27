import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/color_utils.dart';
import '../../core/haptics.dart';
import '../../l10n/app_localizations.dart';
import '../../models/stencil_design.dart';
import '../../state/settings_controller.dart';
import '../common/stencil_view.dart';
import '../common/widgets.dart';

enum ColorTarget { digits, background }

/// Opens the picker and returns the chosen color (or null when dismissed).
Future<Color?> showStencilColorPicker(
  BuildContext context, {
  required StencilDesign design,
  required ColorTarget target,
}) {
  return showModalBottomSheet<Color>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => ColorPickerSheet(design: design, target: target),
  );
}

class ColorPickerSheet extends StatefulWidget {
  const ColorPickerSheet({
    super.key,
    required this.design,
    required this.target,
  });

  final StencilDesign design;
  final ColorTarget target;

  @override
  State<ColorPickerSheet> createState() => _ColorPickerSheetState();
}

class _ColorPickerSheetState extends State<ColorPickerSheet> {
  late HSVColor _hsv;
  late final TextEditingController _hex;
  final _hexFocus = FocusNode();
  bool _hexError = false;
  bool _showRgb = false;

  static const _quick = <Color>[
    Color(0xFFFFFFFF),
    Color(0xFF000000),
    Color(0xFFFF0000),
    Color(0xFFFF5A00),
    Color(0xFFFFD700),
    Color(0xFFFFFF00),
    Color(0xFF39FF14),
    Color(0xFF00E5C7),
    Color(0xFF00FFFF),
    Color(0xFF0066FF),
    Color(0xFFBF00FF),
    Color(0xFFFF1493),
    Color(0xFF071426),
    Color(0xFF8A8F99),
  ];

  Color get _color => _hsv.toColor();

  @override
  void initState() {
    super.initState();
    final initial = widget.target == ColorTarget.digits
        ? widget.design.digitColor
        : widget.design.backgroundColor;
    _hsv = HSVColor.fromColor(initial.withValues(alpha: 1));
    _hex = TextEditingController(text: ColorUtils.toHex(initial));
  }

  @override
  void dispose() {
    _hex.dispose();
    _hexFocus.dispose();
    super.dispose();
  }

  void _setHsv(HSVColor hsv, {bool updateHex = true}) {
    setState(() {
      _hsv = hsv;
      _hexError = false;
      if (updateHex && !_hexFocus.hasFocus) {
        _hex.text = ColorUtils.toHex(_color);
      }
    });
  }

  void _setColor(Color c) {
    // Keep hue when picking greys so the wheel thumb does not jump.
    final next = HSVColor.fromColor(c);
    _setHsv(next.saturation == 0 ? next.withHue(_hsv.hue) : next);
    if (_hexFocus.hasFocus) _hex.text = ColorUtils.toHex(c);
  }

  void _onHexChanged(String v) {
    final c = ColorUtils.parseHex(v);
    if (c == null) {
      setState(() => _hexError = v.replaceAll('#', '').length >= 6);
      return;
    }
    _setHsv(HSVColor.fromColor(c), updateHex: false);
  }

  void _confirm() {
    context.read<SettingsController>().addRecentColor(_color);
    Haptics.light(context);
    Navigator.of(context).pop(_color);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final isDigits = widget.target == ColorTarget.digits;
    final preview = isDigits
        ? widget.design.copyWith(digitColor: _color)
        : widget.design.copyWith(
            backgroundColor: _color,
            backgroundMode: BackgroundMode.solid,
          );
    final recent = context.select<SettingsController, List<Color>>(
      (s) => s.recentColors,
    );

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.t(isDigits ? 'digitColor' : 'backgroundColor'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 14),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 260,
                  maxHeight: 150,
                ),
                child: StencilView(
                  design: preview,
                  borderRadius: 12,
                  animate: false,
                ),
              ),
            ),
            const SizedBox(height: 18),
            Center(
              child: LayoutBuilder(
                builder: (context, c) {
                  final size = math.min(c.maxWidth, 250.0);
                  return SizedBox(
                    width: size,
                    height: size,
                    child: _ColorWheel(hsv: _hsv, onChanged: (h) => _setHsv(h)),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            _GradientSlider(
              label: l.t('brightness'),
              value: _hsv.value,
              colors: [Colors.black, _hsv.withValue(1).toColor()],
              onChanged: (v) => _setHsv(_hsv.withValue(v)),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: _color,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0x22000000)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _hex,
                    focusNode: _hexFocus,
                    onChanged: _onHexChanged,
                    textCapitalization: TextCapitalization.characters,
                    autocorrect: false,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                        RegExp(r'[#0-9a-fA-F]'),
                      ),
                      LengthLimitingTextInputFormatter(9),
                    ],
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                    decoration: InputDecoration(
                      labelText: 'HEX',
                      errorText: _hexError ? l.t('invalidHex') : null,
                      isDense: true,
                    ),
                    onSubmitted: (_) => _hex.text = ColorUtils.toHex(_color),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  tooltip: 'RGB',
                  isSelected: _showRgb,
                  onPressed: () => setState(() => _showRgb = !_showRgb),
                  icon: const Icon(Icons.tune_rounded),
                ),
              ],
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              child: _showRgb
                  ? Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: _RgbSliders(color: _color, onChanged: _setColor),
                    )
                  : const SizedBox(width: double.infinity),
            ),
            if (recent.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(l.t('recentColors'), style: _labelStyle),
              const SizedBox(height: 8),
              _Swatches(colors: recent, selected: _color, onTap: _setColor),
            ],
            const SizedBox(height: 16),
            Text(l.t('palette'), style: _labelStyle),
            const SizedBox(height: 8),
            _Swatches(colors: _quick, selected: _color, onTap: _setColor),
            const SizedBox(height: 20),
            FilledButton(onPressed: _confirm, child: Text(l.t('apply'))),
          ],
        ),
      ),
    );
  }

  static const _labelStyle = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: AppColors.inkSoft,
  );
}

class _Swatches extends StatelessWidget {
  const _Swatches({
    required this.colors,
    required this.selected,
    required this.onTap,
  });

  final List<Color> colors;
  final Color selected;
  final ValueChanged<Color> onTap;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final c in colors)
          PressableScale(
            onTap: () => onTap(c),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.all(2.5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: c.toARGB32() == selected.toARGB32()
                      ? AppColors.ink
                      : Colors.transparent,
                  width: 2,
                ),
              ),
              child: ColorDot(color: c, size: 30),
            ),
          ),
      ],
    );
  }
}

/// Hue (angle) / saturation (radius) wheel.
class _ColorWheel extends StatelessWidget {
  const _ColorWheel({required this.hsv, required this.onChanged});

  final HSVColor hsv;
  final ValueChanged<HSVColor> onChanged;

  void _handle(Offset local, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    final d = local - center;
    final hue = (math.atan2(d.dy, d.dx) * 180 / math.pi + 360) % 360;
    final sat = (d.distance / radius).clamp(0.0, 1.0);
    onChanged(hsv.withHue(hue).withSaturation(sat));
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final size = Size(c.maxWidth, c.maxHeight);
        return GestureDetector(
          onPanStart: (e) => _handle(e.localPosition, size),
          onPanUpdate: (e) => _handle(e.localPosition, size),
          onTapDown: (e) => _handle(e.localPosition, size),
          child: CustomPaint(size: size, painter: _WheelPainter(hsv)),
        );
      },
    );
  }
}

class _WheelPainter extends CustomPainter {
  _WheelPainter(this.hsv);
  final HSVColor hsv;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final hues = [
      for (var i = 0; i <= 12; i++)
        HSVColor.fromAHSV(1, (i * 30) % 360, 1, 1).toColor(),
    ];
    canvas.drawCircle(
      center,
      radius,
      Paint()..shader = SweepGradient(colors: hues).createShader(rect),
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = const RadialGradient(
          colors: [Colors.white, Color(0x00FFFFFF)],
        ).createShader(rect),
    );
    // Darken according to the brightness value.
    if (hsv.value < 1) {
      canvas.drawCircle(
        center,
        radius,
        Paint()..color = Colors.black.withValues(alpha: 1 - hsv.value),
      );
    }

    final angle = hsv.hue * math.pi / 180;
    final p =
        center +
        Offset(math.cos(angle), math.sin(angle)) * (hsv.saturation * radius);
    canvas.drawCircle(
      p,
      13,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.25)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    canvas.drawCircle(p, 12, Paint()..color = Colors.white);
    canvas.drawCircle(p, 9, Paint()..color = hsv.toColor());
  }

  @override
  bool shouldRepaint(_WheelPainter old) => old.hsv != hsv;
}

class _GradientSlider extends StatelessWidget {
  const _GradientSlider({
    required this.label,
    required this.value,
    required this.colors,
    required this.onChanged,
    this.max = 1,
  });

  final String label;
  final double value;
  final double max;
  final List<Color> colors;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 86,
          child: Text(
            label,
            style: const TextStyle(fontSize: 13, color: AppColors.inkSoft),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Expanded(
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                height: 10,
                margin: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(5),
                  gradient: LinearGradient(colors: colors),
                  border: Border.all(color: const Color(0x14000000)),
                ),
              ),
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  activeTrackColor: Colors.transparent,
                  inactiveTrackColor: Colors.transparent,
                  thumbColor: Colors.white,
                  thumbShape: const _RingThumb(),
                ),
                child: Slider(
                  value: value.clamp(0, max),
                  max: max,
                  onChanged: onChanged,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RingThumb extends SliderComponentShape {
  const _RingThumb();

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) =>
      const Size.fromRadius(11);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final c = context.canvas;
    c.drawCircle(
      center,
      11,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.2)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
    c.drawCircle(center, 10, Paint()..color = Colors.white);
    c.drawCircle(
      center,
      10,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0x22000000),
    );
  }
}

class _RgbSliders extends StatelessWidget {
  const _RgbSliders({required this.color, required this.onChanged});

  final Color color;
  final ValueChanged<Color> onChanged;

  @override
  Widget build(BuildContext context) {
    final r = ColorUtils.red8(color);
    final g = ColorUtils.green8(color);
    final b = ColorUtils.blue8(color);
    Widget row(String label, int v, List<Color> grad, Color Function(int) mk) {
      return Row(
        children: [
          Expanded(
            child: _GradientSlider(
              label: '$label  $v',
              value: v.toDouble(),
              max: 255,
              colors: grad,
              onChanged: (x) => onChanged(mk(x.round())),
            ),
          ),
        ],
      );
    }

    return Column(
      children: [
        row('R', r, [
          ColorUtils.fromRgb(0, g, b),
          ColorUtils.fromRgb(255, g, b),
        ], (x) => ColorUtils.fromRgb(x, g, b)),
        row('G', g, [
          ColorUtils.fromRgb(r, 0, b),
          ColorUtils.fromRgb(r, 255, b),
        ], (x) => ColorUtils.fromRgb(r, x, b)),
        row('B', b, [
          ColorUtils.fromRgb(r, g, 0),
          ColorUtils.fromRgb(r, g, 255),
        ], (x) => ColorUtils.fromRgb(r, g, x)),
      ],
    );
  }
}
