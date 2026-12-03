import 'package:flutter/material.dart';

import '../../domain/hexagram_case.dart';
import '../../domain/rules/core/rule_definition.dart';
import '../../domain/rules/core/rule_origin.dart';
import '../../domain/rules/editor/custom_rule_service.dart';
import '../../domain/rules/editor/rule_editor_draft.dart';
import '../../services/cases/case_repository.dart';
import '../casting/casting_tokens.dart';
import 'rule_editor_page.dart';
import 'rule_list_item.dart';
import 'widgets/rule_app_bar.dart';
import 'widgets/rule_ui_components.dart';

class RuleCenterPage extends StatefulWidget {
  final CustomRuleService service;
  final List<RuleDefinition> systemRules;
  final HexagramCase? testCase;
  final CaseRepository? caseRepository;
  const RuleCenterPage({
    super.key,
    required this.service,
    required this.systemRules,
    this.testCase,
    this.caseRepository,
  });
  @override
  State<RuleCenterPage> createState() => _State();
}

class _State extends State<RuleCenterPage> {
  late List<RuleDefinition> _merged;
  @override
  void initState() {
    super.initState();
    _refresh();
  }

  void _refresh() => setState(() => _merged = widget.service.store.getAll());

  Future<void> _toggleEnable(RuleDefinition r, bool val) async {
    if (r.origin == RuleOrigin.SYSTEM) {
      await widget.service.governance.setSystemRuleEnabled(r.ruleId, val);
    } else {
      final updated = RuleEditorDraft.fromDefinition(r)..enabled = val;
      await widget.service.store.addOrUpdate(updated.toDefinition());
    }
    _refresh();
  }

  void _edit(RuleDefinition? r, bool isCopy) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RuleEditorPage(
          service: widget.service,
          initialRule: r,
          isCopy: isCopy,
          testCase: widget.testCase,
          caseRepository: widget.caseRepository,
        ),
      ),
    ).then((_) => _refresh());
  }

  Future<void> _delete(RuleDefinition r) async {
    final conf = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('删除“${r.title}”？'),
        content: const Text('删除后无法恢复，确定要删除这条自定义规则吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (conf == true) {
      await widget.service.store.delete(r.ruleId);
      _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CastingTokens.page,
      appBar: RuleAppBar(
        title: '自定义规则',
        subtitle: '个人规则 · 表达式预览',
        actions: [
          IconButton(
            onPressed: () => _edit(null, false),
            tooltip: '新建规则',
            icon: const Icon(
              Icons.add_rounded,
              size: 22,
              color: CastingTokens.accent,
            ),
          ),
        ],
      ),
      body: _merged.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFDF8EE),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFE6D5B5)),
                      ),
                      child: const Icon(
                        Icons.edit_note_rounded,
                        size: 28,
                        color: CastingTokens.guaNameGold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      '还没有自定义规则',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: CastingTokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      '点击下方按钮创建个人断卦规则',
                      style: TextStyle(
                        fontSize: 12,
                        color: CastingTokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
              itemCount: _merged.length,
              itemBuilder: (c, i) => RuleListItem(
                r: _merged[i],
                onToggle: (v) => _toggleEnable(_merged[i], v),
                onEdit: () => _edit(_merged[i], false),
                onCopy: () => _edit(_merged[i], true),
                onDelete: () => _delete(_merged[i]),
              ),
            ),
      bottomNavigationBar: RuleBottomActionBar(
        primaryLabel: '+ 新建自定义规则',
        onPrimary: () => _edit(null, false),
      ),
    );
  }
}
