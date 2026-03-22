// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

import '../data/demo_data.dart';
import '../design/app_text_styles.dart';
import '../design/design_tokens.dart';

class CurrencyToggle extends StatelessWidget {
  const CurrencyToggle({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final CurrencyUnit value;
  final ValueChanged<CurrencyUnit> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withOpacity(0.24)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: CurrencyUnit.values.map((unit) {
          final bool selected = unit == value;
          final String label = unit.name.toUpperCase();
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 1),
            child: GestureDetector(
              onTap: () => onChanged(unit),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: selected
                      ? SparrowColors.emerald.withOpacity(0.18)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                  border: selected
                      ? Border.all(
                          color: SparrowColors.emerald.withOpacity(0.55),
                        )
                      : null,
                ),
                child: Text(
                  label,
                  style: SparrowTextStyles.pillLabel(
                    context,
                    color: selected
                        ? const Color(0xFFD7FFF0)
                        : SparrowColors.foreground.withOpacity(0.72),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
