import 'package:flutter/material.dart';
import '../../../domain/rules/natural_rules/natural_editor_options.dart';
import '../../../domain/rules/natural_rules/natural_query.dart';
import '../../../domain/rules/natural_rules/natural_rule.dart';
import '../../casting/casting_tokens.dart';

class NaturalRulePalette extends StatefulWidget {
  const NaturalRulePalette({
    super.key,
    required this.rules,
    required this.currentId,
    this.pendingHint,
    this.onCategoryChanged,
    required this.onObject,
    required this.onReference,
    required this.onAction,
    required this.onScope,
    required this.onChange,
    required this.onNegation,
    this.onPreset,
  });
  final List<NaturalRule> rules;
  final String currentId;
  final String? pendingHint;
  final ValueChanged<String>? onCategoryChanged;
  final void Function(String, String) onObject;
  final void Function(NaturalQuery) onReference;
  final ValueChanged<String> onAction;
  final ValueChanged<String> onScope;
  final ValueChanged<String> onChange;
  final VoidCallback onNegation;
  final ValueChanged<NaturalQuery>? onPreset;

  @override
  State<NaturalRulePalette> createState() => _NaturalRulePaletteState();
}

class _NaturalRulePaletteState extends State<NaturalRulePalette> {
  String category = '对象';
  bool showNaYin = false;
  bool showTwelveStages = false;
  static const categories = ['对象', '常用', '属性', '状态', '动作', '变化', '逻辑', '引用', '结果'];

  static const _presetSkeletons = <(String, NaturalQuery)>[
    (
      '世爻动化回头克',
      ObjectRelation(
        source: FindObjects(field: 'shi_ying', value: 'shi'),
        action: '动',
        target: FindObjects(
          field: 'state',
          value: 'hui_tou_ke',
          scope: 'changed',
        ),
      ),
    ),
    ('世爻旬空', FindObjects(field: 'shi_ying', value: 'shi', filters: [ObjectFilter(field: 'state', value: 'xun_kong')])),
    ('世爻月破', FindObjects(field: 'shi_ying', value: 'shi', filters: [ObjectFilter(field: 'state', value: 'yue_po')])),
    ('初爻白虎', FindObjects(field: 'position', value: '1', filters: [ObjectFilter(field: 'spirit', value: 'spirit.bai_hu')])),
    ('三爻腾蛇旬空', FindObjects(field: 'position', value: '3', filters: [ObjectFilter(field: 'spirit', value: 'spirit.teng_she'), ObjectFilter(field: 'state', value: 'xun_kong')])),
    ('五爻朱雀', FindObjects(field: 'position', value: '5', filters: [ObjectFilter(field: 'spirit', value: 'spirit.zhu_que')])),
    ('六爻旬空', FindObjects(field: 'position', value: '6', filters: [ObjectFilter(field: 'state', value: 'xun_kong')])),
    (
      '官鬼动克世爻',
      ObjectRelation(
        source: FindObjects(
          field: 'relative',
          value: 'relative.officer',
          filters: [ObjectFilter(field: 'movement', value: 'moving')],
        ),
        action: '克',
        target: FindObjects(field: 'shi_ying', value: 'shi'),
      ),
    ),
  ];

  Widget _groupTitle(String text) => Padding(
    padding: const EdgeInsets.only(top: 6, bottom: 4),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: CastingTokens.textMuted,
      ),
    ),
  );

  Widget _chipWrap(Iterable<(String, String, String)> items) => Wrap(
    spacing: 6,
    runSpacing: 4,
    children: [
      for (final option in items)
        ActionChip(
          key: ValueKey('object-${option.$1}-${option.$2}'),
          visualDensity: VisualDensity.compact,
          label: Text(option.$3, style: const TextStyle(fontSize: 12)),
          onPressed: () => widget.onObject(option.$1, option.$2),
        ),
    ],
  );

  Widget _foldToggle({
    required String label,
    required bool expanded,
    required VoidCallback onTap,
  }) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(
            expanded ? Icons.expand_less : Icons.expand_more,
            size: 16,
            color: CastingTokens.accent,
          ),
          const SizedBox(width: 4),
          Text(
            '$label${expanded ? '（收起）' : '（展开）'}',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: CastingTokens.accent,
            ),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: const Color(0xffdbe4df)),
      borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.pendingHint != null)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFEAF4EE),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: CastingTokens.accent),
            ),
            child: Text(
              widget.pendingHint!,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: CastingTokens.accent,
              ),
            ),
          ),
        Row(
          children: [
            for (final item in categories)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 1),
                  child: InkWell(
                    key: ValueKey('natural-category-$item'),
                    borderRadius: BorderRadius.circular(6),
                    onTap: () {
                      setState(() => category = item);
                      widget.onCategoryChanged?.call(item);
                    },
                    child: Container(
                      height: 34,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: item == category
                            ? const Color(0xffe6f0eb)
                            : const Color(0xfff8faf9),
                        border: Border.all(
                          color: item == category
                              ? CastingTokens.accent
                              : const Color(0xffcbd9d2),
                        ),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          item,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: item == category
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: item == category
                                ? CastingTokens.accent
                                : CastingTokens.textBody,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 196),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (category == '对象') ...[
                  _groupTitle('爻位（含内卦 / 外卦）'),
                  _chipWrap(
                    naturalObjectOptions.where(
                      (o) => const {
                        'position',
                        'shi_ying',
                        'trigram_side',
                      }.contains(o.$1),
                    ),
                  ),
                  _groupTitle('六亲'),
                  _chipWrap(
                    naturalObjectOptions.where((o) => o.$1 == 'relative'),
                  ),
                  _groupTitle('六神'),
                  _chipWrap(
                    naturalObjectOptions.where((o) => o.$1 == 'spirit'),
                  ),
                  _groupTitle('地支'),
                  _chipWrap(
                    naturalObjectOptions.where((o) => o.$1 == 'branch'),
                  ),
                  _groupTitle('八卦（内卦 / 外卦）'),
                  _chipWrap(
                    naturalObjectOptions.where((o) => o.$1 == 'trigram'),
                  ),
                ],
                if (category == '属性') ...[
                  _groupTitle('对象范围'),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      for (final item in const [
                        ('default', '不限本变'),
                        ('base', '本爻'),
                        ('changed', '变爻'),
                        ('hidden', '伏神'),
                        ('inner', '仅内卦'),
                        ('outer', '仅外卦'),
                      ])
                        ActionChip(
                          key: ValueKey('scope-${item.$1}'),
                          visualDensity: VisualDensity.compact,
                          label: Text(item.$2, style: const TextStyle(fontSize: 12)),
                          onPressed: () => widget.onScope(item.$1),
                        ),
                    ],
                  ),
                  _groupTitle('爻位'),
                  _chipWrap(
                    naturalObjectOptions.where(
                      (o) => const {'position', 'shi_ying', 'trigram_side'}.contains(o.$1),
                    ),
                  ),
                  _groupTitle('六亲'),
                  _chipWrap(
                    naturalObjectOptions.where((o) => o.$1 == 'relative'),
                  ),
                  _groupTitle('六神'),
                  _chipWrap(
                    naturalObjectOptions.where((o) => o.$1 == 'spirit'),
                  ),
                  _groupTitle('地支'),
                  _chipWrap(
                    naturalObjectOptions.where((o) => o.$1 == 'branch'),
                  ),
                  _groupTitle('天干 / 五行'),
                  _chipWrap(
                    naturalObjectOptions.where(
                      (o) => const {'stem', 'element'}.contains(o.$1),
                    ),
                  ),
                  _foldToggle(
                    label: '纳音（30 项）',
                    expanded: showNaYin,
                    onTap: () => setState(() => showNaYin = !showNaYin),
                  ),
                  if (showNaYin)
                    _chipWrap(
                      naturalObjectOptions.where((o) => o.$1 == 'nayin'),
                    ),
                ],
                if (category == '状态') ...[
                  _groupTitle('常用状态'),
                  _chipWrap(
                    naturalObjectOptions.where(
                      (o) =>
                          o.$1 == 'state' &&
                          !o.$2.startsWith('stage_') &&
                          !const {'wang', 'xiang', 'xiu', 'qiu', 'si'}.contains(o.$2),
                    ),
                  ),
                  _groupTitle('动静'),
                  _chipWrap(
                    naturalObjectOptions.where((o) => o.$1 == 'movement'),
                  ),
                  _groupTitle('月令旺衰'),
                  _chipWrap(
                    naturalObjectOptions.where(
                      (o) =>
                          o.$1 == 'state' &&
                          const {'wang', 'xiang', 'xiu', 'qiu', 'si'}.contains(o.$2),
                    ),
                  ),
                  _foldToggle(
                    label: '日建十二长生（12 项）',
                    expanded: showTwelveStages,
                    onTap: () => setState(() => showTwelveStages = !showTwelveStages),
                  ),
                  if (showTwelveStages)
                    _chipWrap(
                      naturalObjectOptions.where(
                        (o) => o.$1 == 'state' && o.$2.startsWith('stage_'),
                      ),
                    ),
                ],
                if (category == '动作')
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      for (final action in [
                        '被',
                        '动',
                        '生',
                        '克',
                        '冲',
                        '合',
                        '刑',
                        '害',
                        '破',
                        '出伏',
                        '飞伏',
                      ])
                        ActionChip(
                          key: ValueKey('action-$action'),
                          visualDensity: VisualDensity.compact,
                          label: Text(action, style: const TextStyle(fontSize: 12)),
                          onPressed: () => widget.onAction(action),
                        ),
                    ],
                  ),
                if (category == '引用')
                  Builder(
                    builder: (context) {
                      final refChips = <Widget>[
                        for (final rule in widget.rules)
                          if (rule.id != widget.currentId)
                            for (final output in rule.outputs)
                              ActionChip(
                                key: ValueKey('reference-${rule.id}-${output.id}'),
                                visualDensity: VisualDensity.compact,
                                label: Text(
                                  '引用 ${output.name}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                onPressed: () => widget.onReference(
                                  ReferencedObjects(
                                    ruleId: rule.id,
                                    outputId: output.id,
                                  ),
                                ),
                              ),
                      ];
                      if (refChips.isEmpty) {
                        return const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            '暂无可引用的取象：请先在上方填写取象或保存已有规则',
                            style: TextStyle(
                              fontSize: 12,
                              color: CastingTokens.textMuted,
                            ),
                          ),
                        );
                      }
                      return Wrap(spacing: 6, runSpacing: 4, children: refChips);
                    },
                  ),
                if (category == '常用')
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      for (final item in _presetSkeletons)
                        ActionChip(
                          key: ValueKey('preset-${item.$1}'),
                          visualDensity: VisualDensity.compact,
                          label: Text(item.$1, style: const TextStyle(fontSize: 12)),
                          onPressed: () =>
                              (widget.onPreset ?? widget.onReference)(item.$2),
                        ),
                    ],
                  ),
                if (category == '变化')
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      for (final item in const [
                        ('hua_jin', '化进'),
                        ('hua_tui', '化退'),
                        ('hua_jue', '化绝'),
                        ('hui_tou_sheng', '回头生'),
                        ('hui_tou_ke', '回头克'),
                        ('hui_tou_chong', '回头冲'),
                        ('hui_tou_he', '回头合'),
                      ])
                        ActionChip(
                          key: ValueKey('change-${item.$1}'),
                          visualDensity: VisualDensity.compact,
                          label: Text(item.$2, style: const TextStyle(fontSize: 12)),
                          onPressed: () => widget.onChange(item.$1),
                        ),
                    ],
                  ),
                if (category == '逻辑')
                  Row(
                    children: [
                      ActionChip(
                        key: const Key('natural-not'),
                        visualDensity: VisualDensity.compact,
                        label: const Text('非'),
                        onPressed: widget.onNegation,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          '先点“非”再选状态/属性；“或 / 且 / 并列若则”在上方点击',
                          style: TextStyle(fontSize: 12, color: CastingTokens.textMuted),
                        ),
                      ),
                    ],
                  ),
                if (category == '结果')
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      '请在上方当前“则”行中填写命中后展示的取象名称',
                      style: TextStyle(fontSize: 12, color: CastingTokens.textMuted),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
