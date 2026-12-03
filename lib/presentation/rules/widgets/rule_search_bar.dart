import 'package:flutter/material.dart';

import '../../casting/casting_tokens.dart';

/// 规则搜索框（40dp 紧凑白底圆角框，对齐排卦与关系页输入控件）。
class RuleSearchBar extends StatelessWidget {
  const RuleSearchBar({
    super.key,
    required this.hintText,
    required this.onChanged,
    this.trailingBadge,
  });

  final String hintText;
  final ValueChanged<String> onChanged;
  final String? trailingBadge;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: TextField(
        onChanged: onChanged,
        style: const TextStyle(
          fontSize: 13,
          color: CastingTokens.textPrimary,
        ),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: const TextStyle(
            fontSize: 13,
            color: CastingTokens.textMuted,
          ),
          prefixIcon: const Icon(
            Icons.search_rounded,
            size: 19,
            color: CastingTokens.textSecondary,
          ),
          prefixIconConstraints: const BoxConstraints(
            minWidth: 38,
            minHeight: 40,
          ),
          suffixIcon: trailingBadge == null
              ? null
              : Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Center(
                    widthFactor: 1,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: CastingTokens.chipSurface,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: CastingTokens.border),
                      ),
                      child: Text(
                        trailingBadge!,
                        style: const TextStyle(
                          fontSize: 10,
                          color: CastingTokens.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
          filled: true,
          fillColor: CastingTokens.surface,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 10,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: CastingTokens.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: CastingTokens.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(
              color: CastingTokens.accentBorder,
              width: 1.4,
            ),
          ),
        ),
      ),
    );
  }
}
