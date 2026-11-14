import 'package:flutter/material.dart';

import '../../app/navigation/guayan_main_tab_bar.dart';
import '../../app/navigation/main_tabs.dart';
import '../casting/casting_tokens.dart';
import 'rule_center_page_loader.dart';
import 'rule_folder_tree_page.dart';
import 'widgets/rule_entry_card.dart';
import 'widgets/rule_search_bar.dart';
import '../../domain/hexagram_case.dart';
import '../../services/cases/case_repository.dart';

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
  final List<String> _recent = ['旬空', '月破'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CastingTokens.page,
      appBar: AppBar(
        title: const Text('规则库'),
        backgroundColor: CastingTokens.surface,
        foregroundColor: CastingTokens.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: const Border(bottom: BorderSide(color: CastingTokens.divider)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(68),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
            child: RuleSearchBar(
              hintText: '搜索规则、规则包或关键词',
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 18),
        children: [
          RuleEntryCard(
            icon: Icons.settings_rounded,
            title: '系统规则',
            description: '查看内置规则与说明',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => RuleCenterPageLoader(
                  testCase: widget.latestCase,
                  caseRepository: widget.caseRepository,
                ),
              ),
            ),
          ),
          RuleEntryCard(
            icon: Icons.folder_copy_rounded,
            title: '规则包',
            description: '按主题组合规则',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const RuleFolderTreePage()),
            ),
          ),
          RuleEntryCard(
            icon: Icons.add_rounded,
            title: '自定义规则',
            description: '创建与管理个人规则',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const RuleFolderTreePage()),
            ),
          ),
          if (_query.isEmpty) ...[
            const SizedBox(height: 8),
            Text(
              '最近使用',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: CastingTokens.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Card(
              color: CastingTokens.surface,
              elevation: 0.5,
              shadowColor: CastingTokens.textPrimary.withValues(alpha: .08),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: CastingTokens.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (var i = 0; i < _recent.length; i++) ...[
                    _RecentRuleRow(title: _recent[i]),
                    if (i != _recent.length - 1)
                      const Divider(height: 1, indent: 52, endIndent: 12),
                  ],
                ],
              ),
            ),
          ] else
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Text(
                '正在搜索：$_query',
                style: const TextStyle(color: CastingTokens.textSecondary),
              ),
            ),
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
}

class _RecentRuleRow extends StatelessWidget {
  const _RecentRuleRow({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 1),
      leading: const Icon(
        Icons.description_outlined,
        color: CastingTokens.textBody,
      ),
      title: Text(
        title,
        style: const TextStyle(
          color: CastingTokens.textPrimary,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: const Text(
        '系统规则',
        style: TextStyle(color: CastingTokens.textSecondary),
      ),
      trailing: const Icon(Icons.chevron_right, color: CastingTokens.textBody),
    );
  }
}
