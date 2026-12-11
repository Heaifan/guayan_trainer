import '../../casting/twelve_stages.dart';
import 'natural_query.dart';
import 'natural_rule.dart';
import '../../tian_gan.dart';
import '../vocabulary/nayin_catalog.dart';

/// 编辑器当前能直接选择并由引擎执行的对象。
final naturalObjectOptions = <(String, String, String)>[
  ('position', '1', '初爻'),
  ('position', '2', '二爻'),
  ('position', '3', '三爻'),
  ('position', '4', '四爻'),
  ('position', '5', '五爻'),
  ('position', '6', '上爻'),
  ('shi_ying', 'shi', '世爻'),
  ('shi_ying', 'ying', '应爻'),
  ('trigram_side', 'inner', '内卦'),
  ('trigram_side', 'outer', '外卦'),
  for (final trigram in const ['乾', '兑', '离', '震', '巽', '坎', '艮', '坤'])
    ('trigram', trigram, '八卦 $trigram卦'),
  ('relative', 'relative.parent', '父母爻'),
  ('relative', 'relative.brother', '兄弟爻'),
  ('relative', 'relative.child', '子孙爻'),
  ('relative', 'relative.wife', '妻财爻'),
  ('relative', 'relative.officer', '官鬼爻'),
  ('spirit', 'spirit.qing_long', '青龙爻'),
  ('spirit', 'spirit.zhu_que', '朱雀爻'),
  ('spirit', 'spirit.gou_chen', '勾陈爻'),
  ('spirit', 'spirit.teng_she', '螣蛇爻'),
  ('spirit', 'spirit.bai_hu', '白虎爻'),
  ('spirit', 'spirit.xuan_wu', '玄武爻'),
  ('branch', '子', '地支 子水'),
  ('branch', '丑', '地支 丑土'),
  ('branch', '寅', '地支 寅木'),
  ('branch', '卯', '地支 卯木'),
  ('branch', '辰', '地支 辰土'),
  ('branch', '巳', '地支 巳火'),
  ('branch', '午', '地支 午火'),
  ('branch', '未', '地支 未土'),
  ('branch', '申', '地支 申金'),
  ('branch', '酉', '地支 酉金'),
  ('branch', '戌', '地支 戌土'),
  ('branch', '亥', '地支 亥水'),
  ('state', 'xun_kong', '旬空'),
  ('state', 'yue_po', '月破'),
  ('state', 'ri_po', '日破'),
  ('state', 'yue_he', '月合'),
  ('state', 'ri_he', '日合'),
  ('state', 'he_ban', '合绊'),
  ('state', 'an_dong', '暗动'),
  ('state', 'lin_yue', '临月'),
  ('state', 'lin_ri', '临日'),
  ('state', 'in_tomb', '入库'),
  ('state', 'chu_ku', '出库'),
  ('state', 'fu_ku', '父母库'),
  ('state', 'xiong_ku', '兄弟库'),
  ('state', 'zi_ku', '子孙库'),
  ('state', 'cai_ku', '妻财库'),
  ('state', 'gui_ku', '官鬼库'),
  ('state', 'wang', '旺'),
  ('state', 'xiang', '相'),
  ('state', 'xiu', '休'),
  ('state', 'qiu', '囚'),
  ('state', 'si', '死'),
  ('state', 'chu_fu', '出伏'),
  ('state', 'in_san_he', '三合'),
  ('state', 'san_he_mu', '三合木局'),
  ('state', 'san_he_shui', '三合水局'),
  ('state', 'san_he_huo', '三合火局'),
  ('state', 'san_he_jin', '三合金局'),
  ('state', 'in_san_xing', '三刑'),
  ('state', 'fu_yin', '伏吟'),
  ('state', 'fan_yin', '反吟'),
  for (final stage in TwelveStage.values)
    ('state', stage.stateKey, '长生·${stage.label}'),
  ('movement', 'moving', '动爻'),
  ('movement', 'still', '静爻'),
  for (final gan in TianGan.values)
    ('stem', gan.label, '天干 ${gan.label}${gan.wuXing.label}'),
  for (final element in ['木', '火', '土', '金', '水'])
    ('element', element, '五行 $element'),
  for (final element in ['木', '火', '土', '金', '水'])
    ('missing_element', element, '主卦无$element'),
  for (final trigram in const ['乾', '坎', '艮', '震', '离', '兑', '坤', '巽'])
    ('guashen_palace', trigram, '卦身临$trigram宫'),
  for (final trigram in const ['乾', '坎', '艮', '震', '离', '兑', '坤', '巽'])
    ('palace', trigram, '本卦$trigram宫'),
  ('hexagram_type', 'ba_chun', '八纯卦'),
  ('hexagram_type', 'you_hun', '游魂卦'),
  ('hexagram_type', 'gui_hun', '归魂卦'),
  ('hexagram_type', 'you_hun_to_gui_hun', '游魂变归魂'),
  ('hexagram_type', 'liu_he', '六合卦'),
  ('hexagram_type', 'quiet', '六爻安静'),
  for (final item in NaYinCatalog.all) ('nayin', item.name, '纳音 ${item.name}'),
];

String naturalObjectLabel(NaturalQuery query) {
  if (query is OrderedTrigram) {
    return '${query.side == 'inner' ? '内卦' : '外卦'} ${query.branches.map((branch) => naturalObjectOptions.where((item) => item.$1 == 'branch' && item.$2 == branch).first.$3).join(' ')}';
  }
  if (query is ReferencedObjects) {
    return '引用 ${query.ruleId} / ${query.outputId}';
  }
  if (query is! FindObjects) return '组合条件';
  final label = naturalObjectOptions
      .where((item) => item.$1 == query.field && item.$2 == query.value)
      .firstOrNull;
  final base = label?.$3 ?? '${query.field} ${query.value}';
  final scope = switch (query.scope) {
    'base' => ' 本爻',
    'changed' => ' 变爻',
    'hidden' => ' 伏神',
    'inner' => ' 仅内卦',
    'outer' => ' 仅外卦',
    _ => '',
  };
  final filters = query.filters.map(naturalFilterLabel).join(' ');
  return '$base$scope${filters.isEmpty ? '' : ' $filters'}';
}

String naturalFilterLabel(ObjectFilter filter) {
  final change = switch (filter.value) {
    'hua_jin' => '化进',
    'hua_tui' => '化退',
    'hua_jue' => '化绝',
    'hui_tou_sheng' => '回头生',
    'hui_tou_ke' => '回头克',
    'hui_tou_chong' => '回头冲',
    'hui_tou_he' => '回头合',
    _ => null,
  };
  final match = naturalObjectOptions
      .where((item) => item.$1 == filter.field && item.$2 == filter.value)
      .firstOrNull;
  return '${filter.negated ? '非 ' : ''}${change ?? match?.$3 ?? '${filter.field} ${filter.value}'}';
}

String naturalQueryText(
  NaturalQuery query, {
  Map<String, String> outputNames = const {},
}) {
  switch (query) {
    case FindObjects():
      return naturalObjectLabel(query);
    case OrderedTrigram():
      return naturalObjectLabel(query);
    case ReferencedObjects(:final ruleId, :final outputId):
      return '引用 ${outputNames['$ruleId:$outputId'] ?? outputId}';
    case AnyObjects(:final items):
      final parts = [
        for (final item in items) naturalQueryText(item, outputNames: outputNames),
      ];
      return parts.join(' 或 ');
    case AllObjects(:final items):
      final parts = [
        for (final item in items)
          item is AnyObjects
              ? '(${naturalQueryText(item, outputNames: outputNames)})'
              : naturalQueryText(item, outputNames: outputNames),
      ];
      return parts.join(' 且 ');
    case ObjectRelation(:final source, :final action, :final target):
      final src = source is AnyObjects || source is AllObjects
          ? '(${naturalQueryText(source, outputNames: outputNames)})'
          : naturalQueryText(source, outputNames: outputNames);
      final dst = target is AnyObjects || target is AllObjects
          ? '(${naturalQueryText(target, outputNames: outputNames)})'
          : naturalQueryText(target, outputNames: outputNames);
      return '$src $action $dst';
  }
}

String naturalRuleSummary(
  NaturalRule rule, {
  Map<String, String> outputNames = const {},
}) {
  final cond = naturalQueryText(rule.condition, outputNames: outputNames);
  final out = rule.outputs.map((o) => o.name).join('、');
  return '若 $cond 则 $out';
}
