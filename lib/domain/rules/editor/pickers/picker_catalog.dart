library;

import '../rule_value_catalog.dart';
import '../../objects/dynamic_object_catalog.dart';

class PickerOption {
  const PickerOption(this.value, this.displayText);
  final String value;
  final String displayText;
}

class PickerCatalog {
  const PickerCatalog._();

  static List<PickerOption> values(String catalogId) {
    final ids = switch (catalogId) {
      'stem' || 'stems' => RuleValueCatalog.stems,
      'branch' || 'branches' => RuleValueCatalog.branches,
      'element' || 'elements' => RuleValueCatalog.elements,
      'position' || 'positions' => RuleValueCatalog.positions,
      'movement' || 'movements' => RuleValueCatalog.movements,
      'trigram' || 'trigrams' => RuleValueCatalog.trigrams,
      'rank' || 'ranks' => RuleValueCatalog.ranks,
      'strength' || 'strengths' => RuleValueCatalog.strengths,
      'structure' || 'structures' => RuleValueCatalog.structures,
      'spirit' || 'six_spirits' => RuleValueCatalog.sixSpirits,
      'kinship' || 'six_relatives' => RuleValueCatalog.sixRelatives,
      'nayin' => RuleValueCatalog.naYin,
      _ => throw ArgumentError('未知值目录: $catalogId'),
    };
    return ids
        .map((id) => PickerOption(id, RuleValueCatalog.display(id)))
        .toList();
  }

  static List<PickerOption> properties() => const [
    PickerOption('spirit', '六神'),
    PickerOption('relative', '六亲'),
    PickerOption('nayin', '纳音'),
    PickerOption('stem', '天干'),
    PickerOption('branch', '地支'),
    PickerOption('element', '五行'),
    PickerOption('position', '爻位'),
    PickerOption('movement', '动静'),
    PickerOption('trigram', '卦象'),
    PickerOption('has_branch', '含地支'),
    PickerOption('tomb_san_he', '库逢三合'),
    PickerOption('rank_is', '卦位'),
    PickerOption('missing_element', '缺五行'),
    PickerOption('guashen_palace', '卦身临宫'),
    PickerOption('strength', '旺衰'),
  ];

  static List<PickerOption> conditionKinds() => [
    ...properties(),
    ...states(),
    ...relations('wuxing_relations'),
    ...relations('branch_relations'),
  ];

  static List<PickerOption> states() => const [
    PickerOption('always', '直接成立'),
    PickerOption('xun_kong', '旬空'),
    PickerOption('yue_po', '月破'),
    PickerOption('ri_po', '日破'),
    PickerOption('in_tomb', '在库'),
    PickerOption('chu_ku', '已出库'),
    PickerOption('in_san_he', '逢三合'),
    PickerOption('hua_jue', '化绝'),
    PickerOption('fei_fu', '有伏神'),
    PickerOption('ru_mu', '入库于'),
    PickerOption('chong_mu', '冲库'),
    PickerOption('chu_mu', '出库'),
  ];

  static List<PickerOption> relations(String catalogId) => switch (catalogId) {
    'wuxing_relations' => const [
      PickerOption('generate', '生'),
      PickerOption('controls', '克'),
    ],
    'branch_relations' => const [
      PickerOption('clashes', '冲'),
      PickerOption('combines', '合'),
      PickerOption('punishes', '刑'),
      PickerOption('harms', '害'),
      PickerOption('breaks', '破'),
    ],
    _ => throw ArgumentError('未知关系目录: $catalogId'),
  };

  static List<PickerOption> objects() => const [
    PickerOption('line/1', '初爻'),
    PickerOption('line/2', '二爻'),
    PickerOption('line/3', '三爻'),
    PickerOption('line/4', '四爻'),
    PickerOption('line/5', '五爻'),
    PickerOption('line/6', '上爻'),
    PickerOption('trigram/inner', '内卦'),
    PickerOption('trigram/outer', '外卦'),
    PickerOption('hexagram/base', '本卦'),
    PickerOption('hexagram/changed', '变卦'),
  ];

  static List<PickerOption> objectChoices() => [
    ...objects(),
    ...dynamicObjects(),
  ];

  static List<PickerOption> dynamicObjects() => DynamicObjectCatalog.all
      .map((item) => PickerOption(item.selectorId, item.displayName))
      .toList();

  static List<PickerOption> dynamicParameters(String selectorId) {
    if (selectorId == 'dynamic.line.by_spirit') {
      return values('six_spirits');
    }
    throw ArgumentError('动态对象没有可选参数: $selectorId');
  }
}
