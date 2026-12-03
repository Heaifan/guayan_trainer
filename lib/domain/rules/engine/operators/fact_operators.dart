import '../../facts/rule_value.dart';
import '../../vocabulary/condition_id.dart';
import '../../evidence/evidence_id.dart';
import '../predicate_result.dart';
import 'operator_impl.dart';

class RelativeOperator extends OperatorImpl {
  const RelativeOperator();
  @override
  String get operatorId => ConditionId.relative;
  @override
  PredicateResult evaluate(
    List<ResolvedOperand> operands,
    OperatorContext ctx,
  ) {
    if (operands.length != 2 || !operands[0].isRef || !operands[1].isLiteral)
      { return PredicateResult.fail; }
    final target = operands[1].literal!.value as String;
    final normTarget = _normRelative(target);
    final f = ctx.snapshot.facts
        .where(
          (f) =>
              f.subject == operands[0].reference &&
              f.predicateId == 'relative' &&
              _normRelative(f.value.value?.toString() ?? '') == normTarget,
        )
        .firstOrNull;
    return f != null
        ? PredicateResult.match([EvidenceId(f.factId)])
        : PredicateResult.fail;
  }

  static String _normRelative(String v) => switch (v) {
    'relative.brother' || 'relative.sibling' => 'relative.brother',
    'relative.wife' || 'relative.spouse' => 'relative.wife',
    'relative.officer' || 'relative.official' => 'relative.officer',
    _ => v,
  };
}

class BinaryLiteralOperator extends OperatorImpl {
  const BinaryLiteralOperator(this._opId, this._predicateId);
  final String _opId, _predicateId;
  @override
  String get operatorId => _opId;
  @override
  PredicateResult evaluate(
    List<ResolvedOperand> operands,
    OperatorContext ctx,
  ) {
    if (operands.length != 2 || !operands[0].isRef || !operands[1].isLiteral)
      { return PredicateResult.fail; }
    final f = ctx.snapshot.facts
        .where(
          (f) =>
              f.subject == operands[0].reference &&
              f.predicateId == _predicateId &&
              f.value == RuleValue.string(operands[1].literal!.value as String),
        )
        .firstOrNull;
    return f != null
        ? PredicateResult.match([EvidenceId(f.factId)])
        : PredicateResult.fail;
  }
}
