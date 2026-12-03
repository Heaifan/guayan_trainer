import '../../domain/relation_endpoint.dart';
import '../../domain/relation_type.dart';
import '../../domain/relations/relation_record.dart';
import '../review/fuyin_fanyin_relations.dart';
import '../review/hua_jue_relations.dart';
import '../review/jin_tui_shen.dart';
import '../review/review_page_state.dart';
import '../review/sanhe_relations.dart';
import '../review/tomb_relations.dart';
import '../review/xing_hai_relations.dart';

/// 将审卦页新增的库、三合、进退、化绝、伏反吟、刑害投影为关系页台账记录。
List<RelationRecord> projectExtraReviewRecords(ReviewPageState? state) {
  if (state == null) return const [];
  final out = <RelationRecord>[];

  final tombs = computeTombLinks(state);
  for (var i = 0; i < tombs.length; i++) {
    final t = tombs[i];
    final from = YaoEndpoint(t.sourceScope, t.sourcePosition);
    final to = t.targetIsMonth
        ? const MonthEndpoint()
        : t.targetIsDay
        ? const DayEndpoint()
        : YaoEndpoint(t.targetScope!, t.targetPosition!);
    out.add(RelationRecord.state(
      id: 'extra:tomb:$i:${t.sourceScope.name}:${t.sourcePosition}',
      sourceKind: RelationSourceKind.fact,
      stateType: t.isOut ? RelationStateType.outTomb : RelationStateType.inTomb,
      participants: [from, to],
      title: t.label,
      category: '库',
      evidence: ['明易入库/出库判定：${t.label}'],
    ));
  }

  for (final s in computeSanHeLinks(state)) {
    final members = [
      for (final m in s.members) YaoEndpoint(m.scope, m.position),
    ];
    out.add(RelationRecord.relation(
      id: 'extra:sanhe:${s.element.name}',
      sourceKind: RelationSourceKind.fact,
      relationType: RelationType.liuHe,
      fromRef: members.first,
      toRef: s.shiPosition == null
          ? members.last
          : YaoEndpoint(LineScope.original, s.shiPosition!),
      title: s.detailLabel,
      category: '三合',
      evidence: ['三合局（${s.branchesLabel}），不含空破'],
    ));
  }

  for (final jt in computeJinTuiLinks(state).values) {
    final from = YaoEndpoint(LineScope.original, jt.position);
    final to = YaoEndpoint(LineScope.changed, jt.position);
    out.add(RelationRecord.relation(
      id: 'extra:jintui:${jt.position}',
      sourceKind: RelationSourceKind.fact,
      relationType: RelationType.dongBian,
      fromRef: from,
      toRef: to,
      title: jt.detailLabel,
      category: '进退',
      evidence: ['动变专项：${jt.detailLabel}'],
    ));
  }

  for (final hj in computeHuaJueLinks(state).values) {
    final from = YaoEndpoint(LineScope.original, hj.position);
    final to = YaoEndpoint(LineScope.changed, hj.position);
    out.add(RelationRecord.state(
      id: 'extra:huajue:${hj.position}',
      sourceKind: RelationSourceKind.fact,
      stateType: RelationStateType.growth,
      participants: [from, to],
      title: hj.detailLabel,
      category: '化绝',
      evidence: ['水土同宫十二长生：${hj.detailLabel}'],
    ));
  }

  for (final ff in computeFuFanYinLinks(state)) {
    final participants = [
      for (final p in ff.positions) YaoEndpoint(LineScope.original, p),
    ];
    out.add(RelationRecord.state(
      id: 'extra:fufanyin:${ff.kind.name}:${ff.scope.name}',
      sourceKind: RelationSourceKind.fact,
      stateType: RelationStateType.movement,
      participants: participants,
      title: ff.label,
      category: '伏反吟',
      evidence: ['卦象结构：${ff.label}'],
    ));
  }

  final xingHais = computeXingHaiLinks(state);
  for (var i = 0; i < xingHais.length; i++) {
    final xh = xingHais[i];
    final from = YaoEndpoint(LineScope.original, xh.posA);
    final to = YaoEndpoint(LineScope.original, xh.posB);
    out.add(RelationRecord.relation(
      id: 'extra:xinghai:$i:${xh.posA}:${xh.posB}',
      sourceKind: RelationSourceKind.fact,
      relationType: RelationType.ke,
      fromRef: from,
      toRef: to,
      title: xh.label,
      category: '刑害',
      evidence: ['地支两两相见：${xh.label}'],
    ));
  }

  return out;
}
