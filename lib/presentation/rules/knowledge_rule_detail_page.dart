import 'package:flutter/material.dart';

import '../../domain/rules/knowledge/knowledge_rule.dart';
import '../../domain/rules/knowledge/rule_variant.dart';
import '../casting/casting_tokens.dart';
import 'widgets/rule_app_bar.dart';
import 'widgets/rule_ui_components.dart';

class KnowledgeRuleDetailPage extends StatelessWidget {
  const KnowledgeRuleDetailPage({super.key, required this.rule});

  final KnowledgeRule rule;

  @override
  Widget build(BuildContext context) {
    final executionCount = rule.variants.fold(
      0,
      (count, variant) => count + variant.executionRules.length,
    );
    final isTime = rule.tags.contains('时令') ||
        rule.tags.contains('月') ||
        rule.tags.contains('日');
    final stripeColor =
        isTime ? CastingTokens.relationRed : CastingTokens.pillarTeal;

    return Scaffold(
      backgroundColor: CastingTokens.page,
      appBar: const RuleAppBar(
        title: '规则详情',
        subtitle: '系统知识规则 · 只读',
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 20),
        children: [
          RuleLedgerCardShell(
            stripeColor: stripeColor,
            margin: const EdgeInsets.only(bottom: 8),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(13, 10, 13, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        rule.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: CastingTokens.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const RuleSemanticPill(
                        label: '系统规则',
                        textColor: CastingTokens.accent,
                        backgroundColor: CastingTokens.completeSurface,
                        borderColor: CastingTokens.completeBorder,
                      ),
                      for (final tag
                          in rule.tags.where((t) => t != rule.name).take(2)) ...[
                        const SizedBox(width: 5),
                        RuleSemanticPill(
                          label: tag,
                          textColor: CastingTokens.pillarTeal,
                          backgroundColor: CastingTokens.relationBlueSurface,
                          borderColor: CastingTokens.relationBlueBorder,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    rule.summary,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: CastingTokens.textBody,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Divider(height: 1, color: CastingTokens.divider),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: CastingTokens.accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        '当前规则包已启用',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: CastingTokens.accent,
                        ),
                      ),
                      const Spacer(),
                      const Text(
                        '归属：通用六爻标准包',
                        style: TextStyle(
                          fontSize: 10.5,
                          color: CastingTokens.textMuted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
          const RuleSectionHeader(title: '规则概览'),
          Container(
            decoration: BoxDecoration(
              color: CastingTokens.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: CastingTokens.border),
            ),
            child: Column(
              children: [
                IntrinsicHeight(
                  child: Row(
                    children: [
                      Expanded(
                        child: _FactCell(
                          label: '规则变体',
                          value: '${rule.variants.length} 个',
                        ),
                      ),
                      const VerticalDivider(
                        width: 1,
                        color: CastingTokens.divider,
                      ),
                      Expanded(
                        child: _FactCell(
                          label: '版本',
                          value: _versions(rule.variants),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: CastingTokens.divider),
                IntrinsicHeight(
                  child: Row(
                    children: [
                      const Expanded(
                        child: _FactCell(label: '执行范围', value: '六爻'),
                      ),
                      const VerticalDivider(
                        width: 1,
                        color: CastingTokens.divider,
                      ),
                      Expanded(
                        child: _FactCell(
                          label: '执行规则',
                          value: '$executionCount 条实例',
                          valueColor: CastingTokens.accent,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          const RuleSectionHeader(
            title: '规则变体',
            trailing: '展开查看执行实例',
          ),
          ...rule.variants.map((variant) => _VariantSection(variant: variant)),
        ],
      ),
    );
  }

  String _versions(List<RuleVariant> variants) =>
      variants.map((variant) => variant.version).toSet().join('、');
}

class _FactCell extends StatelessWidget {
  const _FactCell({
    required this.label,
    required this.value,
    this.valueColor = CastingTokens.textPrimary,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10.5,
              color: CastingTokens.textMuted,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _VariantSection extends StatelessWidget {
  const _VariantSection({required this.variant});

  final RuleVariant variant;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: CastingTokens.surface,
      elevation: 0.5,
      shadowColor: CastingTokens.textPrimary.withValues(alpha: .06),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: CastingTokens.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          title: Row(
            children: [
              Text(
                variant.name,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: CastingTokens.textPrimary,
                ),
              ),
              const SizedBox(width: 8),
              RuleSemanticPill(
                label: 'v${variant.version}',
                textColor: CastingTokens.accent,
                backgroundColor: CastingTokens.completeSurface,
              ),
            ],
          ),
          subtitle: Text(
            '执行规则 ${variant.executionRules.length} 条',
            style: const TextStyle(
              fontSize: 11,
              color: CastingTokens.textSecondary,
            ),
          ),
          children: [
            const Divider(height: 1, color: CastingTokens.divider),
            const ListTile(
              dense: true,
              title: Text(
                '执行实例（只读）',
                style: TextStyle(
                  fontSize: 11,
                  color: CastingTokens.textMuted,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: variant.executionRules
                    .map(
                      (ref) => Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: CastingTokens.surfaceSoft,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: CastingTokens.border),
                        ),
                        child: Text(
                          ref.displayName,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: CastingTokens.textPrimary,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
