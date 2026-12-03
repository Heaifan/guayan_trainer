import 'package:flutter/material.dart';

import '../../../domain/line_state.dart';
import '../../../presentation/shared/yao_glyph.dart';
import '../casting_page_state.dart';
import '../casting_tokens.dart';

/// 六爻录入单行（行高 52 DIP）：行内直接点选少阳/少阴/老阳/老阴，无需弹窗。
class SixYaoInputRow extends StatelessWidget {
  const SixYaoInputRow({
    super.key,
    required this.position,
    required this.line,
    required this.editing,
    required this.onTap,
    this.onQuickSelect,
    this.onClear,
  });

  final int position;
  final LineState? line;
  final bool editing;
  final VoidCallback onTap;
  final ValueChanged<MovementType>? onQuickSelect;
  final VoidCallback? onClear;

  static const double _rowHeight = 52;
  static const double _labelWidth = 30;
  static const double _glyphSlotWidth = 36;

  static const _options = [
    (MovementType.shaoYang, '少阳', false),
    (MovementType.shaoYin, '少阴', false),
    (MovementType.laoYang, '老阳', true),
    (MovementType.laoYin, '老阴', true),
  ];

  @override
  Widget build(BuildContext context) {
    final label = linePositionName(position);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          height: _rowHeight,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: editing
                ? CastingTokens.editSurface
                : (line != null
                    ? CastingTokens.completeSurface.withValues(alpha: 0.45)
                    : Colors.transparent),
            borderRadius: BorderRadius.circular(8),
            border: editing
                ? Border.all(color: CastingTokens.editBorder)
                : null,
          ),
          child: Row(
            children: [
              SizedBox(
                width: _labelWidth,
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: editing ? 12 : 11,
                    fontWeight: editing || line != null
                        ? FontWeight.w700
                        : FontWeight.w500,
                    color: editing
                        ? CastingTokens.textPrimary
                        : (line != null
                            ? CastingTokens.textBody
                            : CastingTokens.textMuted),
                    height: 1.2,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              SizedBox(
                width: _glyphSlotWidth,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: line == null
                      ? const Text(
                          '待选',
                          style: TextStyle(
                            fontSize: 10,
                            color: CastingTokens.textMuted,
                            height: 1.2,
                          ),
                        )
                      : YaoGlyph.fromMovement(line!.movementType),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Row(
                  children: [
                    for (var i = 0; i < _options.length; i++) ...[
                      if (i > 0) const SizedBox(width: 4),
                      Expanded(
                        child: _InlineYaoButton(
                          key: Key('yao_quick_${position}_${_options[i].$1.name}'),
                          label: _options[i].$2,
                          isMoving: _options[i].$3,
                          selected: line?.movementType == _options[i].$1,
                          onTap: () {
                            final type = _options[i].$1;
                            if (line?.movementType == type && onClear != null) {
                              onClear!();
                            } else if (onQuickSelect != null) {
                              onQuickSelect!(type);
                            } else {
                              onTap();
                            }
                          },
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InlineYaoButton extends StatelessWidget {
  const _InlineYaoButton({
    super.key,
    required this.label,
    required this.isMoving,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool isMoving;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final activeColor = isMoving
        ? CastingTokens.traditionalGold
        : CastingTokens.accent;
    final idleBorder = isMoving
        ? CastingTokens.relationRedBorder.withValues(alpha: 0.7)
        : CastingTokens.chipBorder;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(7),
        child: Container(
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? activeColor : CastingTokens.surface,
            borderRadius: BorderRadius.circular(7),
            border: Border.all(
              color: selected ? activeColor : idleBorder,
            ),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.clip,
            style: TextStyle(
              fontSize: 11,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected
                  ? CastingTokens.surface
                  : (isMoving
                      ? CastingTokens.traditionalGold
                      : CastingTokens.textBody),
              height: 1.1,
            ),
          ),
        ),
      ),
    );
  }
}
