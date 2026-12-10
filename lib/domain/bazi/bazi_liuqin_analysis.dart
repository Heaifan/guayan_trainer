/// 八字男女命六亲定位与生克聚焦分析（纯 Dart，零 Flutter 依赖）。
library;

import '../tian_gan.dart';
import '../wu_xing.dart';
import 'bazi_models.dart';
import 'bazi_relations.dart';
import 'bazi_ten_gods.dart';

class BaziLiuQinResult {
  const BaziLiuQinResult({
    required this.highlightedPillars,
    required this.relations,
    required this.summary,
  });

  final Set<int> highlightedPillars;
  final List<BaziRelation> relations;
  final String summary;
}

class BaziLiuQinAnalysis {
  BaziLiuQinAnalysis._();

  static List<String> relativeOptions(BaziGender gender) => gender == BaziGender.male
      ? const ['父', '母', '妻', '子女', '兄弟']
      : const ['父', '母', '夫', '子女', '兄弟'];

  static BaziLiuQinResult focus({
    required List<BaziPillar> pillars,
    required BaziGender gender,
    required String relative,
    required TianGan dayMaster,
  }) {
    final targetGods = _tenGodsForRelative(gender, relative);
    final starElem = _starElement(dayMaster, gender, relative);
    final stemHits = <int>{};
    final branchHits = <int>{};
    final hitNotes = <String>[];

    for (var i = 0; i < pillars.length; i++) {
      final p = pillars[i];
      final ganGod = tenGodOf(dayMaster, p.gan);
      if (p.role != PillarRole.day && targetGods.contains(ganGod)) {
        stemHits.add(i);
        hitNotes.add('${p.role.label}干${p.gan.label}(${ganGod.label})');
      }
      final hiddenMatches = p.hiddenStems.where((h) => targetGods.contains(h.tenGod)).toList();
      if (hiddenMatches.isNotEmpty) {
        branchHits.add(i);
        final desc = hiddenMatches.map((h) => '${h.gan.label}${h.tenGod.label}').join('、');
        hitNotes.add('${p.role.label}支${p.zhi.label}(藏$desc)');
      }
    }

    final hits = {...stemHits, ...branchHits};
    final links = <BaziRelation>[];
    final linkNotes = <String>[];

    // 1) 天干对该六亲星（或其五行）的直接生克
    for (final t in stemHits) {
      for (var s = 0; s < pillars.length; s++) {
        if (s == t) continue;
        final gS = pillars[s].gan;
        final gT = pillars[t].gan;
        final isLuck = _isLuck(pillars[s]) || _isLuck(pillars[t]);
        if (gS.wuXing.generates == gT.wuXing) {
          final lbl = '${gS.label}生$relative(${gT.label})';
          links.add(_rel('lq_sg_${s}_$t', BaziRelationScope.stem, BaziRelationCategory.he, '生$relative', lbl, [s, t], isLuck));
          linkNotes.add(lbl);
        } else if (gS.wuXing.controls == gT.wuXing) {
          final lbl = '${gS.label}克$relative(${gT.label})';
          links.add(_rel('lq_sc_${s}_$t', BaziRelationScope.stem, BaziRelationCategory.chong, '克$relative', lbl, [s, t], isLuck));
          linkNotes.add(lbl);
        }
      }
    }

    // 2) 藏星所在柱位地支间的合冲刑害（牵动六亲宫/库位）
    for (var i = 0; i < pillars.length; i++) {
      for (var j = i + 1; j < pillars.length; j++) {
        if (!branchHits.contains(i) && !branchHits.contains(j)) continue;
        final z1 = pillars[i].zhi;
        final z2 = pillars[j].zhi;
        final isLuck = _isLuck(pillars[i]) || _isLuck(pillars[j]);
        if (z1.chong == z2) {
          final lbl = '${z1.label}${z2.label}冲(动$relative位)';
          links.add(_rel('lq_bc_${i}_$j', BaziRelationScope.branch, BaziRelationCategory.chong, '冲动', lbl, [i, j], isLuck));
          linkNotes.add(lbl);
        } else if (z1.he == z2) {
          final lbl = '${z1.label}${z2.label}合($relative位)';
          links.add(_rel('lq_bh_${i}_$j', BaziRelationScope.branch, BaziRelationCategory.he, '合动', lbl, [i, j], isLuck));
          linkNotes.add(lbl);
        }
      }
    }

    final godNames = targetGods.map((g) => g.label).join('/');
    final posText = hitNotes.isEmpty ? '原局未见显星（以宫位参看）' : hitNotes.join('，');
    final relText = linkNotes.isEmpty ? '星位平和，无明显冲克' : linkNotes.join('；');
    final summary = '$relative星取【$godNames（${starElem.label}）】。命局定位：$posText。互动：$relText。';

    return BaziLiuQinResult(
      highlightedPillars: hits,
      relations: links,
      summary: summary,
    );
  }

  static BaziRelation _rel(
    String id,
    BaziRelationScope scope,
    BaziRelationCategory cat,
    String kind,
    String label,
    List<int> idx,
    bool isLuck,
  ) => BaziRelation(
    id: id,
    scope: scope,
    category: cat,
    kind: kind,
    label: label,
    pillarIndices: idx,
    involvesLuck: isLuck,
    isDirectional: cat != BaziRelationCategory.he || kind.startsWith('生'),
  );

  static WuXing _starElement(TianGan dm, BaziGender gender, String rel) => switch (rel) {
    '父' || '妻' => dm.wuXing.controls,
    '母' => dm.wuXing.generatedBy,
    '夫' => dm.wuXing.controlledBy,
    '子女' => gender == BaziGender.male ? dm.wuXing.controlledBy : dm.wuXing.generates,
    _ => dm.wuXing,
  };

  static Set<TenGod> _tenGodsForRelative(BaziGender gender, String rel) => switch (rel) {
    '父' => {TenGod.pianCai},
    '母' => {TenGod.zhengYin, TenGod.pianYin},
    '妻' => {TenGod.zhengCai, TenGod.pianCai},
    '夫' => {TenGod.zhengGuan, TenGod.qiSha},
    '子女' => gender == BaziGender.male
        ? {TenGod.zhengGuan, TenGod.qiSha}
        : {TenGod.shiShen, TenGod.shangGuan},
    _ => {TenGod.biJian, TenGod.jieCai},
  };

  static bool _isLuck(BaziPillar p) =>
      p.role == PillarRole.daYun || p.role == PillarRole.liuNian || p.role == PillarRole.liuYue;
}
