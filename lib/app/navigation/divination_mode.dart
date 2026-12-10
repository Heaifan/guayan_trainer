import 'package:flutter/material.dart';

import '../../presentation/casting/casting_tokens.dart';

enum DivinationMode {
  liuyao('六爻'),
  bazi('八字');

  const DivinationMode(this.label);
  final String label;
}

/// 顶部轻量模式切换胶囊（六爻 ⇄ 八字）。
class DivinationModeSwitch extends StatelessWidget {
  const DivinationModeSwitch({
    super.key,
    required this.mode,
    required this.onChanged,
  });

  final DivinationMode mode;
  final ValueChanged<DivinationMode> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: CastingTokens.chipSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: CastingTokens.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final item in DivinationMode.values)
            _ModeChip(
              key: Key('mode_switch_${item.name}'),
              label: item.label,
              selected: mode == item,
              onTap: () => onChanged(item),
            ),
        ],
      ),
    );
  }
}

class _ModeChip extends StatelessWidget {
  const _ModeChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: selected ? CastingTokens.accent : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? CastingTokens.surface : CastingTokens.textSecondary,
          ),
        ),
      ),
    );
  }
}
