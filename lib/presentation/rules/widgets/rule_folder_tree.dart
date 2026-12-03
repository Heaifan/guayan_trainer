import 'package:flutter/material.dart';

import '../../../domain/rules/core/rule_definition.dart';
import '../../../domain/rules/library/rule_folder.dart';
import '../../../domain/rules/library/rule_library_index.dart';
import '../../casting/casting_tokens.dart';
import '../presentation/rule_presentation_mapper.dart';
import 'rule_ui_components.dart';

class RuleFolderTree extends StatelessWidget {
  const RuleFolderTree({
    super.key,
    required this.index,
    required this.rules,
    required this.onFolderToggle,
    required this.onRuleToggle,
    this.onFolderAction,
    this.onFolderExpanded,
    this.onRuleAction,
    this.onRuleTap,
  });

  final RuleLibraryIndex index;
  final List<RuleDefinition> rules;
  final void Function(String folderId, bool enabled) onFolderToggle;
  final void Function(RuleDefinition rule, bool enabled) onRuleToggle;
  final void Function(RuleFolder folder, String action)? onFolderAction;
  final void Function(String folderId, bool expanded)? onFolderExpanded;
  final void Function(RuleDefinition rule, String action)? onRuleAction;
  final void Function(RuleDefinition rule)? onRuleTap;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
    children: _children(null, 0),
  );

  List<Widget> _children(String? parentId, int depth, [Set<String>? path]) {
    final currentPath = {...?path};
    return [
      for (final folder in index.folders.where(
        (item) => item.parentFolderId == parentId,
      ))
        if (!currentPath.contains(folder.folderId))
          _folder(folder, depth, currentPath),
    ];
  }

  Widget _folder(RuleFolder folder, int depth, Set<String> path) {
    final nextPath = {...path, folder.folderId};
    final expanded = index.expandedFolderIds.contains(folder.folderId);
    final children = _children(folder.folderId, depth + 1, nextPath);
    final folderRules = rules.where(
      (rule) =>
          !rule.provenance.startsWith('branch_of:') &&
          index.ruleFolderIds[rule.ruleId.id] == folder.folderId,
    );
    final isImportedFolder = folder.name.contains('导入');
    final stripeColor = folder.isUncategorized
        ? CastingTokens.borderActive
        : isImportedFolder
            ? CastingTokens.pillarTeal
            : CastingTokens.guaNameGold;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(depth * 16.0, 4, 0, 4),
          child: RuleLedgerCardShell(
            stripeColor: stripeColor,
            margin: EdgeInsets.zero,
            child: ListTile(
              dense: true,
              contentPadding: const EdgeInsets.only(left: 10, right: 4),
              leading: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: folder.isUncategorized
                      ? CastingTokens.surfaceSoft
                      : isImportedFolder
                          ? CastingTokens.relationBlueSurface
                          : const Color(0xFFFDF8EE),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: folder.isUncategorized
                        ? CastingTokens.border
                        : isImportedFolder
                            ? const Color(0xFFCFDCE6)
                            : const Color(0xFFE6D5B5),
                  ),
                ),
                child: Icon(
                  expanded
                      ? Icons.keyboard_arrow_down_rounded
                      : Icons.chevron_right_rounded,
                  size: 18,
                  color: stripeColor,
                ),
              ),
              title: Text(
                folder.name,
                style: const TextStyle(
                  fontSize: 14,
                  color: CastingTokens.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                '${index.recursiveRuleCount(folder.folderId)} 条规则',
                style: const TextStyle(
                  fontSize: 11,
                  color: CastingTokens.textSecondary,
                ),
              ),
              onTap: onFolderExpanded == null
                  ? null
                  : () => onFolderExpanded!(folder.folderId, !expanded),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Switch(
                    value: folder.enabled,
                    onChanged: (value) =>
                        onFolderToggle(folder.folderId, value),
                  ),
                  if (onFolderAction != null)
                    PopupMenuButton<String>(
                      icon: const Icon(
                        Icons.more_horiz_rounded,
                        size: 19,
                        color: CastingTokens.textSecondary,
                      ),
                      onSelected: (action) => onFolderAction!(folder, action),
                      itemBuilder: (context) => const [
                        PopupMenuItem(value: 'new_rule', child: Text('在此新建规则')),
                        PopupMenuItem(value: 'child', child: Text('新建子文件夹')),
                        PopupMenuItem(value: 'rename', child: Text('重命名')),
                        PopupMenuItem(value: 'import', child: Text('导入 JSON')),
                        PopupMenuItem(value: 'move', child: Text('移动')),
                        PopupMenuItem(value: 'delete', child: Text('删除')),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
        if (expanded) ...folderRules.map((rule) => _rule(rule, depth + 1)),
        if (expanded) ...children,
      ],
    );
  }

  Widget _rule(RuleDefinition rule, int depth) {
    final isTag = rule.stage.name == 'tag';
    final siblings = rules
        .where((r) => r.provenance == 'branch_of:${rule.ruleId.id}')
        .toList();
    final dsl = [
      RulePresentationMapper.map(rule).dsl.trim(),
      for (final s in siblings) RulePresentationMapper.map(s).dsl.trim(),
    ].where((text) => text.isNotEmpty).join('\n');
    return Padding(
      padding: EdgeInsets.fromLTRB(depth * 16.0, 2, 0, 5),
      child: Material(
        color: CastingTokens.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: CastingTokens.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          onTap: onRuleTap == null ? null : () => onRuleTap!(rule),
          contentPadding: const EdgeInsets.fromLTRB(12, 6, 4, 8),
          dense: true,
          title: Row(
            children: [
              Flexible(
                child: Text(
                  rule.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: CastingTokens.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              RuleSemanticPill(
                label: isTag ? '取象' : '状态',
                textColor:
                    isTag ? CastingTokens.accent : CastingTokens.pillarTeal,
                backgroundColor: isTag
                    ? CastingTokens.completeSurface
                    : CastingTokens.relationBlueSurface,
                fontSize: 9.5,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
              ),
            ],
          ),
          subtitle: dsl.isEmpty
              ? null
              : Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: CastingTokens.surfaceSoft,
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(color: CastingTokens.divider),
                    ),
                    child: Text(
                      dsl,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        height: 1.45,
                        color: CastingTokens.textBody,
                      ),
                    ),
                  ),
                ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Switch(
                value: rule.enabled,
                onChanged: (value) => onRuleToggle(rule, value),
              ),
              if (onRuleAction != null)
                PopupMenuButton<String>(
                  icon: const Icon(
                    Icons.more_horiz_rounded,
                    size: 19,
                    color: CastingTokens.textSecondary,
                  ),
                  onSelected: (action) => onRuleAction!(rule, action),
                  itemBuilder: (context) => const [
                    PopupMenuItem(value: 'edit', child: Text('编辑规则')),
                    PopupMenuItem(value: 'copy', child: Text('复制规则')),
                    PopupMenuItem(value: 'move', child: Text('移动到文件夹')),
                    PopupMenuItem(value: 'delete', child: Text('删除规则')),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
