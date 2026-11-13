import 'package:flutter/material.dart';

import '../../../presentation/shared/yao_glyph.dart';
import '../review_page_state.dart';
import 'line_identity_text.dart';

/// 主卦与变卦共用的固定几何单元：文本、世应槽、爻象槽。
class HexagramLineCell extends StatelessWidget {
  const HexagramLineCell({
    super.key,
    required this.text,
    this.naYin,
    this.naYinKey,
    this.naYinObstacleKey,
    this.onNaYinTap,
    this.textContentKey,
    required this.yaoKind,
    this.yaoKey,
    this.shiYingKey,
    this.shiYingObstacleKey,
    this.identity,
    this.shiYing,
    this.textWidth = 64,
    this.reverse = false,
    this.yaoShiGap = 4.0,
    this.textKey,
    this.textAnchorKey,
    this.shiYingSlotKey,
    this.yaoSlotKey,
    this.yaoAnchorKey,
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
  final Key? naYinObstacleKey;
  final VoidCallback? onNaYinTap;
  final Key? textContentKey;
  final ReviewLineIdentity? identity;
  final YaoKind? yaoKind;
  final Key? yaoKey;
  final Key? shiYingKey;
  final Key? shiYingObstacleKey;
  final String? shiYing;
  final double textWidth;
  final TextStyle textStyle;
  final bool reverse;
  final double yaoShiGap;
  final Key? textKey;
  final Key? textAnchorKey;
  final Key? shiYingSlotKey;
  final Key? yaoSlotKey;
  final Key? yaoAnchorKey;

  static const _shiYingWidth = 14.0;
  static const _yaoWidth = 24.0;

  @override
  Widget build(BuildContext context) {
    final textSlot = SizedBox(
      key: textKey,
      width: textWidth,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Baseline(
            key: textAnchorKey,
            baseline: 16,
            baselineType: TextBaseline.alphabetic,
            child: identity == null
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
                  ),
          ),
          if (naYin != null && naYin!.isNotEmpty) ...[
            const SizedBox(height: 2),
            KeyedSubtree(
              key: naYinObstacleKey,
              child: Semantics(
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
            ),
          ],
        ],
      ),
    );
    final shiYingSlot = SizedBox(
      key: shiYingSlotKey,
      width: _shiYingWidth,
      child: KeyedSubtree(
        key: shiYingObstacleKey,
        child: Baseline(
          baseline: 21,
          baselineType: TextBaseline.alphabetic,
          child: Text(
            shiYing ?? '',
            key: shiYingKey,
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
      width: textWidth + 8 + _shiYingWidth + yaoShiGap + _yaoWidth,
      height: 44,
      child: Row(
        children: reverse
            ? [
                yaoSlot,
                SizedBox(width: yaoShiGap),
                shiYingSlot,
                const SizedBox(width: 8),
                textSlot,
              ]
            : [
                textSlot,
                const SizedBox(width: 8),
                shiYingSlot,
                SizedBox(width: yaoShiGap),
                yaoSlot,
              ],
      ),
    );
  }
}
