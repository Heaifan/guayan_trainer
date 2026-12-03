import 'package:flutter/material.dart';

import '../../domain/rules/core/rule_definition.dart';
import '../casting/casting_tokens.dart';
import 'presentation/rule_presentation_mapper.dart';
import 'widgets/rule_app_bar.dart';
import 'widgets/rule_dsl_preview.dart';
import 'widgets/rule_ui_components.dart';

class RuleDetailPage extends StatelessWidget {
  const RuleDetailPage({super.key, required this.rule});

  final RuleDefinition rule;

  @override
  Widget build(BuildContext context) {
    final display = RulePresentationMapper.map(rule);
    return Scaffold(
      backgroundColor: CastingTokens.page,
      appBar: const RuleAppBar(
        title: '规则详情',
        subtitle: '中文 DSL · 结构审计',
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
        children: [
          RuleLedgerCardShell(
            stripeColor: CastingTokens.accent,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(13, 13, 13, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    display.title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: CastingTokens.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${display.originLabel} · ${display.categoryLabel} · v${display.version}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: CastingTokens.accent,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    display.ruleId,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: CastingTokens.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          const RuleSectionHeader(title: '规则结构'),
          Container(
            decoration: BoxDecoration(
              color: CastingTokens.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: CastingTokens.border),
            ),
            child: Column(
              children: [
                _StructureRow(title: '规则说明', value: display.description),
                const Divider(height: 1, color: CastingTokens.divider),
                _StructureRow(
                  title: '规则绑定',
                  value: rule.bindings.map((b) => b.name).join('、'),
                  pillColor: CastingTokens.pillarTeal,
                  pillBg: CastingTokens.relationBlueSurface,
                ),
                const Divider(height: 1, color: CastingTokens.divider),
                _StructureRow(
                  title: '规则条件',
                  value: rule.condition.runtimeType.toString(),
                  pillColor: CastingTokens.textPrimary,
                  pillBg: CastingTokens.chipSurface,
                ),
                const Divider(height: 1, color: CastingTokens.divider),
                _StructureRow(
                  title: '规则动作',
                  value: rule.actions.map((a) => a.runtimeType).join('、'),
                  pillColor: CastingTokens.accent,
                  pillBg: CastingTokens.completeSurface,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const RuleSectionHeader(
            title: '规则内容（中文 DSL）',
            trailing: '只读审计',
          ),
          RuleDslPreview(dsl: display.dsl),
        ],
      ),
    );
  }
}

class _StructureRow extends StatelessWidget {
  const _StructureRow({
    required this.title,
    required this.value,
    this.pillColor,
    this.pillBg,
  });

  final String title;
  final String value;
  final Color? pillColor;
  final Color? pillBg;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 74,
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 11.5,
                color: CastingTokens.textMuted,
              ),
            ),
          ),
          Expanded(
            child: pillColor != null && pillBg != null
                ? Align(
                    alignment: Alignment.centerLeft,
                    child: RuleSemanticPill(
                      label: value.isEmpty ? '无' : value,
                      textColor: pillColor!,
                      backgroundColor: pillBg!,
                    ),
                  )
                : Text(
                    value.isEmpty ? '无' : value,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: CastingTokens.textBody,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
