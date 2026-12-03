import 'package:flutter/material.dart';

import '../../casting/casting_tokens.dart';

/// 中文 DSL 预览卡（白底细边框 + 浅豆青顶栏 + 语义行排版）。
class RuleDslPreview extends StatelessWidget {
  const RuleDslPreview({super.key, required this.dsl});

  final String dsl;

  @override
  Widget build(BuildContext context) {
    final text = dsl.isEmpty ? '尚未设置规则条件' : dsl;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: CastingTokens.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: CastingTokens.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: const BoxDecoration(
              color: CastingTokens.surfaceSoft,
              border: Border(bottom: BorderSide(color: CastingTokens.divider)),
            ),
            child: Row(
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                    color: CastingTokens.accent,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  '自动排版 · 不可直接手改语法',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: CastingTokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: SelectableText(
              text,
              style: const TextStyle(
                fontSize: 13,
                height: 1.6,
                color: CastingTokens.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
