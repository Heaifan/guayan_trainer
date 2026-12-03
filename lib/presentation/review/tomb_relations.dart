import '../../domain/di_zhi.dart';
import '../../domain/relation_endpoint.dart';
import '../../domain/relation_instance.dart';
import '../../domain/relation_type.dart';
import '../../domain/wu_xing.dart';
import 'review_page_state.dart';

class TombLink {
  const TombLink({
    required this.sourceScope,
    required this.sourcePosition,
    required this.targetIsMonth,
    required this.targetIsDay,
    required this.targetScope,
    required this.targetPosition,
    required this.isOut,
    required this.label,
  });

  final LineScope sourceScope;
  final int sourcePosition;
  final bool targetIsMonth;
  final bool targetIsDay;
  final LineScope? targetScope;
  final int? targetPosition;
  final bool isOut;
  final String label;
}

/// 明易特殊生克排除：丑土不生申酉金，辰土不克亥子水。
bool isMingyiExcludedShengKe(
  RelationInstance relation,
  DiZhi? Function(RelationEndpoint endpoint) branchOf,
) {
  final type = relation.type;
  if (type != RelationType.sheng &&
      type != RelationType.ke &&
      type != RelationType.huiTouSheng &&
      type != RelationType.huiTouKe) {
    return false;
  }
  final from = branchOf(relation.source);
  final to = branchOf(relation.target);
  if (from == null || to == null) return false;
  if ((type == RelationType.sheng || type == RelationType.huiTouSheng) &&
      from == DiZhi.chou &&
      (to == DiZhi.shen || to == DiZhi.you)) {
    return true;
  }
  if ((type == RelationType.ke || type == RelationType.huiTouKe) &&
      from == DiZhi.chen &&
      (to == DiZhi.hai || to == DiZhi.zi)) {
    return true;
  }
  return false;
}

/// 明易《入库秘籍》《出库秘籍》：
/// - 土不入库；仅 水→辰、火→戌、金→丑、木→未；
/// - 静爻（含变卦静爻）可入动爻库、变爻库、月库、日库；
/// - 动爻只入自己同位变爻库，不入日月库及其他变爻库；
/// - 爻不入空库；
/// - 出库：库逢冲 / 爻逢冲 / 爻临日。
List<TombLink> computeTombLinks(ReviewPageState state) {
  final monthZhi = _pillarZhi(state.monthPillar);
  final dayZhi = _pillarZhi(state.dayPillar);
  final activeBranches = _activeClashingBranches(state, monthZhi, dayZhi);

  final endpoints = <({
    LineScope scope,
    int pos,
    DiZhi zhi,
    bool isMoving,
    bool isChanged,
    bool isVoid,
  })>[];

  for (final line in state.lines) {
    final moving = line.movementType.isMoving;
    final origZhi = line.branch == null ? null : DiZhi.tryFromLabel(line.branch!);
    if (origZhi != null) {
      endpoints.add((
        scope: LineScope.original,
        pos: line.position,
        zhi: origZhi,
        isMoving: moving,
        isChanged: false,
        isVoid: line.isVoid,
      ));
    }
    final changed = line.changed;
    final chgBranch = changed?.earthlyBranch;
    final chgZhi = chgBranch == null ? null : DiZhi.tryFromLabel(chgBranch);
    if (chgZhi != null) {
      endpoints.add((
        scope: LineScope.changed,
        pos: line.position,
        zhi: chgZhi,
        isMoving: moving,
        isChanged: true,
        isVoid: changed!.isVoid,
      ));
    }
  }

  final out = <TombLink>[];
  for (final src in endpoints) {
    final tombZhi = _tombOf(src.zhi.wuXing);
    if (tombZhi == null) continue;
    // 动爻变出的变爻不入其他库；主卦动爻只入同位变爻库。
    if (src.isChanged && src.isMoving) continue;

    final isStatic = !src.isMoving;
    if (isStatic) {
      if (monthZhi == tombZhi) {
        final isOut = _isOut(src.zhi, tombZhi, dayZhi, activeBranches);
        out.add(_monthDayLink(src.scope, src.pos, isMonth: true, isOut: isOut));
      }
      if (dayZhi == tombZhi) {
        final isOut = _isOut(src.zhi, tombZhi, dayZhi, activeBranches);
        out.add(_monthDayLink(src.scope, src.pos, isMonth: false, isOut: isOut));
      }
    }

    for (final dst in endpoints) {
      if (dst.isVoid || dst.zhi != tombZhi) continue;
      if (dst.scope == src.scope && dst.pos == src.pos) continue;

      final canEnter = isStatic
          ? (dst.isMoving) // 动爻或动爻变出之变爻（二者均 isMoving == true）
          : (!src.isChanged && dst.isChanged && dst.pos == src.pos);
      if (!canEnter) continue;

      final isOut = _isOut(src.zhi, tombZhi, dayZhi, activeBranches);
      out.add(
        TombLink(
          sourceScope: src.scope,
          sourcePosition: src.pos,
          targetIsMonth: false,
          targetIsDay: false,
          targetScope: dst.scope,
          targetPosition: dst.pos,
          isOut: isOut,
          label: isOut ? '出库' : '入库',
        ),
      );
    }
  }
  return out;
}

TombLink _monthDayLink(
  LineScope scope,
  int pos, {
  required bool isMonth,
  required bool isOut,
}) => TombLink(
  sourceScope: scope,
  sourcePosition: pos,
  targetIsMonth: isMonth,
  targetIsDay: !isMonth,
  targetScope: null,
  targetPosition: null,
  isOut: isOut,
  label: isOut ? '出库' : '入库',
);

bool _isOut(
  DiZhi yaoZhi,
  DiZhi tombZhi,
  DiZhi? dayZhi,
  Set<DiZhi> activeBranches,
) {
  if (dayZhi != null && yaoZhi == dayZhi) return true; // 爻临日
  if (activeBranches.contains(tombZhi.chong)) return true; // 库逢冲
  if (activeBranches.contains(yaoZhi.chong)) return true; // 爻逢冲
  return false;
}

Set<DiZhi> _activeClashingBranches(
  ReviewPageState state,
  DiZhi? monthZhi,
  DiZhi? dayZhi,
) {
  final set = <DiZhi>{?monthZhi, ?dayZhi};
  for (final line in state.lines) {
    if (!line.movementType.isMoving) continue;
    final ob = line.branch == null ? null : DiZhi.tryFromLabel(line.branch!);
    if (ob != null) set.add(ob);
    final cb = line.changed?.earthlyBranch == null
        ? null
        : DiZhi.tryFromLabel(line.changed!.earthlyBranch!);
    if (cb != null) set.add(cb);
  }
  return set;
}

DiZhi? _tombOf(WuXing wuXing) => switch (wuXing) {
  WuXing.shui => DiZhi.chen,
  WuXing.huo => DiZhi.xu,
  WuXing.jin => DiZhi.chou,
  WuXing.mu => DiZhi.wei,
  WuXing.tu => null,
};

DiZhi? _pillarZhi(String? pillar) {
  if (pillar == null || pillar.isEmpty) return null;
  for (final zhi in DiZhi.values) {
    if (pillar.contains(zhi.label)) return zhi;
  }
  return null;
}
