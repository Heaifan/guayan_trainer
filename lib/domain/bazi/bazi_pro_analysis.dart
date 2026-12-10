/// 专业细盘扩展分析：流通、宫位、截脚盖头与旺相休囚死（纯 Dart，零 Flutter 依赖）。
library;

import '../di_zhi.dart';
import '../wu_xing.dart';
import 'bazi_models.dart';
import 'bazi_relations.dart';
import 'bazi_relations_engine.dart';

class BaziProAnalysis {
  BaziProAnalysis._();

  /// 盖头（天干克地支）/ 截脚（地支克天干）。
  static String? stemBranchTag(BaziPillar p) {
    if (p.gan.wuXing.controls == p.zhi.wuXing) return '盖头';
    if (p.zhi.wuXing.controls == p.gan.wuXing) return '截脚';
    return null;
  }

  /// 月令五行旺相休囚死列表。
  static List<(WuXing, String)> seasonStates(DiZhi monthZhi) {
    final m = monthZhi.wuXing;
    return [
      (m, '旺'),
      (m.generates, '相'),
      (m.generatedBy, '休'),
      (m.controlledBy, '囚'),
      (m.controls, '死'),
    ];
  }

  /// 五行流通连线（顺生实线 + 相克阻滞虚线）。
  static List<BaziRelation> liuTongLinks(List<BaziPillar> pillars) {
    final res = <BaziRelation>[];
    final n = pillars.length;
    bool hasLuck(int i, int j) => _isLuck(pillars[i]) || _isLuck(pillars[j]);

    void addPair(
      BaziRelationScope scope,
      int i,
      int j,
      WuXing a,
      WuXing b,
      String la,
      String lb,
    ) {
      if (a.generates == b) {
        res.add(BaziRelation(
          id: 'lt_${scope.name}_s_${i}_$j',
          scope: scope,
          category: BaziRelationCategory.he,
          kind: '顺生',
          label: '$la${a.label}→生$lb${b.label}',
          pillarIndices: [i, j],
          involvesLuck: hasLuck(i, j),
          isDirectional: true,
        ));
      } else if (a.controls == b) {
        res.add(BaziRelation(
          id: 'lt_${scope.name}_k_${i}_$j',
          scope: scope,
          category: BaziRelationCategory.ke,
          kind: '阻克',
          label: '$la${a.label}→克$lb${b.label}',
          pillarIndices: [i, j],
          involvesLuck: hasLuck(i, j),
          isDirectional: true,
          isDashed: true,
        ));
      }
    }

    for (var i = 0; i < n; i++) {
      for (var j = 0; j < n; j++) {
        if (i == j) continue;
        addPair(BaziRelationScope.stem, i, j, pillars[i].gan.wuXing, pillars[j].gan.wuXing, pillars[i].gan.label, pillars[j].gan.label);
        addPair(BaziRelationScope.branch, i, j, pillars[i].zhi.wuXing, pillars[j].zhi.wuXing, pillars[i].zhi.label, pillars[j].zhi.label);
      }
    }
    return res;
  }

  /// 流通文字解析：指出顺生通路、交战阻滞点与缺失通关五行。
  static String liuTongSummary(List<BaziPillar> pillars) {
    final links = liuTongLinks(pillars);
    final flows = links.where((r) => r.kind == '顺生').map((r) => r.label).toSet();
    final blocks = links.where((r) => r.kind == '阻克').map((r) => r.label).toSet();
    final present = <WuXing>{
      for (final p in pillars) ...[p.gan.wuXing, p.zhi.wuXing],
    };
    final missing = WuXing.values.where((w) => !present.contains(w)).map((w) => w.label).toList();
    final flowText = flows.isEmpty ? '本局相邻明干支暂无直接顺生' : '顺生通路：${flows.take(4).join('、')}';
    final blockText = blocks.isEmpty ? '无明显克战阻滞' : '交战阻滞：${blocks.take(4).join('、')}';
    final missText = missing.isEmpty ? '明面五行俱全' : '明面缺【${missing.join('、')}】，可作通关/调候参考';
    return '$flowText；$blockText。$missText。';
  }

  /// 宫位互动关系（将干支合冲刑害映射至年祖上/月父母/日配偶/时子女/岁运）。
  static List<BaziRelation> gongWeiLinks(List<BaziPillar> pillars) {
    final base = BaziRelationsEngine.analyze(pillars);
    return [
      for (final r in base)
        if (r.category != BaziRelationCategory.ke)
          BaziRelation(
            id: 'gw_${r.id}',
            scope: r.scope,
            category: r.category,
            kind: r.kind,
            label: '${r.pillarIndices.map((i) => _palaceName(pillars[i].role)).join('·')}(${r.kind})',
            pillarIndices: r.pillarIndices,
            involvesLuck: r.involvesLuck,
            isDirectional: r.isDirectional,
            isDashed: r.isDashed,
          ),
    ];
  }

  /// 宫位文字解析：解释四柱宫位含义及当前冲合落点。
  static String gongWeiSummary(List<BaziPillar> pillars) {
    final links = gongWeiLinks(pillars);
    const intro = '四柱宫位：年(祖上/早年)、月(父母/青年事业)、日支(配偶宫)、时(子女/晚年)。';
    if (links.isEmpty) return '$intro 原局各宫位相对平和。';
    final highlights = links.take(4).map((r) => r.label).join('；');
    return '$intro 本局宫位联动：$highlights。';
  }

  static String _palaceName(PillarRole r) => switch (r) {
    PillarRole.year => '年(祖上)',
    PillarRole.month => '月(父母)',
    PillarRole.day => '日(配偶)',
    PillarRole.hour => '时(子女)',
    PillarRole.daYun => '大运',
    PillarRole.liuNian => '流年',
    PillarRole.liuYue => '流月',
  };

  static bool _isLuck(BaziPillar p) =>
      p.role == PillarRole.daYun || p.role == PillarRole.liuNian || p.role == PillarRole.liuYue;
}
