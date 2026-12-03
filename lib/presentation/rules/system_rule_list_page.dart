import 'package:flutter/material.dart';

import '../../domain/hexagram_case.dart';
import '../../domain/rules/core/rule_definition.dart';
import '../../domain/rules/editor/custom_rule_service.dart';
import '../../domain/rules/knowledge/knowledge_rule.dart';
import '../../domain/rules/knowledge/system_knowledge_rule_catalog.dart';
import '../../services/cases/case_repository.dart';
import '../casting/casting_tokens.dart';
import 'knowledge_rule_detail_page.dart';
import 'presentation/knowledge_rule_display_model.dart';
import 'presentation/knowledge_rule_presentation_mapper.dart';
import 'rule_center_page.dart';
import 'widgets/rule_app_bar.dart';
import 'widgets/rule_search_bar.dart';
import 'widgets/rule_ui_components.dart';

class SystemRuleListPage extends StatefulWidget {
  const SystemRuleListPage({
    super.key,
    required this.service,
    required this.systemRules,
    this.knowledgeRules,
    this.testCase,
    this.caseRepository,
  });

  final CustomRuleService service;
  final List<RuleDefinition> systemRules;
  final List<KnowledgeRule>? knowledgeRules;
  final HexagramCase? testCase;
  final CaseRepository? caseRepository;

  @override
  State<SystemRuleListPage> createState() => _SystemRuleListPageState();
}

class _SystemRuleListPageState extends State<SystemRuleListPage> {
  String _query = '';
  String _selectedFilter = '全部';

  List<KnowledgeRuleDisplayModel> get _allModels =>
      KnowledgeRulePresentationMapper.mapAll(
        widget.knowledgeRules ?? SystemKnowledgeRuleCatalog.rules,
      );

  List<KnowledgeRuleDisplayModel> get _models {
    final searched = KnowledgeRulePresentationMapper.search(
      _allModels,
      _query,
    );
    if (_selectedFilter == '全部') return searched;
    return searched.where((m) => _matchesFilter(m, _selectedFilter)).toList();
  }

  bool _matchesFilter(KnowledgeRuleDisplayModel model, String filter) {
    final tags = model.rule.tags;
    return switch (filter) {
      '状态' => tags.contains('状态') || tags.contains('空库') || tags.contains('墓库'),
      '时令' => tags.contains('时令') || tags.contains('月') || tags.contains('日'),
      '生克冲合' =>
        tags.contains('生克') ||
            tags.contains('六冲') ||
            tags.contains('三合') ||
            tags.contains('刑害') ||
            tags.contains('回头生'),
      '动变飞伏' =>
        tags.contains('动变') || tags.contains('飞伏') || tags.contains('伏吟'),
      _ => true,
    };
  }

  Map<String, List<KnowledgeRuleDisplayModel>> get _groups {
    final groups = <String, List<KnowledgeRuleDisplayModel>>{};
    for (final model in _models) {
      for (final variantName in model.variantNames) {
        groups.putIfAbsent(variantName, () => []).add(model);
      }
    }
    return groups;
  }

  @override
  Widget build(BuildContext context) {
    final all = _allModels;
    final stateCount = all.where((m) => _matchesFilter(m, '状态')).length;
    final timeCount = all.where((m) => _matchesFilter(m, '时令')).length;
    final relCount = all.where((m) => _matchesFilter(m, '生克冲合')).length;
    final dynCount = all.where((m) => _matchesFilter(m, '动变飞伏')).length;

    return Scaffold(
      backgroundColor: CastingTokens.page,
      appBar: RuleAppBar(
        title: '系统规则',
        subtitle: '内置知识目录 · 共 ${all.length} 条',
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: Center(
              child: InkWell(
                borderRadius: BorderRadius.circular(13),
                onTap: _openCustomRules,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: CastingTokens.accentSurface,
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: CastingTokens.accentBorder),
                  ),
                  child: const Text(
                    '自定义规则',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: CastingTokens.accent,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
        children: [
          RuleSearchBar(
            hintText: '搜索规则名称、变体或 ID',
            onChanged: (value) => setState(() => _query = value),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FilterPill(
                  label: '全部 ${all.length}',
                  selected: _selectedFilter == '全部',
                  onTap: () => setState(() => _selectedFilter = '全部'),
                ),
                const SizedBox(width: 8),
                _FilterPill(
                  label: '状态 $stateCount',
                  selected: _selectedFilter == '状态',
                  onTap: () => setState(() => _selectedFilter = '状态'),
                ),
                const SizedBox(width: 8),
                _FilterPill(
                  label: '时令 $timeCount',
                  selected: _selectedFilter == '时令',
                  onTap: () => setState(() => _selectedFilter = '时令'),
                ),
                const SizedBox(width: 8),
                _FilterPill(
                  label: '生克冲合 $relCount',
                  selected: _selectedFilter == '生克冲合',
                  onTap: () => setState(() => _selectedFilter = '生克冲合'),
                ),
                const SizedBox(width: 8),
                _FilterPill(
                  label: '动变飞伏 $dynCount',
                  selected: _selectedFilter == '动变飞伏',
                  onTap: () => setState(() => _selectedFilter = '动变飞伏'),
                ),
                const SizedBox(width: 8),
                _CustomShortcutPill(onTap: _openCustomRules),
              ],
            ),
          ),
          const SizedBox(height: 12),
          RuleSectionHeader(
            title: '共 ${_models.length} 个知识规则',
            trailing: '基于真实知识规则目录',
          ),
          ..._groups.entries.expand(
            (entry) => [
              _VariantHeading(
                name: entry.key,
                count: entry.value.length,
              ),
              ...entry.value.map(
                (model) => _KnowledgeRuleCard(
                  model: model,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => KnowledgeRuleDetailPage(rule: model.rule),
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (_models.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 32),
              decoration: BoxDecoration(
                color: CastingTokens.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: CastingTokens.border),
              ),
              child: const Center(
                child: Text(
                  '没有匹配的知识规则',
                  style: TextStyle(color: CastingTokens.textSecondary),
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _openCustomRules() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RuleCenterPage(
          service: widget.service,
          systemRules: widget.systemRules,
          testCase: widget.testCase,
          caseRepository: widget.caseRepository,
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 28,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? CastingTokens.accent : CastingTokens.surface,
          borderRadius: BorderRadius.circular(14),
          border: selected ? null : Border.all(color: CastingTokens.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            color: selected ? CastingTokens.surface : CastingTokens.textBody,
          ),
        ),
      ),
    );
  }
}

class _CustomShortcutPill extends StatelessWidget {
  const _CustomShortcutPill({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 28,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0xFFFDF8EE),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFD9C196)),
        ),
        child: const Text(
          '自定义 ›',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: CastingTokens.guaNameGold,
          ),
        ),
      ),
    );
  }
}

class _VariantHeading extends StatelessWidget {
  const _VariantHeading({required this.name, required this.count});

  final String name;
  final int count;

  @override
  Widget build(BuildContext context) {
    final isExam = name.contains('考试');
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 8),
      child: Row(
        children: [
          Text(
            name,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: isExam ? CastingTokens.guaNameGold : CastingTokens.accent,
            ),
          ),
          const Spacer(),
          Text(
            '$count 条知识规则',
            style: const TextStyle(
              fontSize: 10.5,
              color: CastingTokens.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _KnowledgeRuleCard extends StatelessWidget {
  const _KnowledgeRuleCard({required this.model, required this.onTap});

  final KnowledgeRuleDisplayModel model;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tags = model.rule.tags;
    final isTime = tags.contains('时令') || tags.contains('月') || tags.contains('日');
    final isExam = tags.contains('考试');
    final stripeColor = isTime
        ? CastingTokens.relationRed
        : isExam
            ? CastingTokens.guaNameGold
            : CastingTokens.pillarTeal;
    final badgeLabel = isTime
        ? '时令'
        : isExam
            ? '组合规则'
            : '状态';
    final badgeBg = isTime
        ? CastingTokens.relationRedSurface
        : isExam
            ? const Color(0xFFFDF8EE)
            : CastingTokens.relationBlueSurface;
    final secondaryTag = tags.length > 1 ? tags[1] : null;

    return RuleLedgerCardShell(
      stripeColor: stripeColor,
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  model.name,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: CastingTokens.textPrimary,
                  ),
                ),
                const SizedBox(width: 7),
                RuleSemanticPill(
                  label: badgeLabel,
                  textColor: stripeColor,
                  backgroundColor: badgeBg,
                ),
                if (secondaryTag != null) ...[
                  const SizedBox(width: 5),
                  RuleSemanticPill(
                    label: secondaryTag,
                    textColor: CastingTokens.textSecondary,
                    backgroundColor: CastingTokens.chipSurface,
                    borderColor: CastingTokens.border,
                  ),
                ],
                const Spacer(),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: CastingTokens.textSecondary,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              model.rule.summary,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                color: CastingTokens.textBody,
              ),
            ),
            const SizedBox(height: 8),
            const Divider(height: 1, color: CastingTokens.divider),
            const SizedBox(height: 7),
            Row(
              children: [
                Text(
                  '${model.variantNames.join('、')} · 执行规则 ${model.executionRuleCount} 条',
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: CastingTokens.textSecondary,
                  ),
                ),
                const Spacer(),
                const Text(
                  '口径详情 ›',
                  style: TextStyle(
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
