import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../domain/bazi/bazi_custom_rules.dart';
import '../../services/bazi/bazi_custom_rule_store.dart';
import '../../services/rules/rule_package_file_adapter.dart';
import '../casting/casting_tokens.dart';
import '../rules/widgets/rule_app_bar.dart';
import 'bazi_rule_editor_page.dart';

/// 八字自定义规则库页面：支持新增、编辑、启停、JSON 导入/导出。
class BaziCustomRulesPage extends StatefulWidget {
  const BaziCustomRulesPage({super.key});

  @override
  State<BaziCustomRulesPage> createState() => _BaziCustomRulesPageState();
}

class _BaziCustomRulesPageState extends State<BaziCustomRulesPage> {
  List<BaziCustomRule> _rules = const [];
  bool _loading = true;
  String _selectedCategory = '全部';
  String _query = '';
  final _fileAdapter = const RulePackageFileAdapter();

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final list = await BaziCustomRuleStore.loadAll();
    if (!mounted) return;
    setState(() {
      _rules = list;
      _loading = false;
    });
  }

  Future<void> _save(List<BaziCustomRule> next) async {
    await BaziCustomRuleStore.saveAll(next);
    if (!mounted) return;
    setState(() => _rules = next);
  }

  Future<void> _editRule([BaziCustomRule? existing]) async {
    final saved = await Navigator.of(context).push<BaziCustomRule>(
      MaterialPageRoute<BaziCustomRule>(
        builder: (_) => BaziRuleEditorPage(existing: existing),
      ),
    );
    if (saved == null) return;
    final next = existing == null
        ? [saved, ..._rules]
        : [for (final r in _rules) r.id == existing.id ? saved : r];
    await _save(next);
  }

  Future<void> _importExportDialog() async {
    final ctrl = TextEditingController(text: BaziCustomRuleStore.exportJson(_rules));
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('八字规则 JSON 导入 / 导出', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        content: SizedBox(
          width: 340,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: ctrl,
                maxLines: 8,
                style: const TextStyle(fontSize: 11, fontFamily: 'monospace'),
                decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: ctrl.text));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('已复制八字规则 JSON')),
                      );
                    },
                    icon: const Icon(Icons.copy, size: 15),
                    label: const Text('复制'),
                  ),
                  const SizedBox(width: 6),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      final ok = await _fileAdapter.saveJson(
                        ctrl.text,
                        fileName: 'guayan_bazi_rules.json',
                      );
                      if (!mounted) return;
                      messenger.showSnackBar(
                        SnackBar(content: Text(ok ? '已导出八字规则文件' : '已取消导出')),
                      );
                    },
                    icon: const Icon(Icons.save_alt, size: 15),
                    label: const Text('导出文件'),
                  ),
                  const SizedBox(width: 6),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await _fileAdapter.pickJson();
                      if (picked != null) ctrl.text = picked;
                    },
                    icon: const Icon(Icons.folder_open, size: 15),
                    label: const Text('选文件'),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('关闭')),
          FilledButton(
            onPressed: () async {
              try {
                final list = await BaziCustomRuleStore.importJson(ctrl.text);
                if (!mounted) return;
                setState(() => _rules = list);
                if (ctx.mounted) Navigator.pop(ctx);
              } catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('导入失败：$e')),
                );
              }
            },
            child: const Text('导入覆盖'),
          ),
        ],
      ),
    );
  }

  List<BaziCustomRule> get _filteredRules {
    final q = _query.trim().toLowerCase();
    return _rules.where((r) {
      if (_selectedCategory != '全部' && r.category != _selectedCategory) {
        return false;
      }
      if (q.isEmpty) return true;
      return r.name.toLowerCase().contains(q) ||
          r.conditionValue.toLowerCase().contains(q) ||
          r.conclusion.toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final categories = <String>{
      '全部',
      '综合',
      '婚姻',
      '事业',
      '财运',
      '岁运',
      for (final r in _rules) r.category,
    };
    final visible = _filteredRules;
    return Scaffold(
      backgroundColor: CastingTokens.page,
      appBar: RuleAppBar(
        title: '八字自定义规则库',
        subtitle: '共 ${_rules.length} 条 · 命盘自动联动',
        actions: [
          IconButton(
            key: const Key('bazi_import_mingyi_rules'),
            tooltip: '导入明易学业/职业/十神/秒断预设',
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              final presetMap = {for (final p in BaziCustomRuleEngine.mingYiPresetRules) p.id: p};
              final userOwn = [for (final r in _rules) if (!presetMap.containsKey(r.id)) r];
              await _save([...userOwn, ...BaziCustomRuleEngine.mingYiPresetRules]);
              if (!mounted) return;
              messenger.showSnackBar(
                SnackBar(content: Text('已同步 ${BaziCustomRuleEngine.mingYiPresetRules.length} 条明易预设规则')),
              );
            },
            icon: const Icon(Icons.auto_awesome_outlined, size: 20, color: CastingTokens.accent),
          ),
          IconButton(
            tooltip: '导入 / 导出 JSON',
            onPressed: _importExportDialog,
            icon: const Icon(Icons.file_upload_outlined, size: 20, color: CastingTokens.textBody),
          ),
          IconButton(
            key: const Key('bazi_custom_rule_add'),
            tooltip: '新建规则',
            onPressed: () => _editRule(),
            icon: const Icon(Icons.add_rounded, size: 22, color: CastingTokens.accent),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _rules.isEmpty
          ? const Center(child: Text('暂无八字自定义规则，点击右上角 + 新建'))
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
                  child: TextField(
                    key: const Key('bazi_rules_search_field'),
                    onChanged: (v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      hintText: '搜索规则名、条件或断语',
                      prefixIcon: const Icon(Icons.search, size: 18),
                      isDense: true,
                      filled: true,
                      fillColor: CastingTokens.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: CastingTokens.border),
                      ),
                    ),
                  ),
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  child: Row(
                    children: [
                      for (final cat in categories)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            key: Key('bazi_rules_cat_$cat'),
                            label: Text(cat, style: const TextStyle(fontSize: 11.5)),
                            selected: _selectedCategory == cat,
                            onSelected: (_) => setState(() => _selectedCategory = cat),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: visible.isEmpty
                      ? const Center(child: Text('当前筛选下无匹配规则'))
                      : ListView.separated(
              padding: const EdgeInsets.all(14),
              itemCount: visible.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                final r = visible[i];
                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: CastingTokens.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: CastingTokens.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: CastingTokens.accentSurface,
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Text(
                              r.category,
                              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: CastingTokens.accent),
                            ),
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              r.name,
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: CastingTokens.textPrimary),
                            ),
                          ),
                          Switch.adaptive(
                            value: r.enabled,
                            onChanged: (v) => _save([
                              for (final item in _rules)
                                item.id == r.id ? item.copyWith(enabled: v) : item,
                            ]),
                          ),
                        ],
                      ),
                      Text(
                        '条件：${r.conditionType.label} · ${r.conditionValue}',
                        style: const TextStyle(fontSize: 11.5, color: CastingTokens.traditionalGold, fontWeight: FontWeight.w600),
                      ),
                      if (r.conclusion.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(r.conclusion, style: const TextStyle(fontSize: 12, color: CastingTokens.textBody)),
                      ],
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(onPressed: () => _editRule(r), child: const Text('编辑')),
                          TextButton(
                            onPressed: () => _save([
                              for (final item in _rules)
                                if (item.id != r.id) item,
                            ]),
                            child: const Text('删除', style: TextStyle(color: CastingTokens.relationRed)),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
                ),
              ],
            ),
    );
  }
}
