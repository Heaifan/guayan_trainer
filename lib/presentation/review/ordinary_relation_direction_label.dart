import '../../domain/di_zhi.dart';
import '../../domain/relation_endpoint.dart';
import '../../domain/relation_type.dart';
import '../../domain/relations/relation_record.dart';
import 'review_page_state.dart';

String? ordinaryRelationDirectionLabel(
  RelationRecord record,
  ReviewPageState state,
) {
  final type = record.relationType;
  final source = record.fromRef;
  final target = record.toRef;
  if (type == null ||
      (type != RelationType.sheng && type != RelationType.ke) ||
      source is! YaoEndpoint ||
      target is! YaoEndpoint) {
    return null;
  }
  final fromElement = _elementFor(source, state);
  final toElement = _elementFor(target, state);
  if (fromElement == null || toElement == null) return null;
  return '$fromElement → $toElement · $fromElement${type.displayName}$toElement';
}

String ordinaryRelationChipLabel(RelationRecord record, ReviewPageState state) {
  final source = record.fromRef;
  final target = record.toRef;
  if (source is! YaoEndpoint || target is! YaoEndpoint) {
    return record.relationType?.displayName ?? record.title;
  }
  final direction = ordinaryRelationDirectionLabel(record, state);
  if (direction == null) {
    return record.relationType?.displayName ?? record.title;
  }
  return '${_position(source.position)}→${_position(target.position)} $direction';
}

String? _elementFor(YaoEndpoint endpoint, ReviewPageState state) {
  for (final line in state.lines) {
    if (line.position != endpoint.position) continue;
    final branch = endpoint.scope == LineScope.changed
        ? line.changed?.earthlyBranch
        : line.branch;
    return branch == null ? null : DiZhi.tryFromLabel(branch)?.wuXing.label;
  }
  return null;
}

String _position(int position) => switch (position) {
  1 => '初',
  2 => '二',
  3 => '三',
  4 => '四',
  5 => '五',
  6 => '上',
  _ => '$position',
};
