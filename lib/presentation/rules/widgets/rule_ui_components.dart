import 'package:flutter/material.dart';

import '../../casting/casting_tokens.dart';

/// 规则库通用语义胶囊标签。
class RuleSemanticPill extends StatelessWidget {
  const RuleSemanticPill({
    super.key,
    required this.label,
    required this.textColor,
    required this.backgroundColor,
    this.borderColor,
    this.fontSize = 10,
    this.padding = const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
  });

  final String label;
  final Color textColor;
  final Color backgroundColor;
  final Color? borderColor;
  final double fontSize;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(5),
        border: borderColor == null ? null : Border.all(color: borderColor!),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w600,
          color: textColor,
          height: 1.2,
        ),
      ),
    );
  }
}

/// 规则台账风格卡片外壳：左侧 4dp 语义色条 + 12px 圆角白底细边框。
class RuleLedgerCardShell extends StatelessWidget {
  const RuleLedgerCardShell({
    super.key,
    required this.stripeColor,
    required this.child,
    this.backgroundColor = CastingTokens.surface,
    this.borderColor = CastingTokens.border,
    this.onTap,
    this.margin = const EdgeInsets.only(bottom: 10),
  });

  final Color stripeColor;
  final Widget child;
  final Color backgroundColor;
  final Color borderColor;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: margin,
      child: Material(
        color: backgroundColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: borderColor),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 4, color: stripeColor),
                Expanded(child: child),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 规则模块底部固定安全操作栏（白底 + 顶分割线 + 单/双按钮）。
class RuleBottomActionBar extends StatelessWidget {
  const RuleBottomActionBar({
    super.key,
    required this.primaryLabel,
    required this.onPrimary,
    this.primaryIcon,
    this.secondaryLabel,
    this.onSecondary,
    this.secondaryIcon,
  });

  final String primaryLabel;
  final VoidCallback? onPrimary;
  final IconData? primaryIcon;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;
  final IconData? secondaryIcon;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: CastingTokens.surface,
        border: Border(top: BorderSide(color: CastingTokens.divider)),
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(14, 10, 14, 12),
        child: Row(
          children: [
            if (secondaryLabel != null) ...[
              Expanded(
                child: SizedBox(
                  height: 40,
                  child: OutlinedButton(
                    onPressed: onSecondary,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: CastingTokens.accent,
                      side: const BorderSide(color: CastingTokens.accentBorder),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (secondaryIcon != null) ...[
                          Icon(secondaryIcon, size: 16),
                          const SizedBox(width: 6),
                        ],
                        Text(secondaryLabel!),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: SizedBox(
                height: 40,
                child: FilledButton(
                  onPressed: onPrimary,
                  style: FilledButton.styleFrom(
                    backgroundColor: CastingTokens.accent,
                    foregroundColor: CastingTokens.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (primaryIcon != null) ...[
                        Icon(primaryIcon, size: 16),
                        const SizedBox(width: 6),
                      ],
                      Text(primaryLabel),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 规则分节标题行（左灰青加粗标题 + 右侧可选辅助文案/操作）。
class RuleSectionHeader extends StatelessWidget {
  const RuleSectionHeader({
    super.key,
    required this.title,
    this.trailing,
    this.onTrailingTap,
    this.titleColor = CastingTokens.textSecondary,
    this.trailingColor = CastingTokens.textMuted,
  });

  final String title;
  final String? trailing;
  final VoidCallback? onTrailingTap;
  final Color titleColor;
  final Color trailingColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: titleColor,
            ),
          ),
          const Spacer(),
          if (trailing != null)
            GestureDetector(
              onTap: onTrailingTap,
              child: Text(
                trailing!,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: onTrailingTap != null
                      ? FontWeight.w600
                      : FontWeight.w400,
                  color: trailingColor,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
