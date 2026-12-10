/// 八字干支关系判定引擎（纯 Dart，零 Flutter 依赖）。
library;

import '../di_zhi.dart';
import 'bazi_models.dart';
import 'bazi_relation_tables.dart';
import 'bazi_relations.dart';

class BaziRelationsEngine {
  BaziRelationsEngine._();

  static List<BaziRelation> analyze(List<BaziPillar> pillars) {
    final results = <BaziRelation>[];
    final n = pillars.length;
    bool hasLuck(List<int> idx) => idx.any(
      (i) =>
          pillars[i].role == PillarRole.daYun ||
          pillars[i].role == PillarRole.liuNian ||
          pillars[i].role == PillarRole.liuYue,
    );

    void add(
      BaziRelationScope s,
      BaziRelationCategory c,
      String kind,
      String label,
      List<int> idx, {
      bool directional = false,
      bool dashed = false,
    }) {
      results.add(
        BaziRelation(
          id: '${s.name}_${kind}_${idx.join('_')}_$label',
          scope: s,
          category: c,
          kind: kind,
          label: label,
          pillarIndices: idx,
          involvesLuck: hasLuck(idx),
          isDirectional: directional,
          isDashed: dashed,
        ),
      );
    }

    for (var i = 0; i < n; i++) {
      for (var j = i + 1; j < n; j++) {
        final g1 = pillars[i].gan;
        final g2 = pillars[j].gan;
        final he = baziStemHe(g1, g2);
        if (he != null) add(BaziRelationScope.stem, BaziRelationCategory.he, '五合', he, [i, j]);
        if (baziIsStemChong(g1, g2)) {
          add(BaziRelationScope.stem, BaziRelationCategory.chong, '相冲', '${g1.label}${g2.label}冲', [i, j]);
        } else if (g1.wuXing.controls == g2.wuXing) {
          add(BaziRelationScope.stem, BaziRelationCategory.ke, '相克', '${g1.label}克${g2.label}', [i, j], directional: true);
        } else if (g2.wuXing.controls == g1.wuXing) {
          add(BaziRelationScope.stem, BaziRelationCategory.ke, '相克', '${g2.label}克${g1.label}', [j, i], directional: true);
        }
      }
    }

    final fullTriads = <Set<DiZhi>>{};
    for (final (a, b, c, label, isHui) in baziTriads) {
      final ia = _indicesOf(pillars, a);
      final ib = _indicesOf(pillars, b);
      final ic = _indicesOf(pillars, c);
      if (ia.isNotEmpty && ib.isNotEmpty && ic.isNotEmpty) {
        fullTriads.add({a, b, c});
        add(BaziRelationScope.branch, BaziRelationCategory.he, isHui ? '三会' : '三合', label, [ia.first, ib.first, ic.first]..sort());
      }
    }

    final fullXing = <Set<DiZhi>>{};
    for (final (a, b, c, label) in baziThreeXing) {
      final ia = _indicesOf(pillars, a);
      final ib = _indicesOf(pillars, b);
      final ic = _indicesOf(pillars, c);
      if (ia.isNotEmpty && ib.isNotEmpty && ic.isNotEmpty) {
        fullXing.add({a, b, c});
        add(BaziRelationScope.branch, BaziRelationCategory.xingHaiPo, '三刑', label, [ia.first, ib.first, ic.first]..sort());
      }
    }

    for (var i = 0; i < n; i++) {
      for (var j = i + 1; j < n; j++) {
        final z1 = pillars[i].zhi;
        final z2 = pillars[j].zhi;
        if (z1.he == z2) {
          add(BaziRelationScope.branch, BaziRelationCategory.he, '六合', '${z1.label}${z2.label}合${baziLiuHeElement(z1, z2)}', [i, j]);
        }
        if (z1.chong == z2) {
          add(BaziRelationScope.branch, BaziRelationCategory.chong, '六冲', '${z1.label}${z2.label}冲', [i, j]);
        }
        if (baziIsAnHe(z1, z2)) {
          add(BaziRelationScope.branch, BaziRelationCategory.he, '暗合', '${z1.label}${z2.label}暗合', [i, j], dashed: true);
        }
        final ban = baziBanHeLabel(z1, z2, fullTriads);
        if (ban != null) {
          add(BaziRelationScope.branch, BaziRelationCategory.he, ban.$1, ban.$2, [i, j]);
        }
        final xing = baziPairXing(z1, z2, fullXing);
        if (xing != null) {
          add(BaziRelationScope.branch, BaziRelationCategory.xingHaiPo, '相刑', xing, [i, j]);
        }
        if (baziIsHai(z1, z2)) {
          add(BaziRelationScope.branch, BaziRelationCategory.xingHaiPo, '六害', '${z1.label}${z2.label}害', [i, j]);
        }
        if (baziIsPo(z1, z2)) {
          add(BaziRelationScope.branch, BaziRelationCategory.xingHaiPo, '相破', '${z1.label}${z2.label}破', [i, j]);
        }
      }
    }
    return results;
  }

  static List<int> _indicesOf(List<BaziPillar> pillars, DiZhi z) => [
    for (var i = 0; i < pillars.length; i++)
      if (pillars[i].zhi == z) i,
  ];
}
