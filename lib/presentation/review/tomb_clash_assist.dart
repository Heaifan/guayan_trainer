import '../../domain/relation_endpoint.dart';
import '../../domain/relation_type.dart';
import '../../domain/relations/relation_record.dart';
import 'month_day_special_relations.dart';
import 'tomb_relations.dart';

/// 当筛选“库”时，辅助找出导致“出库”的冲线（不计入库数量，仅辅助显示）。
({List<RelationRecord> records, List<MonthDaySpecialLink> monthDayLinks})
findTombClashAssist({
  required List<TombLink> visibleTombs,
  required List<RelationRecord> allRecords,
  required List<MonthDaySpecialLink> allMonthDayLinks,
  required Set<int> movingPositions,
}) {
  final outTombs = [for (final t in visibleTombs) if (t.isOut) t];
  if (outTombs.isEmpty) {
    return (records: const [], monthDayLinks: const []);
  }

  final targetEndpoints = <YaoEndpoint>{};
  var needMonthChong = false;
  var needDayChong = false;
  for (final t in outTombs) {
    targetEndpoints.add(YaoEndpoint(t.sourceScope, t.sourcePosition));
    if (t.targetScope != null && t.targetPosition != null) {
      targetEndpoints.add(YaoEndpoint(t.targetScope!, t.targetPosition!));
    }
    if (t.targetIsMonth) needMonthChong = true;
    if (t.targetIsDay) needDayChong = true;
  }

  final assistMonthDay = <MonthDaySpecialLink>[
    for (final link in allMonthDayLinks)
      if (link.isChong &&
          (targetEndpoints.contains(
                YaoEndpoint(link.targetScope, link.targetPosition),
              ) ||
              (needMonthChong &&
                  link.isMonth &&
                  movingPositions.contains(link.targetPosition)) ||
              (needDayChong &&
                  !link.isMonth &&
                  movingPositions.contains(link.targetPosition))))
        link,
  ];

  final assistRecords = <RelationRecord>[];
  for (final r in allRecords) {
    final type = r.relationType;
    if (type != RelationType.liuChong && type != RelationType.huiTouChong) {
      continue;
    }
    final from = r.fromRef;
    final to = r.toRef;
    if (from is! YaoEndpoint || to is! YaoEndpoint) continue;
    final touchesTarget =
        targetEndpoints.contains(from) || targetEndpoints.contains(to);
    if (!touchesTarget) continue;
    if (type == RelationType.huiTouChong ||
        movingPositions.contains(from.position) ||
        movingPositions.contains(to.position)) {
      assistRecords.add(r);
    }
  }

  return (records: assistRecords, monthDayLinks: assistMonthDay);
}
