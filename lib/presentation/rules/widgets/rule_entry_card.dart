import 'package:flutter/material.dart';

import '../../casting/casting_tokens.dart';

/// 规则库入口卡片（36×36 浅底圆角方框 + 细线图标 + 右侧计数胶囊）。
class RuleEntryCard extends StatelessWidget {
  const RuleEntryCard({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
    this.countLabel,
    this.accentColor = CastingTokens.accent,
    this.iconBackground = CastingTokens.accentSurface,
    this.iconBorderColor = const Color(0xFFCBE0D5),
    this.badgeBackground = CastingTokens.completeSurface,
    this.badgeBorderColor = CastingTokens.completeBorder,
  });

  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onTap;
  final String? countLabel;
  final Color accentColor;
  final Color iconBackground;
  final Color iconBorderColor;
  final Color badgeBackground;
  final Color badgeBorderColor;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: CastingTokens.surface,
      elevation: 0.5,
      shadowColor: CastingTokens.textPrimary.withValues(alpha: .06),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: CastingTokens.border),
      ),
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: iconBackground,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: iconBorderColor),
                ),
                child: Icon(icon, size: 19, color: accentColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14.5,
                        color: CastingTokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      description,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: CastingTokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (countLabel != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: badgeBackground,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: badgeBorderColor),
                  ),
                  child: Text(
                    countLabel!,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: accentColor,
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 4),
              const Icon(
                Icons.chevron_right_rounded,
                size: 19,
                color: CastingTokens.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
