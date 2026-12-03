import 'package:flutter/material.dart';

import '../../app/navigation/guayan_main_tab_bar.dart';
import '../../app/navigation/main_tabs.dart';
import '../../domain/hexagram_case.dart';
import '../../domain/rules/knowledge/knowledge_rule.dart';
import '../../domain/rules/knowledge/system_knowledge_rule_catalog.dart';
import '../../services/cases/case_repository.dart';
import '../casting/casting_tokens.dart';
import 'knowledge_rule_detail_page.dart';
import 'presentation/knowledge_rule_presentation_mapper.dart';
import 'rule_center_page_loader.dart';
import 'rule_folder_tree_page.dart';
import 'rule_package_page.dart';
import 'widgets/rule_app_bar.dart';
import 'widgets/rule_entry_card.dart';
import 'widgets/rule_search_bar.dart';
import 'widgets/rule_ui_components.dart';

class RuleLibraryPage extends StatefulWidget {
  const RuleLibraryPage({
    super.key,
    this.latestCase,
    this.caseRepository,
    this.selectedTabIndex = 0,
    this.onSelectTab,
  });

  final HexagramCase? latestCase;
  final CaseRepository? caseRepository;
  final int selectedTabIndex;
  final ValueChanged<int>? onSelectTab;

  @override
  State<RuleLibraryPage> createState() => _RuleLibraryPageState();
}

class _RuleLibraryPageState extends State<RuleLibraryPage> {
  String _query = '';
  final List<String> _recent = const ['旬空', '月破', '三合局'];

  List<KnowledgeRule> get _allSystemRules => SystemKnowledgeRuleCatalog.rules;

  @override
  Widget build(BuildContext context) {
    final searchResults = _query.trim().isEmpty
        ? const []
        : KnowledgeRulePresentationMapper.search(
            KnowledgeRulePresentationMapper.mapAll(_allSystemRules),
            _query.trim(),
          );

    return Scaffold(
      backgroundColor: CastingTokens.page,
      appBar: RuleAppBar(
        title: '规则库',
        subtitle: '规则管理 · 规则包',
        actions: [
          IconButton(
            tooltip: '导入 JSON 规则包',
            onPressed: _openPackages,
            icon: const Icon(
              Icons.file_upload_outlined,
              size: 20,
              color: CastingTokens.textBody,
            ),
          ),
          IconButton(
            tooltip: '自定义规则',
            onPressed: _openCustomRules,
            icon: const Icon(
              Icons.add_rounded,
              size: 22,
              color: CastingTokens.accent,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
        children: [
          RuleSearchBar(
            hintText: '搜索规则、规则包或关键词',
            trailingBadge: '全部范围',
            onChanged: (value) => setState(() => _query = value),
          ),
          const SizedBox(height: 12),
          if (_query.trim().isNotEmpty) ...[
            RuleSectionHeader(
              title: '搜索结果',
              trailing: '共 ${searchResults.length} 条',
            ),
            if (searchResults.isEmpty)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 28),
                decoration: BoxDecoration(
                  color: CastingTokens.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: CastingTokens.border),
                ),
                child: const Center(
                  child: Text(
                    '未找到匹配的规则',
                    style: TextStyle(color: CastingTokens.textSecondary),
                  ),
                ),
              )
            else
              for (final model in searchResults)
                RuleLedgerCardShell(
                  stripeColor: _stripeFor(model.rule),
                  onTap: () => _openKnowledgeRule(model.rule),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                model.name,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: CastingTokens.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                model.rule.summary,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: CastingTokens.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 19,
                          color: CastingTokens.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
          ] else ...[
            _ActivePackCard(
              systemCount: _allSystemRules.length,
              onTap: _openPackages,
            ),
            const SizedBox(height: 4),
            const RuleSectionHeader(
              title: '规则分类',
              trailing: '按来源与主题管理',
            ),
            RuleEntryCard(
              icon: Icons.article_outlined,
              title: '系统规则',
              description: '查看内置判法、口径与执行规则',
              countLabel: '${_allSystemRules.length} 条',
              onTap: _openSystemRules,
            ),
            RuleEntryCard(
              icon: Icons.layers_outlined,
              title: '规则包',
              description: '按问事主题组合规则，支持 JSON 导入',
              accentColor: CastingTokens.pillarTeal,
              iconBackground: CastingTokens.relationBlueSurface,
              iconBorderColor: const Color(0xFFCFDCE6),
              badgeBackground: CastingTokens.relationBlueSurface,
              badgeBorderColor: CastingTokens.relationBlueBorder,
              onTap: _openPackages,
            ),
            RuleEntryCard(
              icon: Icons.edit_note_rounded,
              title: '自定义规则',
              description: '编写、测试与按文件夹管理个人规则',
              accentColor: CastingTokens.guaNameGold,
              iconBackground: const Color(0xFFFDF8EE),
              iconBorderColor: const Color(0xFFE6D5B5),
              badgeBackground: const Color(0xFFFDF8EE),
              badgeBorderColor: const Color(0xFFD9C196),
              onTap: _openCustomRules,
            ),
            const SizedBox(height: 6),
            RuleSectionHeader(
              title: '最近使用',
              trailing: '全部规则 ›',
              trailingColor: CastingTokens.accent,
              onTrailingTap: _openSystemRules,
            ),
            Card(
              color: CastingTokens.surface,
              elevation: 0.5,
              shadowColor: CastingTokens.textPrimary.withValues(alpha: .06),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: CastingTokens.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (var i = 0; i < _recent.length; i++) ...[
                    _RecentRuleRow(
                      title: _recent[i],
                      rule: _findRuleByName(_recent[i]),
                      onTap: () {
                        final rule = _findRuleByName(_recent[i]);
                        if (rule != null) {
                          _openKnowledgeRule(rule);
                        } else {
                          _openSystemRules();
                        }
                      },
                    ),
                    if (i != _recent.length - 1)
                      const Divider(
                        height: 1,
                        indent: 14,
                        endIndent: 12,
                        color: CastingTokens.divider,
                      ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 42,
                    child: OutlinedButton(
                      onPressed: _openPackages,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: CastingTokens.accent,
                        backgroundColor: CastingTokens.surface,
                        side: const BorderSide(
                          color: CastingTokens.accentBorder,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text('导入 JSON 规则包'),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 42,
                    child: FilledButton(
                      onPressed: _openCustomRules,
                      style: FilledButton.styleFrom(
                        backgroundColor: CastingTokens.accent,
                        foregroundColor: CastingTokens.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text('+ 新建自定义规则'),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
      bottomNavigationBar: widget.onSelectTab == null
          ? null
          : GuayanMainTabBar(
              tabs: mainTabs,
              selectedIndex: widget.selectedTabIndex,
              onSelect: widget.onSelectTab!,
            ),
    );
  }

  KnowledgeRule? _findRuleByName(String name) {
    for (final rule in _allSystemRules) {
      if (rule.name == name) return rule;
    }
    return null;
  }

  Color _stripeFor(KnowledgeRule rule) {
    if (rule.tags.contains('月') || rule.tags.contains('日')) {
      return CastingTokens.relationRed;
    }
    if (rule.tags.contains('考试')) return CastingTokens.guaNameGold;
    return CastingTokens.pillarTeal;
  }

  void _openSystemRules() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RuleCenterPageLoader(
          testCase: widget.latestCase,
          caseRepository: widget.caseRepository,
        ),
      ),
    );
  }

  void _openPackages() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const RulePackagePage()),
    );
  }

  void _openCustomRules() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const RuleFolderTreePage()),
    );
  }

  void _openKnowledgeRule(KnowledgeRule rule) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => KnowledgeRuleDetailPage(rule: rule)),
    );
  }
}

class _ActivePackCard extends StatelessWidget {
  const _ActivePackCard({required this.systemCount, required this.onTap});

  final int systemCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return RuleLedgerCardShell(
      stripeColor: CastingTokens.accent,
      borderColor: CastingTokens.completeBorder,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
        child: Column(
          children: [
            Row(
              children: [
                const RuleSemanticPill(
                  label: '当前生效',
                  textColor: CastingTokens.accent,
                  backgroundColor: CastingTokens.accentSurface,
                  borderColor: CastingTokens.accentBorder,
                ),
                const SizedBox(width: 8),
                const Text(
                  '通用六爻标准包',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: CastingTokens.textPrimary,
                  ),
                ),
                const SizedBox(width: 6),
                const Text(
                  'v1.0',
                  style: TextStyle(
                    fontSize: 11,
                    color: CastingTokens.textSecondary,
                  ),
                ),
                const Spacer(),
                const Text(
                  '切换',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: CastingTokens.accent,
                  ),
                ),
                const SizedBox(width: 2),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 16,
                  color: CastingTokens.textSecondary,
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Divider(height: 1, color: CastingTokens.divider),
            const SizedBox(height: 9),
            Row(
              children: [
                _MetricDot(
                  color: CastingTokens.accent,
                  label: '内置口径',
                  value: '$systemCount 条',
                ),
                const SizedBox(width: 14),
                const _MetricDot(
                  color: CastingTokens.pillarTeal,
                  label: '主题包',
                  value: '标准',
                ),
                const Spacer(),
                const Text(
                  '排卦/审卦同步生效',
                  style: TextStyle(
                    fontSize: 10,
                    color: CastingTokens.textMuted,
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

class _MetricDot extends StatelessWidget {
  const _MetricDot({
    required this.color,
    required this.label,
    required this.value,
  });

  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: CastingTokens.textSecondary,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: CastingTokens.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _RecentRuleRow extends StatelessWidget {
  const _RecentRuleRow({
    required this.title,
    required this.rule,
    required this.onTap,
  });

  final String title;
  final KnowledgeRule? rule;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isCalendar =
        rule?.tags.any((t) => t == '月' || t == '日' || t == '时令') ?? false;
    final isExam = rule?.tags.contains('考试') ?? false;
    final stripeColor = isCalendar
        ? CastingTokens.relationRed
        : isExam
            ? CastingTokens.guaNameGold
            : CastingTokens.pillarTeal;
    final tagLabel = isCalendar
        ? '时令'
        : isExam
            ? '组合'
            : '状态';
    final tagBg = isCalendar
        ? CastingTokens.relationRedSurface
        : isExam
            ? const Color(0xFFFDF8EE)
            : CastingTokens.relationBlueSurface;

    return InkWell(
      onTap: onTap,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 3.5, color: stripeColor),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                title,
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: CastingTokens.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 6),
                              RuleSemanticPill(
                                label: tagLabel,
                                textColor: stripeColor,
                                backgroundColor: tagBg,
                              ),
                              const SizedBox(width: 4),
                              const RuleSemanticPill(
                                label: '系统',
                                textColor: CastingTokens.accent,
                                backgroundColor: CastingTokens.completeSurface,
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            rule?.summary ?? '系统规则 · 通用判法',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              color: CastingTokens.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: CastingTokens.accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Text(
                      '启用',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: CastingTokens.accent,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: CastingTokens.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
