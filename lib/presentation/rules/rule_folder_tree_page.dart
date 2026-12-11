import 'dart:convert';

import 'package:flutter/material.dart';

import '../../domain/rules/core/rule_definition.dart';
import '../../domain/rules/corpus/common_rule_corpus.dart';
import '../../domain/rules/editor/custom_rule_service.dart';
import '../../domain/rules/editor/custom_rule_store.dart';
import '../../domain/rules/editor/user_governance_state.dart';
import '../../domain/rules/library/rule_folder.dart';
import '../../domain/rules/library/rule_library_service.dart';
import '../../domain/rules/library/rule_library_store.dart';
import '../../domain/rules/packages/global_rule_pack_registry.dart';
import '../../domain/rules/packages/portable_rule_package.dart';
import '../../domain/rules/packages/rule_package_importer.dart';
import '../../domain/rules/packages/rule_package_store.dart';
import '../../domain/rules/natural_rules/natural_rule.dart';
import '../../domain/rules/natural_rules/natural_rule_bundle_codec.dart';
import '../../domain/rules/natural_rules/natural_rule_store.dart';
import '../../domain/rules/natural_rules/natural_reference_validation.dart';
import '../../domain/rules/natural_rules/natural_editor_draft.dart';
import '../../domain/rules/natural_rules/legacy_rule_migration.dart';
import '../../domain/rules/natural_rules/legacy_rule_migration_runner.dart';
import '../../domain/hexagram_case.dart';
import '../../services/rules/natural_preset_seeder.dart';
import '../../services/rules/rule_package_file_adapter.dart';
import '../casting/casting_tokens.dart';
import 'rule_detail_page.dart';
import 'rule_editor_page.dart';
import 'natural_rule_editor_page.dart';
import 'widgets/rule_app_bar.dart';
import 'widgets/rule_folder_tree.dart';
import 'widgets/rule_search_bar.dart';
import 'widgets/rule_ui_components.dart';

class RuleFolderTreePage extends StatefulWidget {
  const RuleFolderTreePage({
    super.key,
    this.fileAdapter = const RulePackageFileAdapter(),
    this.testCase,
  });

  final RulePackageFileAdapter fileAdapter;
  final HexagramCase? testCase;

  @override
  State<RuleFolderTreePage> createState() => _RuleFolderTreePageState();
}

class _RuleFolderTreePageState extends State<RuleFolderTreePage> {
  late final CustomRuleStore _customStore;
  final NaturalRuleStore _naturalStore = NaturalRuleStore();
  late final CustomRuleService _customService;
  late final GlobalRulePackRegistry _registry;
  late final RuleLibraryService _library;
  late final RulePackageImporter _importer;
  RuleLibraryService? _loaded;
  List<RuleDefinition> _rules = [];
  List<NaturalRule> _naturalRules = [];
  String _query = '';
  String _filter = '全部';

  @override
  void initState() {
    super.initState();
    _customStore = CustomRuleStore();
    _customService = CustomRuleService(_customStore, UserGovernanceState());
    _registry = GlobalRulePackRegistry(RulePackageStore());
    _library = RuleLibraryService(RuleLibraryStore());
    _importer = RulePackageImporter(
      store: _registry.store,
      registry: _registry,
      existingRules: CommonRuleCorpus.v1(),
      systemRuleIds: CommonRuleCorpus.v1().map((rule) => rule.ruleId),
      libraryService: _library,
    );
    _load();
  }

  Future<void> _load() async {
    await _customService.load();
    await _naturalStore.load();
    await _registry.load();
    await _library.load();
    await NaturalPresetSeeder.seedAll(
      store: _naturalStore,
      library: _library,
    );
    final packageRules = [
      for (final item in _registry.installedPacks) ...item.package.rules,
    ];
    await _library.ensureMigrated([
      ..._customStore.getAll(),
      ...packageRules,
    ], additionalRuleIds: _naturalStore.rules.map((rule) => rule.id));
    if (!mounted) return;
    setState(() {
      _loaded = _library;
      _rules = [..._customStore.getAll(), ...packageRules];
      _naturalRules = _naturalStore.rules;
    });
  }

  List<RuleDefinition> get _filteredRules {
    return _rules.where((rule) {
      if (_filter == '已启用' && !rule.enabled) return false;
      if (_filter == '个人编写' &&
          !_customStore.getAll().any((c) => c.ruleId == rule.ruleId)) {
        return false;
      }
      if (_filter == '导入规则' &&
          _customStore.getAll().any((c) => c.ruleId == rule.ruleId)) {
        return false;
      }
      if (_query.trim().isNotEmpty) {
        final q = _query.trim().toLowerCase();
        return rule.title.toLowerCase().contains(q) ||
            rule.description.toLowerCase().contains(q);
      }
      return true;
    }).toList();
  }

  Future<void> _toggleFolder(String id, bool enabled) async {
    await _library.setFolderEnabled(id, enabled);
    await _load();
  }

  Future<void> _toggleExpanded(String id, bool expanded) async {
    await _library.setExpanded(id, expanded);
    await _load();
  }

  Future<void> _toggleRule(RuleDefinition rule, bool enabled) async {
    if (_customStore.getAll().any((item) => item.ruleId == rule.ruleId)) {
      await _customService.setEnabled(rule, enabled);
      for (final sibling in _customStore.getAll().where(
        (item) => item.provenance == 'branch_of:${rule.ruleId.id}',
      )) {
        await _customService.setEnabled(sibling, enabled);
      }
    } else {
      final pack = _registry.installedPacks.where(
        (item) => item.package.rules.any(
          (candidate) => candidate.ruleId == rule.ruleId,
        ),
      );
      if (pack.isNotEmpty) {
        await _registry.setEnabled(pack.first.package.packId, enabled);
      }
    }
    await _load();
  }

  Future<void> _createFolder({String? parentFolderId}) async {
    final name = await _textDialog('新建文件夹');
    if (name != null && name.trim().isNotEmpty) {
      await _library.createFolder(name.trim(), parentFolderId: parentFolderId);
      if (parentFolderId != null) {
        await _library.setExpanded(parentFolderId, true);
      }
      await _load();
    }
  }

  Future<void> _createRule({String? targetFolderId}) async {
    final savedId = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => NaturalRuleEditorPage(
          store: _naturalStore,
          testCase: widget.testCase,
        ),
      ),
    );
    if (savedId != null) {
      await _load();
      if (targetFolderId != null) {
        await _library.moveRule(savedId, targetFolderId);
      }
    }
    await _load();
  }

  Future<void> _editNatural(NaturalRule rule) async {
    try {
      NaturalEditorDraft.fromRule(rule);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('无法编辑：$error')));
      }
      return;
    }
    await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => NaturalRuleEditorPage(
          store: _naturalStore,
          initialRule: rule,
          testCase: widget.testCase,
        ),
      ),
    );
    await _load();
  }

  List<NaturalRule> _naturalGroup(NaturalRule root) {
    final prefix = '${root.id}__branch_';
    return [
      root,
      for (final r in _naturalStore.rules)
        if (r.id.startsWith(prefix)) r,
    ];
  }

  Future<void> _toggleNatural(NaturalRule rule, bool enabled) async {
    for (final item in _naturalGroup(rule)) {
      await _naturalStore.upsert(
        NaturalRule(
          id: item.id,
          title: item.title,
          condition: item.condition,
          outputs: item.outputs,
          version: item.version,
          enabled: enabled,
        ),
      );
    }
    await _load();
  }

  Future<void> _naturalAction(NaturalRule rule, String action) async {
    final group = _naturalGroup(rule);
    final groupIds = {for (final item in group) item.id};
    if (action == 'export') {
      final base = rule.title.trim().isEmpty ? 'guayan_rule' : rule.title.trim();
      final ok = await widget.fileAdapter.saveJson(
        exportNaturalRulesJson(group),
        fileName: '$base.json',
      );
      if (mounted) {
        _message(
          ok
              ? '已导出“$base”${group.length > 1 ? '（${group.length} 个分支）' : ''}'
              : '已取消导出',
        );
      }
      return;
    } else if (action == 'move') {
      final folder = await _chooseFolder();
      if (folder != null) {
        for (final item in group) {
          await _library.moveRule(item.id, folder);
        }
      }
    } else if (action == 'delete') {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            group.length > 1
                ? '删除“${rule.title}”及其 ${group.length} 个分支？'
                : '删除“${rule.title}”？',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('删除'),
            ),
          ],
        ),
      );
      if (confirm == true) {
        try {
          validateNaturalReferences(
            _naturalStore.rules.where((item) => !groupIds.contains(item.id)),
          );
          for (final item in group) {
            await _naturalStore.delete(item.id);
          }
        } catch (error) {
          if (mounted) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text('不能删除：$error')));
          }
        }
      }
    }
    await _load();
  }

  Future<String?> _textDialog(String title) async {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(controller: controller, autofocus: true),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('确定'),
          ),
        ],
      ),
    );
  }

  Future<void> _importJson({String? targetFolderId}) async {
    final text = await widget.fileAdapter.pickJson();
    if (!mounted || text == null) return;
    try {
      final decoded = jsonDecode(text);
      if (decoded is List ||
          (decoded is Map && decoded['format'] == 'guayan_natural_rules')) {
        await _importNaturalRaw(text, targetFolderId: targetFolderId);
        return;
      }
      final package = PortableRulePackage.fromJson(
        Map<String, Object?>.from(decoded as Map),
      );
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('导入规则包'),
          content: Text(
            '${package.name}\nv${package.version} · ${package.rules.length} 条规则\n导入后全局启用',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('导入'),
            ),
          ],
        ),
      );
      if (ok == true) {
        final result = await _importer.install(
          package,
          targetFolderId: targetFolderId,
        );
        if (!mounted) return;
        _message(
          result.isValid
              ? '已导入到导入规则'
              : result.errors.map((e) => e.message).join('\n'),
        );
        await _load();
      }
    } catch (error) {
      if (mounted) _message(error.toString());
    }
  }

  Future<void> _migrateLegacyRules() async {
    if (_customStore.getAll().isEmpty) {
      _message('当前没有需要迁移的旧自定义规则');
      return;
    }
    final report = await migrateLegacyCustomRules(
      legacyStore: _customStore,
      naturalStore: _naturalStore,
    );
    await _load();
    if (!mounted) return;
    final failed = report.items
        .where((i) => i.status == LegacyMigrationStatus.failed)
        .toList();
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('旧规则迁移报告'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '已迁移 ${report.migratedCount} 条 · 已跳过 ${report.skippedCount} 条 · 未迁移 ${report.failedCount} 条',
              ),
              if (report.backupSaved) const Text('已自动备份原始旧规则存储'),
              if (failed.isNotEmpty) ...[
                const SizedBox(height: 10),
                const Text('未迁移明细（原始规则已保留）：', style: TextStyle(fontWeight: FontWeight.w600)),
                for (final item in failed)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text('• ${item.title.isEmpty ? item.ruleId : item.title}：${item.reason ?? '不支持'}'),
                  ),
              ],
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('确定'),
          ),
        ],
      ),
    );
  }

  Future<void> _exportNaturalRules() async {
    if (_naturalStore.rules.isEmpty) {
      _message('当前没有可导出的新规则');
      return;
    }
    final ok = await widget.fileAdapter.saveJson(
      exportNaturalRulesJson(_naturalStore.rules),
      fileName: 'guayan_natural_rules.json',
    );
    if (mounted) _message(ok ? '已导出 ${_naturalStore.rules.length} 条新规则' : '已取消导出');
  }

  Future<void> _importNaturalRules() async {
    final raw = await widget.fileAdapter.pickJson();
    if (!mounted || raw == null) return;
    await _importNaturalRaw(raw);
  }

  Future<void> _importNaturalRaw(String raw, {String? targetFolderId}) async {
    try {
      final rules = decodeNaturalRulesBundle(
        raw,
        existingIds: {for (final r in _naturalStore.rules) r.id},
        existingRules: _naturalStore.rules,
      );
      for (final rule in rules) {
        await _naturalStore.upsert(rule);
        if (targetFolderId != null) {
          await _library.moveRule(rule.id, targetFolderId);
        }
      }
      await _load();
      if (mounted) _message('已导入 ${rules.length} 条新规则');
    } catch (error) {
      if (mounted) _message('导入失败：$error');
    }
  }

  void _message(String value) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(value)));

  Future<void> _folderAction(RuleFolder folder, String action) async {
    if (action == 'new_rule') {
      await _createRule(targetFolderId: folder.folderId);
      return;
    }
    if (action == 'import') {
      await _importJson(targetFolderId: folder.folderId);
      return;
    }
    if (action == 'child') {
      await _createFolder(parentFolderId: folder.folderId);
    } else if (action == 'move') {
      final target = await _chooseFolder(exclude: {folder.folderId});
      if (target != null) {
        await _library.moveFolder(folder.folderId, target);
        await _load();
      }
    } else if (action == 'rename') {
      final name = await _textDialog('重命名文件夹');
      if (name != null && name.trim().isNotEmpty) {
        await _library.renameFolder(folder.folderId, name.trim());
        await _load();
      }
    } else if (action == 'delete') {
      if (folder.isUncategorized) {
        _message('未分类不可删除');
        return;
      }
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('删除“${folder.name}”？'),
          content: const Text('文件夹及其内容将移动到上一级。删除规则内容需要再次确认。'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('移动内容并删除'),
            ),
          ],
        ),
      );
      if (confirmed == true) {
        await _library.deleteFolder(folder.folderId);
        await _load();
      }
    }
  }

  Future<void> _editRule(RuleDefinition rule, {bool isCopy = false}) async {
    final isCustom = _customStore.getAll().any(
      (item) => item.ruleId == rule.ruleId,
    );
    if (!isCustom && !isCopy) {
      await Navigator.push<void>(
        context,
        MaterialPageRoute(builder: (_) => RuleDetailPage(rule: rule)),
      );
      return;
    }
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => RuleEditorPage(
          service: _customService,
          initialRule: rule,
          isCopy: isCopy,
        ),
      ),
    );
    await _load();
  }

  Future<void> _ruleAction(RuleDefinition rule, String action) async {
    if (action == 'edit') {
      await _editRule(rule);
    } else if (action == 'copy') {
      await _editRule(rule, isCopy: true);
    } else if (action == 'move') {
      final target = await _chooseFolder();
      if (target != null) {
        await _library.moveRule(rule.ruleId.id, target);
        for (final sibling in _customStore.getAll().where(
          (item) => item.provenance == 'branch_of:${rule.ruleId.id}',
        )) {
          await _library.moveRule(sibling.ruleId.id, target);
        }
        await _load();
      }
    } else if (action == 'delete') {
      if (_customStore.getAll().any((item) => item.ruleId == rule.ruleId)) {
        final siblingIds = _customStore
            .getAll()
            .where((item) => item.provenance == 'branch_of:${rule.ruleId.id}')
            .map((item) => item.ruleId)
            .toList();
        await _customStore.delete(rule.ruleId);
        for (final id in siblingIds) {
          await _customStore.delete(id);
        }
        await _load();
      } else {
        _message('导入规则请删除整个规则包');
      }
    }
  }

  List<(RuleFolder, int)> _flattenFolders(
    String? parentId,
    int depth,
    Set<String> exclude,
  ) {
    final result = <(RuleFolder, int)>[];
    for (final folder in _library.index.folders.where(
      (item) => item.parentFolderId == parentId,
    )) {
      if (exclude.contains(folder.folderId)) continue;
      result.add((folder, depth));
      result.addAll(_flattenFolders(folder.folderId, depth + 1, exclude));
    }
    return result;
  }

  Future<String?> _chooseFolder({Set<String> exclude = const {}}) {
    final ordered = _flattenFolders(null, 0, exclude);
    return showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('选择文件夹'),
        children: [
          for (final (folder, depth) in ordered)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, folder.folderId),
              child: Padding(
                padding: EdgeInsets.only(left: depth * 16.0),
                child: Text(depth == 0 ? folder.name : '└ ${folder.name}'),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loaded = _loaded;
    final enabledCount =
        _rules.where((r) => r.enabled).length +
        _naturalRules.where((r) => r.enabled).length;
    final customCount =
        _rules
            .where(
              (r) => _customStore.getAll().any((c) => c.ruleId == r.ruleId),
            )
            .length +
        _naturalRules.length;
    final importedCount = _rules.length + _naturalRules.length - customCount;

    return Scaffold(
      backgroundColor: CastingTokens.page,
      appBar: RuleAppBar(
        title: '自定义规则',
        subtitle: '文件夹目录 · 个人规则',
        actions: [
          IconButton(
            onPressed: _createFolder,
            icon: const Icon(
              Icons.create_new_folder_outlined,
              size: 20,
              color: CastingTokens.textBody,
            ),
            tooltip: '新建文件夹',
          ),
          IconButton(
            onPressed: _createRule,
            icon: const Icon(
              Icons.add_rounded,
              size: 22,
              color: CastingTokens.accent,
            ),
            tooltip: '新建规则',
          ),
          PopupMenuButton<String>(
            key: const Key('folder-more-menu'),
            tooltip: '更多操作',
            onSelected: (value) {
              if (value == 'migrate_legacy') _migrateLegacyRules();
              if (value == 'export_natural') _exportNaturalRules();
              if (value == 'import_natural') _importNaturalRules();
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'migrate_legacy', child: Text('迁移旧规则')),
              PopupMenuItem(value: 'import_natural', child: Text('导入新规则 JSON')),
              PopupMenuItem(value: 'export_natural', child: Text('导出新规则 JSON')),
            ],
          ),
        ],
      ),
      body: loaded == null
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                  child: Column(
                    children: [
                      RuleSearchBar(
                        hintText: '筛选文件夹或自定义规则',
                        onChanged: (value) => setState(() => _query = value),
                      ),
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _TreeFilterPill(
                              label:
                                  '全部 ${_rules.length + _naturalRules.length}',
                              selected: _filter == '全部',
                              onTap: () => setState(() => _filter = '全部'),
                            ),
                            const SizedBox(width: 8),
                            _TreeFilterPill(
                              label: '已启用 $enabledCount',
                              selected: _filter == '已启用',
                              onTap: () => setState(() => _filter = '已启用'),
                            ),
                            const SizedBox(width: 8),
                            _TreeFilterPill(
                              label: '个人编写 $customCount',
                              selected: _filter == '个人编写',
                              onTap: () => setState(() => _filter = '个人编写'),
                            ),
                            const SizedBox(width: 8),
                            _TreeFilterPill(
                              label: '导入规则 $importedCount',
                              selected: _filter == '导入规则',
                              onTap: () => setState(() => _filter = '导入规则'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: RuleFolderTree(
                    index: loaded.index,
                    rules: _filteredRules,
                    naturalRules: _naturalRules
                        .where(
                          (rule) =>
                              (_filter != '已启用' || rule.enabled) &&
                              _filter != '导入规则' &&
                              (_query.trim().isEmpty ||
                                  rule.title.toLowerCase().contains(
                                    _query.trim().toLowerCase(),
                                  )),
                        )
                        .toList(),
                    onNaturalTap: _editNatural,
                    onNaturalToggle: _toggleNatural,
                    onNaturalAction: _naturalAction,
                    onFolderToggle: _toggleFolder,
                    onRuleToggle: _toggleRule,
                    onFolderAction: _folderAction,
                    onFolderExpanded: _toggleExpanded,
                    onRuleAction: _ruleAction,
                    onRuleTap: (rule) => _editRule(rule),
                  ),
                ),
                if (_rules.isEmpty && _naturalRules.isEmpty)
                  Expanded(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                color: const Color(0xFFFDF8EE),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: const Color(0xFFE6D5B5),
                                ),
                              ),
                              child: const Icon(
                                Icons.rule_folder_outlined,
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
                              '新建规则，或从 JSON 导入规则包',
                              style: TextStyle(
                                fontSize: 12,
                                color: CastingTokens.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
      bottomNavigationBar: RuleBottomActionBar(
        secondaryLabel: '导入 JSON',
        secondaryIcon: Icons.file_upload_outlined,
        onSecondary: _importJson,
        primaryLabel: '+ 新建自定义规则',
        onPrimary: _createRule,
      ),
    );
  }
}

class _TreeFilterPill extends StatelessWidget {
  const _TreeFilterPill({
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
