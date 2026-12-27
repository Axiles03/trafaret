import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_theme.dart';
import '../../../core/haptics.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/stencil_design.dart';
import '../../../models/stencil_font.dart';
import '../../../state/editor_controller.dart';
import '../../color_picker/color_picker_sheet.dart';
import '../../common/widgets.dart';

enum CustomizeTab { typography, background, glow }

/// Tabbed card with typography, background and glow settings.
class CustomizePanel extends StatefulWidget {
  const CustomizePanel({super.key});

  @override
  State<CustomizePanel> createState() => _CustomizePanelState();
}

class _CustomizePanelState extends State<CustomizePanel> {
  CustomizeTab _tab = CustomizeTab.typography;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SegmentedPills<CustomizeTab>(
            values: CustomizeTab.values,
            selected: _tab,
            iconOf: (t) => switch (t) {
              CustomizeTab.typography => Icons.text_fields_rounded,
              CustomizeTab.background => Icons.texture_rounded,
              CustomizeTab.glow => Icons.flare_rounded,
            },
            labelOf: (t) => l.t('tab_${t.name}'),
            onChanged: (t) {
              Haptics.selection(context);
              setState(() => _tab = t);
            },
          ),
          const SizedBox(height: 14),
          AnimatedSize(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              transitionBuilder: (child, a) =>
                  FadeTransition(opacity: a, child: child),
              child: switch (_tab) {
                CustomizeTab.typography => const TypographyPanel(
                  key: ValueKey('typo'),
                ),
                CustomizeTab.background => const BackgroundPanel(
                  key: ValueKey('bg'),
                ),
                CustomizeTab.glow => const GlowPanel(key: ValueKey('glow')),
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Typography
// ---------------------------------------------------------------------------

class TypographyPanel extends StatelessWidget {
  const TypographyPanel({super.key});

  String _pct(double v) => '${(v * 100).round()}%';

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final ctrl = context.read<EditorController>();
    final d = context.select<EditorController, _TypoState>(
      (c) => _TypoState.of(c.design),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 84,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: StencilFont.values.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final f = StencilFont.values[i];
              return _FontCard(
                font: f,
                label: l.t('font_${f.name}'),
                selected: f == d.font,
                onTap: () {
                  Haptics.selection(context);
                  ctrl.setFont(f);
                },
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        LabeledSlider(
          label: l.t('size'),
          value: d.size,
          min: StencilDesign.minSize,
          max: StencilDesign.maxSize,
          format: _pct,
          onChanged: ctrl.setSize,
        ),
        LabeledSlider(
          label: l.t('letterSpacing'),
          value: d.letterSpacing,
          min: StencilDesign.minLetterSpacing,
          max: StencilDesign.maxLetterSpacing,
          format: (v) => (v * 100).round().toString(),
          onChanged: ctrl.setLetterSpacing,
        ),
        LabeledSlider(
          label: l.t('thickness'),
          value: d.thickness,
          min: 0,
          max: StencilDesign.maxThickness,
          format: (v) => '+${(v / StencilDesign.maxThickness * 100).round()}%',
          onChanged: ctrl.setThickness,
        ),
        LabeledSlider(
          label: l.t('positionX'),
          value: d.offsetX,
          min: -StencilDesign.maxOffset,
          max: StencilDesign.maxOffset,
          format: (v) => (v * 100).round().toString(),
          onChanged: (v) => ctrl.setOffsetX(v.abs() < 0.012 ? 0 : v),
        ),
        LabeledSlider(
          label: l.t('positionY'),
          value: d.offsetY,
          min: -StencilDesign.maxOffset,
          max: StencilDesign.maxOffset,
          format: (v) => (v * 100).round().toString(),
          onChanged: (v) => ctrl.setOffsetY(v.abs() < 0.012 ? 0 : v),
        ),
        const SizedBox(height: 4),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: () {
              Haptics.light(context);
              ctrl.resetTypography();
            },
            icon: const Icon(Icons.restart_alt_rounded, size: 18),
            label: Text(l.t('resetTypography')),
          ),
        ),
      ],
    );
  }
}

@immutable
class _TypoState {
  const _TypoState(
    this.font,
    this.size,
    this.letterSpacing,
    this.thickness,
    this.offsetX,
    this.offsetY,
  );

  factory _TypoState.of(StencilDesign d) => _TypoState(
    d.font,
    d.size,
    d.letterSpacing,
    d.thickness,
    d.offsetX,
    d.offsetY,
  );

  final StencilFont font;
  final double size, letterSpacing, thickness, offsetX, offsetY;

  @override
  bool operator ==(Object o) =>
      o is _TypoState &&
      o.font == font &&
      o.size == size &&
      o.letterSpacing == letterSpacing &&
      o.thickness == thickness &&
      o.offsetX == offsetX &&
      o.offsetY == offsetY;

  @override
  int get hashCode =>
      Object.hash(font, size, letterSpacing, thickness, offsetX, offsetY);
}

class _FontCard extends StatelessWidget {
  const _FontCard({
    required this.font,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final StencilFont font;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 96,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.ink : const Color(0xFFF4F5F7),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '18',
                  style: TextStyle(
                    fontFamily: font.family,
                    fontVariations: font.variations,
                    fontSize: 24,
                    height: 1.15,
                    color: selected ? Colors.white : AppColors.ink,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white70 : AppColors.inkSoft,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Background
// ---------------------------------------------------------------------------

class BackgroundPanel extends StatelessWidget {
  const BackgroundPanel({super.key});

  static const _quickBg = [
    Color(0xFFFFFFFF),
    Color(0xFF000000),
    Color(0xFF071426),
    Color(0xFF1C1C1E),
    Color(0xFFF2F2F2),
  ];

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final ctrl = context.read<EditorController>();
    final (mode, bg, aspect) = context
        .select<EditorController, (BackgroundMode, Color, StencilAspect)>(
          (c) => (
            c.design.backgroundMode,
            c.design.backgroundColor,
            c.design.aspect,
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedPills<BackgroundMode>(
          values: BackgroundMode.values,
          selected: mode,
          labelOf: (m) => l.t('bg_${m.name}'),
          iconOf: (m) => m == BackgroundMode.solid
              ? Icons.square_rounded
              : Icons.grid_4x4_rounded,
          onChanged: (m) {
            Haptics.selection(context);
            ctrl.setBackgroundMode(m);
          },
        ),
        const SizedBox(height: 12),
        AnimatedCrossFade(
          duration: const Duration(milliseconds: 220),
          crossFadeState: mode == BackgroundMode.solid
              ? CrossFadeState.showFirst
              : CrossFadeState.showSecond,
          firstChild: Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final c in _quickBg)
                PressableScale(
                  onTap: () {
                    Haptics.selection(context);
                    ctrl.setBackgroundColor(c);
                  },
                  child: Container(
                    padding: const EdgeInsets.all(2.5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        width: 2,
                        color: bg.toARGB32() == c.toARGB32()
                            ? AppColors.ink
                            : Colors.transparent,
                      ),
                    ),
                    child: ColorDot(color: c, size: 34),
                  ),
                ),
              PressableScale(
                onTap: () async {
                  final c = await showStencilColorPicker(
                    context,
                    design: ctrl.design,
                    target: ColorTarget.background,
                  );
                  if (c != null) ctrl.setBackgroundColor(c);
                },
                child: Container(
                  height: 39,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F2F5),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.palette_outlined, size: 18),
                      const SizedBox(width: 6),
                      Text(
                        l.t('customColor'),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          secondChild: _InfoNote(text: l.t('transparentHint')),
        ),
        const SizedBox(height: 16),
        Text(
          l.t('format'),
          style: const TextStyle(
            fontSize: 13.5,
            color: AppColors.inkSoft,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        SegmentedPills<StencilAspect>(
          values: StencilAspect.values,
          selected: aspect,
          labelOf: (a) => a.label,
          onChanged: (a) {
            Haptics.selection(context);
            ctrl.setAspect(a);
          },
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Glow
// ---------------------------------------------------------------------------

class GlowPanel extends StatelessWidget {
  const GlowPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final ctrl = context.read<EditorController>();
    final (
      enabled,
      intensity,
      radius,
    ) = context.select<EditorController, (bool, double, double)>(
      (c) =>
          (c.design.glowEnabled, c.design.glowIntensity, c.design.glowRadius),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l.t('glowEnable'),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Switch(
              value: enabled,
              onChanged: (v) {
                Haptics.selection(context);
                ctrl.setGlowEnabled(v);
              },
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: _ChipButton(
                label: l.t('glowSoft'),
                icon: Icons.wb_twilight_rounded,
                onTap: () => ctrl.applyGlowPreset(neon: false),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _ChipButton(
                label: l.t('glowNeon'),
                icon: Icons.bolt_rounded,
                onTap: () => ctrl.applyGlowPreset(neon: true),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        LabeledSlider(
          label: l.t('glowIntensity'),
          value: intensity,
          min: 0,
          max: 1,
          enabled: enabled,
          format: (v) => '${(v * 100).round()}%',
          onChanged: ctrl.setGlowIntensity,
        ),
        LabeledSlider(
          label: l.t('glowRadius'),
          value: radius,
          min: 0,
          max: 1,
          enabled: enabled,
          format: (v) => '${(v * 100).round()}%',
          onChanged: ctrl.setGlowRadius,
        ),
        const SizedBox(height: 6),
        _InfoNote(text: l.t('glowNote')),
      ],
    );
  }
}

class _ChipButton extends StatelessWidget {
  const _ChipButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: () {
        Haptics.selection(context);
        onTap();
      },
      child: Container(
        height: 40,
        decoration: BoxDecoration(
          color: const Color(0xFFF1F2F5),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoNote extends StatelessWidget {
  const _InfoNote({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F5F7),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 17,
            color: AppColors.inkSoft,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.inkSoft,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
