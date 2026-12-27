import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_theme.dart';
import '../../../core/color_utils.dart';
import '../../../core/haptics.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/color_preset.dart';
import '../../../models/stencil_design.dart';
import '../../../state/editor_controller.dart';
import '../../common/widgets.dart';

/// "Recommended" and "All combinations" rows of circular swatches.
class PresetSection extends StatelessWidget {
  const PresetSection({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final activeId = context.select<EditorController, String?>((c) {
      final d = c.design;
      if (d.backgroundMode == BackgroundMode.transparent) {
        // Only the digit color matters visually.
        return null;
      }
      return c.activePreset?.id;
    });
    final activeName = activeId == null ? null : l.t('preset_$activeId');

    return SectionCard(
      padding: const EdgeInsets.fromLTRB(0, 14, 0, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                const Icon(Icons.auto_awesome_rounded, size: 17),
                const SizedBox(width: 6),
                Expanded(child: SectionTitle(l.t('recommended'))),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: Text(
                    activeName ?? '',
                    key: ValueKey(activeName),
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.inkSoft,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          _PresetRow(
            presets: ColorPresets.recommended,
            activeId: activeId,
            size: 54,
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              l.t('allCombinations'),
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.inkSoft,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 8),
          _PresetRow(
            presets: ColorPresets.others,
            activeId: activeId,
            size: 44,
          ),
        ],
      ),
    );
  }
}

class _PresetRow extends StatelessWidget {
  const _PresetRow({
    required this.presets,
    required this.activeId,
    required this.size,
  });

  final List<ColorPreset> presets;
  final String? activeId;
  final double size;

  @override
  Widget build(BuildContext context) {
    final ctrl = context.read<EditorController>();
    return SizedBox(
      height: size + 14,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        scrollDirection: Axis.horizontal,
        itemCount: presets.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, i) {
          final p = presets[i];
          return Center(
            child: PresetSwatch(
              preset: p,
              size: size,
              selected: p.id == activeId,
              onTap: () {
                Haptics.selection(context);
                ctrl.applyPreset(p);
              },
            ),
          );
        },
      ),
    );
  }
}

/// Circle showing a preset: background color with the digit color as an
/// inner "1" glyph-like stripe, so both colors read clearly at small size.
class PresetSwatch extends StatelessWidget {
  const PresetSwatch({
    super.key,
    required this.preset,
    required this.selected,
    required this.onTap,
    this.size = 50,
  });

  final ColorPreset preset;
  final bool selected;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final name = context.tr('preset_${preset.id}');
    return Semantics(
      button: true,
      selected: selected,
      label: name,
      child: Tooltip(
        message: name,
        child: PressableScale(
          onTap: onTap,
          scale: 0.9,
          child: AnimatedScale(
            scale: selected ? 1.08 : 1,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutBack,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: size,
              height: size,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? AppColors.ink : Colors.transparent,
                  width: 2.2,
                ),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: preset.background,
                      border: Border.all(
                        color: const Color(0x1F000000),
                        width: 1,
                      ),
                      boxShadow: ColorUtils.isLight(preset.background)
                          ? null
                          : [
                              BoxShadow(
                                color: preset.digit.withValues(alpha: 0.35),
                                blurRadius: 8,
                              ),
                            ],
                    ),
                  ),
                  // Digit color: a bold "8" preview so the swatch reads as a
                  // number-on-background combination.
                  Center(
                    child: Text(
                      '8',
                      style: TextStyle(
                        fontFamily: 'ArchivoBlack',
                        fontSize: size * 0.42,
                        height: 1,
                        color: preset.digit,
                      ),
                    ),
                  ),
                  if (selected)
                    Align(
                      alignment: Alignment.bottomRight,
                      child: Container(
                        width: size * 0.3,
                        height: size * 0.3,
                        decoration: const BoxDecoration(
                          color: AppColors.ink,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.check_rounded,
                          color: Colors.white,
                          size: size * 0.22,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
