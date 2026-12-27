import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/app_theme.dart';
import '../../../core/haptics.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/stencil_number.dart';
import '../../../state/editor_controller.dart';
import '../../common/widgets.dart';

/// Large number input with −/+ steppers and quick picks 1–9.
class NumberEditor extends StatelessWidget {
  const NumberEditor({super.key});

  static const quickNumbers = ['1', '2', '3', '4', '5', '6', '7', '8', '9'];

  @override
  Widget build(BuildContext context) {
    final number = context.select<EditorController, String>(
      (c) => c.design.number,
    );
    final ctrl = context.read<EditorController>();
    final l = context.l10n;

    return SectionCard(
      title: l.t('number'),
      child: Column(
        children: [
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFFF4F5F7),
              borderRadius: BorderRadius.circular(18),
            ),
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                _Stepper(
                  icon: Icons.remove_rounded,
                  semantic: '-1',
                  onTap: () {
                    Haptics.selection(context);
                    ctrl.stepNumber(-1);
                  },
                ),
                Expanded(
                  child: _NumberField(
                    key: const ValueKey('number'),
                    value: number,
                    onChanged: ctrl.setNumber,
                  ),
                ),
                _Stepper(
                  icon: Icons.add_rounded,
                  semantic: '+1',
                  onTap: () {
                    Haptics.selection(context);
                    ctrl.stepNumber(1);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: quickNumbers.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final n = quickNumbers[i];
                final selected = n == number;
                return PressableScale(
                  onTap: () {
                    Haptics.selection(context);
                    ctrl.setNumber(n);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: selected ? AppColors.ink : const Color(0xFFF1F2F5),
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      n,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        color: selected ? Colors.white : AppColors.ink,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Digits-only field; never lets the design hold an invalid number.
class _NumberField extends StatefulWidget {
  const _NumberField({super.key, required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  @override
  State<_NumberField> createState() => _NumberFieldState();
}

class _NumberFieldState extends State<_NumberField> {
  late final TextEditingController _c = TextEditingController(
    text: widget.value,
  );
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (_focus.hasFocus) {
        _c.selection = TextSelection(
          baseOffset: 0,
          extentOffset: _c.text.length,
        );
      } else if (_c.text != widget.value) {
        _c.text = widget.value; // e.g. field left empty -> restore
      }
    });
  }

  @override
  void didUpdateWidget(covariant _NumberField old) {
    super.didUpdateWidget(old);
    if (_c.text != widget.value && !(_focus.hasFocus && _c.text.isEmpty)) {
      _c.value = TextEditingValue(
        text: widget.value,
        selection: TextSelection.collapsed(offset: widget.value.length),
      );
    }
  }

  @override
  void dispose() {
    _c.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _c,
      focusNode: _focus,
      textAlign: TextAlign.center,
      keyboardType: TextInputType.number,
      textInputAction: TextInputAction.done,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(StencilNumber.maxLength),
      ],
      onChanged: (v) {
        if (StencilNumber.isValid(v)) widget.onChanged(v);
      },
      onSubmitted: (_) => _c.text = widget.value,
      style: const TextStyle(
        fontSize: 44,
        height: 1.15,
        fontWeight: FontWeight.w800,
        letterSpacing: 1,
        fontFeatures: [FontFeature.tabularFigures()],
      ),
      decoration: const InputDecoration(
        filled: false,
        isDense: true,
        border: InputBorder.none,
        focusedBorder: InputBorder.none,
        contentPadding: EdgeInsets.symmetric(vertical: 6),
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.icon,
    required this.onTap,
    required this.semantic,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String semantic;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semantic,
      child: PressableScale(
        onTap: onTap,
        scale: 0.85,
        child: SizedBox(
          width: 56,
          height: 60,
          child: Icon(icon, color: AppColors.ink, size: 26),
        ),
      ),
    );
  }
}
