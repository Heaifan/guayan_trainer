import 'dart:convert';

import 'package:flutter/material.dart';

import '../../domain/rules/corpus/common_rule_corpus.dart';
import '../../domain/rules/packages/global_rule_pack_registry.dart';
import '../../domain/rules/packages/portable_rule_package.dart';
import '../../domain/rules/packages/rule_package_importer.dart';
import '../../domain/rules/packages/rule_package_store.dart';
import '../../services/rules/rule_package_file_adapter.dart';
import '../casting/casting_tokens.dart';
import 'widgets/rule_app_bar.dart';
import 'widgets/rule_ui_components.dart';

class RulePackagePage extends StatefulWidget {
  const RulePackagePage({
    super.key,
    this.registry,
    this.importer,
    this.fileAdapter = const RulePackageFileAdapter(),
  });

  final GlobalRulePackRegistry? registry;
  final RulePackageImporter? importer;
  final RulePackageFileAdapter fileAdapter;

  @override
  State<RulePackagePage> createState() => _RulePackagePageState();
}

class _RulePackagePageState extends State<RulePackagePage> {
  late final GlobalRulePackRegistry _registry;
  late final RulePackageImporter _importer;
  List<InstalledRulePack> _items = [];

  @override
  void initState() {
    super.initState();
    final store = widget.registry?.store ?? RulePackageStore();
    _registry = widget.registry ?? GlobalRulePackRegistry(store);
    _importer = widget.importer ??
        RulePackageImporter(
          store: store,
          registry: _registry,
          existingRules: CommonRuleCorpus.v1(),
          systemRuleIds: CommonRuleCorpus.v1().map((rule) => rule.ruleId),
        );
    _load();
  }

  Future<void> _load() async {
    await _registry.load();
    if (mounted) setState(() => _items = _registry.installedPacks);
  }

  Future<void> _importJson() async {
    final text = await widget.fileAdapter.pickJson();
    if (!mounted || text == null) return;
    try {
      final package = PortableRulePackage.fromJson(
        Map<String, Object?>.from(jsonDecode(text) as Map),
      );
      final shouldInstall = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('导入规则包'),
          content: Text(
            '名称：${package.name}\n版本：${package.version}\n规则：${package.rules.length}\n'
            'Mapping：${package.mappings.length}\n自定义神煞：${package.customShensha.length}\n\n'
            '状态：校验通过\n导入后全局启用',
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
      if (shouldInstall != true) return;
      final result = await _importer.install(package);
      if (!mounted) return;
      if (result.isValid) {
        await _load();
        _message('已安装 · 已全局启用');
      } else {
        _message(result.errors.map((error) => error.message).join('\n'));
      }
    } catch (error) {
      if (mounted) _message(_humanError(error));
    }
  }

  Future<void> _export(InstalledRulePack item) async {
    final ok = await widget.fileAdapter.saveJson(
      const JsonEncoder.withIndent('  ').convert(item.package.toJson()),
      fileName: '${item.package.packId}.json',
    );
    if (mounted && ok) _message('已导出 JSON');
  }

  Future<void> _toggle(InstalledRulePack item, bool enabled) async {
    await _registry.setEnabled(item.package.packId, enabled);
    await _load();
  }

  Future<void> _delete(InstalledRulePack item) async {
    final next = _registry.installedPacks
        .where((current) => current.package.packId != item.package.packId)
        .toList();
    await _registry.store.saveInstalled(next);
    await _load();
  }

  void _message(String message) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message)));

  String _humanError(Object error) {
    final text = error.toString();
    if (text.contains('FormatException')) return 'JSON 文件损坏';
    return text;
  }

  @override
  Widget build(BuildContext context) {
    final enabledCount = _items.where((item) => item.enabled).length;
    final totalRules = _items
        .where((item) => item.enabled)
        .fold(0, (sum, item) => sum + item.package.rules.length);

    return Scaffold(
      backgroundColor: CastingTokens.page,
      appBar: RuleAppBar(
        title: '用户规则包',
        subtitle: '按主题组合 · 全局启用',
        actions: [
          IconButton(
            key: const Key('import_rule_package'),
            onPressed: _importJson,
            icon: const Icon(
              Icons.file_upload_outlined,
              size: 20,
              color: CastingTokens.accent,
            ),
            tooltip: '导入 JSON',
          ),
        ],
      ),
      body: Column(
        children: [
          if (_items.isNotEmpty)
            Container(
              margin: const EdgeInsets.fromLTRB(14, 12, 14, 2),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: CastingTokens.surfaceActive,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFCBE0D5)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: CastingTokens.accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '已安装 ${_items.length} 套规则包 · 当前启用 $enabledCount 套（共 $totalRules 条规则）',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: CastingTokens.accent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: _items.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: CastingTokens.relationBlueSurface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: CastingTokens.relationBlueBorder,
                              ),
                            ),
                            child: const Icon(
                              Icons.layers_outlined,
                              size: 28,
                              color: CastingTokens.pillarTeal,
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            '暂无用户规则包',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: CastingTokens.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            '从下方导入 JSON 规则包，校验通过后自动全局启用',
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
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 18),
                    itemCount: _items.length,
                    itemBuilder: (context, index) => _RulePackCard(
                      item: _items[index],
                      onToggle: (v) => _toggle(_items[index], v),
                      onExport: () => _export(_items[index]),
                      onDelete: () => _delete(_items[index]),
                    ),
                  ),
          ),
        ],
      ),
      bottomNavigationBar: RuleBottomActionBar(
        key: const Key('import_rule_package_fab'),
        primaryLabel: '导入 JSON 规则包（自动校验并启用）',
        primaryIcon: Icons.file_upload_outlined,
        onPrimary: _importJson,
      ),
    );
  }
}

class _RulePackCard extends StatelessWidget {
  const _RulePackCard({
    required this.item,
    required this.onToggle,
    required this.onExport,
    required this.onDelete,
  });

  final InstalledRulePack item;
  final ValueChanged<bool> onToggle;
  final VoidCallback onExport;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final pkg = item.package;
    final enabled = item.enabled;
    final stripeColor =
        enabled ? CastingTokens.pillarTeal : const Color(0xFFB8C5BF);

    return RuleLedgerCardShell(
      stripeColor: stripeColor,
      backgroundColor:
          enabled ? CastingTokens.surface : CastingTokens.surfaceSoft,
      borderColor: enabled ? CastingTokens.completeBorder : CastingTokens.border,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 11, 12, 10),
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
                          pkg.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: enabled
                                ? CastingTokens.textPrimary
                                : CastingTokens.textBody,
                          ),
                        ),
                      ),
                      const SizedBox(width: 7),
                      RuleSemanticPill(
                        label: enabled ? '已导入' : '已停用',
                        textColor: enabled
                            ? CastingTokens.pillarTeal
                            : CastingTokens.textMuted,
                        backgroundColor: enabled
                            ? CastingTokens.relationBlueSurface
                            : CastingTokens.lockedSurface,
                        borderColor: enabled
                            ? CastingTokens.relationBlueBorder
                            : CastingTokens.lockedBorder,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'v${pkg.version}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: CastingTokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(value: enabled, onChanged: onToggle),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                RuleSemanticPill(
                  label: '${pkg.rules.length} 条规则',
                  textColor: CastingTokens.textBody,
                  backgroundColor: CastingTokens.chipSurface,
                  borderColor: CastingTokens.border,
                ),
                RuleSemanticPill(
                  label: '${pkg.mappings.length} 项映射',
                  textColor: CastingTokens.textBody,
                  backgroundColor: CastingTokens.chipSurface,
                  borderColor: CastingTokens.border,
                ),
                RuleSemanticPill(
                  label: '${pkg.customShensha.length} 自定义神煞',
                  textColor: pkg.customShensha.isNotEmpty
                      ? CastingTokens.guaNameGold
                      : CastingTokens.textBody,
                  backgroundColor: pkg.customShensha.isNotEmpty
                      ? const Color(0xFFFDF8EE)
                      : CastingTokens.chipSurface,
                  borderColor: pkg.customShensha.isNotEmpty
                      ? const Color(0xFFD9C196)
                      : CastingTokens.border,
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Divider(height: 1, color: CastingTokens.divider),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    enabled ? '校验通过 · 已全局启用' : '开启开关后立即参与审卦推演',
                    style: const TextStyle(
                      fontSize: 11,
                      color: CastingTokens.textSecondary,
                    ),
                  ),
                ),
                _ActionTag(
                  label: '导出',
                  textColor: CastingTokens.textBody,
                  bgColor: CastingTokens.surface,
                  borderColor: CastingTokens.border,
                  onTap: onExport,
                ),
                const SizedBox(width: 6),
                _ActionTag(
                  label: '删除',
                  textColor: CastingTokens.relationRed,
                  bgColor: CastingTokens.relationRedSurface,
                  borderColor: CastingTokens.relationRedBorder,
                  onTap: onDelete,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionTag extends StatelessWidget {
  const _ActionTag({
    required this.label,
    required this.textColor,
    required this.bgColor,
    required this.borderColor,
    required this.onTap,
  });

  final String label;
  final Color textColor;
  final Color bgColor;
  final Color borderColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(7),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(7),
          border: Border.all(color: borderColor),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: textColor,
          ),
        ),
      ),
    );
  }
}
