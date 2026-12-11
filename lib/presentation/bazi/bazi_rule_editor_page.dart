import 'package:flutter/material.dart';

import '../../domain/bazi/bazi_chart_engine.dart';
import '../../domain/bazi/bazi_custom_rules.dart';
import '../../domain/bazi/bazi_input_models.dart';
import '../../domain/bazi/bazi_relations_engine.dart';
import '../../services/bazi/bazi_case_record.dart';
import '../../services/bazi/bazi_case_repository.dart';
import '../casting/casting_tokens.dart';
import '../rules/widgets/rule_app_bar.dart';

/// 八字专属积木式规则编辑器（若/则结构 + 十神/干支关系/神煞/旺衰八字积木面板）。
class BaziRuleEditorPage extends StatefulWidget {
  const BaziRuleEditorPage({super.key, this.existing});

  final BaziCustomRule? existing;

  @override
  State<BaziRuleEditorPage> createState() => _BaziRuleEditorPageState();
}

class _BaziRuleEditorPageState extends State<BaziRuleEditorPage> {
  late final TextEditingController _nameCtrl = TextEditingController(
    text: widget.existing?.name ?? '',
  );
  late final TextEditingController _concCtrl = TextEditingController(
    text: widget.existing?.conclusion ?? '',
  );
  late String _category = widget.existing?.category ?? '综合';
  late BaziRuleConditionType _condType =
      widget.existing?.conditionType ?? BaziRuleConditionType.hasRelation;
  late String _condValue = widget.existing?.conditionValue ?? '';
  int _paletteTab = 1; // 0: 十神, 1: 干支关系, 2: 神煞, 3: 旺衰, 4: 组合/结构
  List<BaziCaseRecord> _savedCases = const [];
  String? _selectedCaseId;

  static const _paletteItems = <BaziRuleConditionType, List<String>>{
    BaziRuleConditionType.hasTenGod: [
      '日主', '比肩', '劫财', '食神', '伤官', '偏财', '正财', '七杀', '正官', '偏印', '正印',
    ],
    BaziRuleConditionType.hasRelation: [
      '甲庚冲', '丙壬冲', '巳亥冲', '子午冲', '卯酉冲', '寅申冲',
      '午午自刑', '午亥暗合', '寅丑暗合', '三合', '半合', '六合', '六害', '相破',
    ],
    BaziRuleConditionType.hasShenSha: [
      '天乙贵人', '桃花', '驿马', '羊刃', '禄神', '华盖', '魁罡', '十恶大败', '劫煞', '亡神',
    ],
    BaziRuleConditionType.strengthIs: [
      '身偏旺', '中和', '身偏弱', '得令', '失令',
    ],
    BaziRuleConditionType.matchesCombo: [
      '伤官+正官', '食神+正财', '食神+偏财', '七杀+正印', '偏印+食神', '正官+七杀',
      '身偏弱+正印', '身偏弱+无印+七杀', '透官+透财', '透官+我宫:印+无财', '我宫:官杀+我宫:库',
      '日主:土+夏月', '日主:木+夏月+缺水', '冬月+缺火', '禄神:冲穿',
      '日支:墓库', '日支:冲穿', '日支:暗合', '日支:伏吟', '时支:冲穿', '时柱:食伤', '年月:冲',
      '透官', '透财', '无官', '无财', '无印', '无食伤',
      '我宫:官杀', '我宫:印', '我宫:财', '我宫:库',
      '春月', '夏月', '秋月', '冬月',
      '日主:木', '日主:火', '日主:土', '日主:金', '日主:水',
      '缺木', '缺火', '缺土', '缺金', '缺水',
      '比肩', '劫财', '食神', '伤官', '偏财', '正财', '七杀', '正官', '偏印', '正印',
    ],
  };

  @override
  void initState() {
    super.initState();
    _paletteTab = BaziRuleConditionType.values.indexOf(_condType);
    _loadSavedCases();
  }

  Future<void> _loadSavedCases() async {
    try {
      final repo = await JsonBaziCaseRepository.open();
      final list = await repo.list();
      if (mounted) setState(() => _savedCases = list);
    } catch (_) {}
  }

  List<String> get _comboTokens => _condValue
      .split('+')
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty)
      .toList();

  void _appendComboToken(String item) {
    final next = _condType == BaziRuleConditionType.matchesCombo
        ? _comboTokens
        : <String>[];
    for (final part in item.split('+').map((e) => e.trim())) {
      if (part.isNotEmpty && !next.contains(part)) next.add(part);
    }
    setState(() {
      _condType = BaziRuleConditionType.matchesCombo;
      _condValue = next.join('+');
    });
  }

  void _removeComboToken(String token) {
    final next = _comboTokens.where((t) => t != token).toList();
    setState(() => _condValue = next.join('+'));
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _concCtrl.dispose();
    super.dispose();
  }

  void _testOnSample() {
    if (_condValue.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请先在下方选择八字条件积木')),
      );
      return;
    }
    final selectedCase = _selectedCaseId == null
        ? null
        : _savedCases.where((c) => c.id == _selectedCaseId).firstOrNull;
    final sample = BaziChartEngine().build(
      selectedCase?.input ??
          BaziInput(gender: BaziGender.male, birthDateTime: DateTime(2001, 7, 6, 22, 35)),
    );
    final pillarsText =
        sample.pillars.map((p) => '${p.gan.label}${p.zhi.label}').join(' ');
    final caseLabel = selectedCase == null
        ? '示例盘（$pillarsText）'
        : '${selectedCase.pillarSummary.isEmpty ? '命例' : selectedCase.pillarSummary}（$pillarsText）';
    final rels = BaziRelationsEngine.analyze(sample.pillars);
    final rule = BaziCustomRule(
      id: 'preview',
      name: _nameCtrl.text.trim().isEmpty ? '预览规则' : _nameCtrl.text.trim(),
      category: _category,
      conditionType: _condType,
      conditionValue: _condValue,
      conclusion: _concCtrl.text.trim(),
    );
    final hits = BaziCustomRuleEngine.evaluate(
      chart: sample,
      activePillars: sample.pillars,
      relations: rels,
      rules: [rule],
    );
    final msg = hits.isEmpty
        ? '$caseLabel 未命中「${_condType.label}·$_condValue」'
        : '$caseLabel 命中！依据：${hits.first.evidence}';
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('八字规则试跑结果'),
        content: Text(msg),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('确定'))],
      ),
    );
  }

  void _save() {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty || _condValue.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请填写规则名称并选择条件积木')),
      );
      return;
    }
    Navigator.of(context).pop(
      BaziCustomRule(
        id: widget.existing?.id ?? 'bazi_rule_${DateTime.now().millisecondsSinceEpoch}',
        name: name,
        category: _category,
        conditionType: _condType,
        conditionValue: _condValue.trim(),
        conclusion: _concCtrl.text.trim(),
        enabled: widget.existing?.enabled ?? true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeType = BaziRuleConditionType.values[_paletteTab];
    final items = _paletteItems[activeType] ?? const [];

    return Scaffold(
      backgroundColor: CastingTokens.page,
      appBar: const RuleAppBar(title: '八字规则编辑器', subtitle: '四柱 · 十神 · 干支 · 神煞'),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
              children: [
                TextField(
                  key: const Key('bazi_editor_name_field'),
                  controller: _nameCtrl,
                  decoration: InputDecoration(
                    hintText: '输入八字规则名称（如：财星逢冲）',
                    filled: true,
                    fillColor: CastingTokens.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: CastingTokens.border),
                    ),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final c in const ['综合', '婚姻', '事业', '财运', '岁运'])
                      ChoiceChip(
                        label: Text(c, style: const TextStyle(fontSize: 11)),
                        selected: _category == c,
                        onSelected: (_) => setState(() => _category = c),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: CastingTokens.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: CastingTokens.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('1  若', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: CastingTokens.accent)),
                      const SizedBox(height: 6),
                      if (_condType == BaziRuleConditionType.matchesCombo &&
                          _comboTokens.isNotEmpty)
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            for (var i = 0; i < _comboTokens.length; i++) ...[
                              if (i > 0)
                                const Text(
                                  '且',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: CastingTokens.textMuted,
                                  ),
                                ),
                              InputChip(
                                key: Key('bazi_combo_chip_$i'),
                                label: Text(_comboTokens[i], style: const TextStyle(fontSize: 12)),
                                backgroundColor: CastingTokens.accentSurface,
                                deleteIconColor: CastingTokens.accent,
                                onDeleted: () => _removeComboToken(_comboTokens[i]),
                              ),
                            ],
                            ActionChip(
                              key: const Key('bazi_combo_clear'),
                              label: const Text('清空', style: TextStyle(fontSize: 11)),
                              onPressed: () => setState(() => _condValue = ''),
                            ),
                          ],
                        )
                      else
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: _condValue.isEmpty ? CastingTokens.surfaceSoft : CastingTokens.accentSurface,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: CastingTokens.accent),
                          ),
                          child: Text(
                            _condValue.isEmpty ? '点击下方选择八字条件积木' : '${_condType.label} · $_condValue',
                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: CastingTokens.accent),
                          ),
                        ),
                      const SizedBox(height: 10),
                      const Text('2  则', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: CastingTokens.accent)),
                      const SizedBox(height: 6),
                      TextField(
                        key: const Key('bazi_editor_conclusion_field'),
                        controller: _concCtrl,
                        maxLines: 2,
                        decoration: InputDecoration(
                          hintText: '填写八字断语结论',
                          filled: true,
                          fillColor: CastingTokens.accentSurface.withValues(alpha: 0.4),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          isDense: true,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            decoration: const BoxDecoration(
              color: CastingTokens.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
              border: Border(top: BorderSide(color: CastingTokens.border)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (var i = 0; i < BaziRuleConditionType.values.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            key: Key('bazi_palette_tab_$i'),
                            label: Text(BaziRuleConditionType.values[i].label, style: const TextStyle(fontSize: 11.5)),
                            selected: _paletteTab == i,
                            onSelected: (_) => setState(() => _paletteTab = i),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 112,
                  child: SingleChildScrollView(
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final item in items)
                          ActionChip(
                            label: Text(item, style: const TextStyle(fontSize: 12)),
                            backgroundColor: _condType == activeType &&
                                    (activeType == BaziRuleConditionType.matchesCombo
                                        ? _comboTokens.contains(item)
                                        : _condValue == item)
                                ? CastingTokens.accentSurface
                                : CastingTokens.surfaceSoft,
                            onPressed: () {
                              if (activeType == BaziRuleConditionType.matchesCombo) {
                                _appendComboToken(item);
                              } else {
                                setState(() {
                                  _condType = activeType;
                                  _condValue = item;
                                });
                              }
                            },
                          ),
                      ],
                    ),
                  ),
                ),
                if (_savedCases.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String?>(
                    key: const Key('bazi_editor_case_selector'),
                    initialValue: _selectedCaseId,
                    isDense: true,
                    decoration: const InputDecoration(
                      labelText: '试跑命例',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('内置示例盘（辛巳 甲午 庚午 丁亥）', style: TextStyle(fontSize: 12)),
                      ),
                      for (final c in _savedCases)
                        DropdownMenuItem<String?>(
                          value: c.id,
                          child: Text(
                            c.pillarSummary.isEmpty ? c.id : c.pillarSummary,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                    ],
                    onChanged: (v) => setState(() => _selectedCaseId = v),
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        key: const Key('bazi_editor_test_btn'),
                        onPressed: _testOnSample,
                        child: const Text('测试规则'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        key: const Key('bazi_editor_save_btn'),
                        onPressed: _save,
                        child: const Text('保存'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
