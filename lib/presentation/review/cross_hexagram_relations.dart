import '../../domain/casting/cast_chart.dart';
import '../../domain/di_zhi.dart';
import '../../domain/hexagram_case.dart';
import '../../domain/relation_endpoint.dart';
import '../../domain/relation_instance.dart';
import '../../domain/relation_rules/rule_support.dart';
import '../../domain/relation_type.dart';

/// 明易体系跨卦关系（主卦 ↔ 变卦，非同位）：
/// - 冲合：变卦静爻与动爻均可与主卦爻发生六冲、六合；
/// - 生克：主卦与变卦之间不跨位生克（仅保留同位回头生克）。
List<RelationInstance> crossHexagramRelations(
  HexagramCase c,
  CastChart chart,
) {
  if (chart.changed == null) return const [];
  final out = <RelationInstance>[];
  for (var i = 1; i <= 6; i++) {
    final origZhi = chart.lineAt(i).branch;
    for (var j = 1; j <= 6; j++) {
      if (i == j) continue;
      final chgZhi = chart.lineAt(j).changedBranch;
      if (chgZhi == null) continue;
      _addChongHe(
        out,
        c,
        origZhi,
        chgZhi,
        originalYao(i),
        changedYao(j),
      );
    }
  }
  return out;
}

void _addChongHe(
  List<RelationInstance> out,
  HexagramCase c,
  DiZhi origZhi,
  DiZhi chgZhi,
  YaoEndpoint origRef,
  YaoEndpoint chgRef,
) {
  if (origZhi.chong == chgZhi) {
    out.add(
      systemRelation(
        c: c,
        type: RelationType.liuChong,
        ruleId: SystemRuleIds.liuChong,
        source: origRef,
        target: chgRef,
      ),
    );
  }
  if (origZhi.he == chgZhi) {
    out.add(
      systemRelation(
        c: c,
        type: RelationType.liuHe,
        ruleId: SystemRuleIds.liuHe,
        source: origRef,
        target: chgRef,
      ),
    );
  }
}
