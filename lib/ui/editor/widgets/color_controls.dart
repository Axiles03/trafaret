import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_theme.dart';
import '../../../core/color_utils.dart';
import '../../../core/haptics.dart';
import '../../../l10n/app_localizations.dart';
import '../../../state/editor_controller.dart';
import '../../color_picker/color_picker_sheet.dart';
import '../../common/widgets.dart';

/// "Цвет цифр" / "Цвет фона" buttons plus reset-to-preset.
class ColorControls extends StatelessWidget {
  const ColorControls({super.key});

  Future<void> _pick(BuildContext context, ColorTarget target) async {
    final ctrl = context.read<EditorController>();
    final c = await showStencilColorPicker(
      context,
      design: ctrl.design,
      target: target,
    );
    if (c == null) return;
    if (target == ColorTarget.digits) {
      ctrl.setDigitColor(c);
    } else {
      ctrl.setBackgroundColor(c);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final (digit, bg, transparent, modified) = context
        .select<EditorController, (Color, Color, bool, bool)>(
          (c) => (
            c.design.digitColor,
            c.design.backgroundColor,
            c.design.isTransparent,
            c.colorsModified || c.design.isTransparent,
          ),
        );

    return SectionCard(
      title: l.t('colors'),
      trailing: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: modified ? 1 : 0.35,
        child: TextButton.icon(
          onPressed: modified
              ? () {
                  Haptics.light(context);
                  context.read<EditorController>().resetToPreset();
                }
              : null,
          style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
          icon: const Icon(Icons.restart_alt_rounded, size: 18),
          label: Text(l.t('resetToPreset')),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: _ColorButton(
              label: l.t('digitColor'),
              color: digit,
              onTap: () => _pick(context, ColorTarget.digits),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _ColorButton(
              label: l.t('backgroundColor'),
              color: bg,
              transparentLabel: transparent ? l.t('transparent') : null,
              onTap: () => _pick(context, ColorTarget.background),
            ),
          ),
        ],
      ),
    );
  }
}

class _ColorButton extends StatelessWidget {
  const _ColorButton({
    required this.label,
    required this.color,
    required this.onTap,
    this.transparentLabel,
  });

  final String label;
  final Color color;
  final VoidCallback onTap;
  final String? transparentLabel;

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFFF4F5F7),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 240),
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: transparentLabel != null ? Colors.white : color,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: const Color(0x22000000)),
              ),
              child: transparentLabel != null
                  ? const Icon(
                      Icons.blur_off_rounded,
                      size: 18,
                      color: AppColors.inkFaint,
                    )
                  : null,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    transparentLabel ?? ColorUtils.toHex(color),
                    maxLines: 1,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.inkSoft,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.inkFaint,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
