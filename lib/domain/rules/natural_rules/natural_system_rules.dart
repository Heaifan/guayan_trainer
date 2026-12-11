import 'natural_query.dart';
import 'natural_rule.dart';

/// 统一到新规则引擎的内置系统判法。
class NaturalSystemRules {
  const NaturalSystemRules._();

  static List<NaturalRule> common() => [
    _stateRule('common.state.xun_kong', '旬空', 'xun_kong'),
    _stateRule('common.state.yue_po', '月破', 'yue_po'),
    _stateRule('common.state.ri_po', '日破', 'ri_po'),
    _stateRule('common.state.in_tomb', '入库', 'in_tomb'),
    _stateRule('common.state.chu_ku', '出库', 'chu_ku'),
    _stateRule('common.state.wang', '月令旺', 'wang'),
    _stateRule('common.state.xiang', '月令相', 'xiang'),
    _stateRule('common.state.xiu', '月令休', 'xiu'),
    _stateRule('common.state.qiu', '月令囚', 'qiu'),
    _stateRule('common.state.si', '月令死', 'si'),
    _stateRule('common.state.in_san_he', '三合', 'in_san_he'),
    _stateRule('common.state.san_he_mu', '三合木局', 'san_he_mu'),
    _stateRule('common.state.san_he_shui', '三合水局', 'san_he_shui'),
    _stateRule('common.state.san_he_huo', '三合火局', 'san_he_huo'),
    _stateRule('common.state.san_he_jin', '三合金局', 'san_he_jin'),
    _stateRule('common.state.fu_ku', '父母库', 'fu_ku'),
    _stateRule('common.state.xiong_ku', '兄弟库', 'xiong_ku'),
    _stateRule('common.state.zi_ku', '子孙库', 'zi_ku'),
    _stateRule('common.state.cai_ku', '妻财库', 'cai_ku'),
    _stateRule('common.state.gui_ku', '官鬼库', 'gui_ku'),
    _stateRule('common.state.chu_fu', '出伏', 'chu_fu', scope: 'hidden'),
    _stateRule('common.state.fu_yin', '伏吟', 'fu_yin'),
    _stateRule('common.state.fan_yin', '反吟', 'fan_yin'),
  ];
}

NaturalRule _stateRule(
  String id,
  String label,
  String stateValue, {
  String scope = 'base',
}) => NaturalRule(
  id: id,
  title: label,
  condition: FindObjects(field: 'state', value: stateValue, scope: scope),
  outputs: [NaturalOutput(id: stateValue, name: label)],
);
