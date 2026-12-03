import 'package:flutter/material.dart';

import '../../../presentation/shared/yao_glyph.dart';
import '../line_corner_badges.dart';
import '../review_page_state.dart';
import 'corner_badge_strip.dart';
import 'line_identity_text.dart';

/// 主卦与变卦共用的固定几何单元：文本、世应槽、爻象槽。
class HexagramLineCell extends StatelessWidget {
  const HexagramLineCell({
    super.key,
    required this.text,
    this.naYin,
    this.naYinKey,
    this.onNaYinTap,
    this.textContentKey,
    required this.yaoKind,
    this.yaoKey,
    this.shiYingKey,
    this.identity,
    this.shiYing,
    this.textWidth = 64,
    this.reverse = false,
    this.textShiGap = 8.0,
    this.yaoShiGap = 4.0,
    this.textKey,
    this.shiYingSlotKey,
    this.yaoSlotKey,
    this.yaoAnchorKey,
    this.badges = const [],
    this.isBadgeSelected,
    this.onBadgeTap,
    this.textStyle = const TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w700,
      color: Color(0xFF243744),
      height: 1.2,
    ),
  });

  final String text;
  final String? naYin;
  final Key? naYinKey;
  final VoidCallback? onNaYinTap;
  final Key? textContentKey;
  final ReviewLineIdentity? identity;
  final YaoKind? yaoKind;
  final Key? yaoKey;
  final Key? shiYingKey;
  final String? shiYing;
  final double textWidth;
  final TextStyle textStyle;
  final bool reverse;
  final double textShiGap;
  final double yaoShiGap;
  final Key? textKey;
  final Key? shiYingSlotKey;
  final Key? yaoSlotKey;
  final Key? yaoAnchorKey;
  final List<LineCornerBadge> badges;
  final bool Function(LineCornerBadge badge)? isBadgeSelected;
  final ValueChanged<LineCornerBadge>? onBadgeTap;

  static const _shiYingWidth = 14.0;
  static const _yaoWidth = 24.0;

  @override
  Widget build(BuildContext context) {
    final visibleText = identity == null
        ? Text(
            text,
            key: textContentKey,
            maxLines: 1,
            overflow: TextOverflow.clip,
            style: textStyle,
          )
        : LineIdentityText.buildText(
            identity!,
            key: textContentKey,
            style: textStyle,
          );
    final textWithBaseline = Baseline(
      baseline: 20,
      baselineType: TextBaseline.alphabetic,
      child: visibleText,
    );
    final textSlot = SizedBox(
      key: textKey,
      width: textWidth,
      height: 44,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                textWithBaseline,
                if (naYin != null && naYin!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Semantics(
                    key: naYinKey,
                    label: '纳音：$naYin',
                    hint: '可点击查看备注',
                    button: true,
                    onTap: onNaYinTap,
                    child: Baseline(
                      baseline: 10,
                      baselineType: TextBaseline.alphabetic,
                      child: Text(
                        naYin!,
                        maxLines: 1,
                        overflow: TextOverflow.clip,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w400,
                          color: Color(0xFF71838B),
                          height: 1.2,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (badges.isNotEmpty)
            Positioned(
              left: 0,
              top: 0.5,
              child: CornerBadgeStrip(
                badges: badges,
                maxVisible: 2,
                isSelected: isBadgeSelected,
                onBadgeTap: onBadgeTap,
              ),
            ),
        ],
      ),
    );
    final shiYingSlot = SizedBox(
      key: shiYingSlotKey,
      width: _shiYingWidth,
      child: KeyedSubtree(
        key: shiYingKey,
        child: Baseline(
          baseline: 21,
          baselineType: TextBaseline.alphabetic,
          child: Text(
            shiYing ?? '',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w700,
              color: Color(0xFFB66F6F),
            ),
          ),
        ),
      ),
    );
    final yaoAnchor = SizedBox(
      key: yaoAnchorKey,
      width: YaoGlyph.slotWidth,
      height: YaoGlyph.slotHeight,
      child: yaoKind == null
          ? const SizedBox.expand()
          : YaoGlyph(key: yaoKey, kind: yaoKind!),
    );
    final yaoSlot = SizedBox(
      key: yaoSlotKey,
      width: _yaoWidth,
      child: Center(child: yaoAnchor),
    );
    return SizedBox(
      width: textWidth + textShiGap + _shiYingWidth + yaoShiGap + _yaoWidth,
      height: 44,
      child: Row(
        children: reverse
            ? [
                yaoSlot,
                SizedBox(width: yaoShiGap),
                shiYingSlot,
                SizedBox(width: textShiGap),
                textSlot,
              ]
            : [
                textSlot,
                SizedBox(width: textShiGap),
                shiYingSlot,
                SizedBox(width: yaoShiGap),
                yaoSlot,
              ],
      ),
    );
  }
}
