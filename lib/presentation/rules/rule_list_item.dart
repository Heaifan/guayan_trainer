import 'package:flutter/material.dart';

import '../../domain/rules/core/rule_definition.dart';
import '../../domain/rules/core/rule_origin.dart';
import '../casting/casting_tokens.dart';
import 'presentation/rule_presentation_mapper.dart';
import 'widgets/rule_ui_components.dart';

class RuleListItem extends StatelessWidget {
  final RuleDefinition r;
  final ValueChanged<bool> onToggle;
  final VoidCallback onEdit;
  final VoidCallback onCopy;
  final VoidCallback onDelete;

  const RuleListItem({
    super.key,
    required this.r,
    required this.onToggle,
    required this.onEdit,
    required this.onCopy,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isCustom = r.origin == RuleOrigin.CUSTOM;
    final isTag = r.stage.name == 'tag';
    final display = RulePresentationMapper.map(r);
    final dsl = display.dsl.trim();
    final stripeColor =
        isCustom ? CastingTokens.guaNameGold : CastingTokens.accent;

    return RuleLedgerCardShell(
      stripeColor: stripeColor,
      onTap: isCustom ? onEdit : onCopy,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          display.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: CastingTokens.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 7),
                      RuleSemanticPill(
                        label: isCustom ? '自定义' : '系统',
                        textColor: stripeColor,
                        backgroundColor: isCustom
                            ? const Color(0xFFFDF8EE)
                            : CastingTokens.completeSurface,
                        borderColor: isCustom
                            ? const Color(0xFFD9C196)
                            : CastingTokens.completeBorder,
                      ),
                      const SizedBox(width: 5),
                      RuleSemanticPill(
                        label: isTag ? '取象' : '状态',
                        textColor: CastingTokens.pillarTeal,
                        backgroundColor: CastingTokens.relationBlueSurface,
                      ),
                    ],
                  ),
                ),
                Switch(value: r.enabled, onChanged: onToggle),
                PopupMenuButton<String>(
                  icon: const Icon(
                    Icons.more_horiz_rounded,
                    size: 19,
                    color: CastingTokens.textSecondary,
                  ),
                  onSelected: (action) {
                    if (action == 'edit') onEdit();
                    if (action == 'copy') onCopy();
                    if (action == 'delete') onDelete();
                  },
                  itemBuilder: (context) => [
                    if (isCustom)
                      const PopupMenuItem(value: 'edit', child: Text('编辑规则')),
                    const PopupMenuItem(value: 'copy', child: Text('复制为新规则')),
                    if (isCustom)
                      const PopupMenuItem(value: 'delete', child: Text('删除规则')),
                  ],
                ),
              ],
            ),
            if (dsl.isNotEmpty) ...[
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: CastingTokens.surfaceSoft,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: CastingTokens.divider),
                ),
                child: Text(
                  dsl,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    height: 1.45,
                    color: CastingTokens.textBody,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 7),
            Row(
              children: [
                Text(
                  '${display.categoryLabel} · v${display.version}',
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: CastingTokens.textSecondary,
                  ),
                ),
                const Spacer(),
                Text(
                  isCustom ? '点击编辑 ›' : '点击复制 ›',
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: CastingTokens.accent,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
