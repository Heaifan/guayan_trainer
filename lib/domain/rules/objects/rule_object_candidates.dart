import '../facts/fact_snapshot.dart';
import '../facts/semantic_ref.dart';

/// 查找与一个对象积木匹配的实际对象；返回的身份可供后续关系判断复用。
List<SemanticRef> ruleObjectCandidates(
  FactSnapshot snapshot, {
  required String field,
  required String value,
  String scope = 'default',
}) {
  if (!const {
    'position',
    'relative',
    'spirit',
    'branch',
    'state',
    'movement',
    'stem',
    'element',
    'nayin',
    'shi_ying',
    'trigram',
    'missing_element',
    'guashen_palace',
    'hexagram_type',
    'palace',
  }.contains(field)) {
    throw ArgumentError.value(field, 'field');
  }
  if (!const {
    'default',
    'base',
    'changed',
    'hidden',
    'inner',
    'outer',
  }.contains(scope)) {
    throw ArgumentError.value(scope, 'scope');
  }
  bool inHalf(SemanticRef ref, bool inner) {
    if (ref.kind != 'line' &&
        ref.kind != 'changed_line' &&
        ref.kind != 'hidden_spirit') {
      return false;
    }
    final pos = int.tryParse(ref.key);
    return pos != null && (inner ? pos >= 1 && pos <= 3 : pos >= 4 && pos <= 6);
  }

  bool allows(SemanticRef ref) {
    if (field == 'missing_element' ||
        field == 'guashen_palace' ||
        field == 'hexagram_type' ||
        field == 'palace') {
      return ref.kind == 'hexagram' && ref.key == 'base';
    }
    if (field == 'trigram') {
      return switch (scope) {
        'inner' => ref.kind == 'trigram' && ref.key == 'inner',
        'outer' => ref.kind == 'trigram' && ref.key == 'outer',
        _ => ref.kind == 'trigram',
      };
    }
    return switch (scope) {
      'base' => ref.kind == 'line',
      'changed' => ref.kind == 'changed_line',
      'hidden' => ref.kind == 'hidden_spirit',
      'inner' => inHalf(ref, true),
      'outer' => inHalf(ref, false),
      _ =>
        ref.kind == 'line' ||
            ref.kind == 'changed_line' ||
            (const {'branch', 'stem', 'element', 'nayin'}.contains(field) &&
                ref.kind == 'calendar' &&
                (ref.key == 'month' || ref.key == 'day')),
    };
  }
  return snapshot.facts
      .where(
        (fact) =>
            fact.predicateId == field &&
            fact.value.value == value &&
            allows(fact.subject),
      )
      .map((fact) => fact.subject)
      .toSet()
      .toList(growable: false);
}

List<SemanticRef> referencedRuleCandidates(
  FactSnapshot snapshot, {
  required String ruleId,
  required String tagId,
}) {
  if (ruleId.isEmpty || tagId.isEmpty) throw ArgumentError('引用需要规则和取象');
  return snapshot.facts
      .where(
        (fact) =>
            fact.predicateId == 'has_tag_image' &&
            fact.value.value == tagId &&
            fact.factId ==
                'tag_${ruleId}_${fact.subject.kind}_${fact.subject.key}_image_$tagId',
      )
      .map((fact) => fact.subject)
      .toSet()
      .toList(growable: false);
}
