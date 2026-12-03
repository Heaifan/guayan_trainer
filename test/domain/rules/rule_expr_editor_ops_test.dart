import 'package:flutter_test/flutter_test.dart';
import 'package:guayan_trainer/domain/rules/ast/binding_selector.dart';
import 'package:guayan_trainer/domain/rules/ast/rule_action.dart';
import 'package:guayan_trainer/domain/rules/ast/rule_expr.dart';
import 'package:guayan_trainer/domain/rules/ast/rule_operand.dart';
import 'package:guayan_trainer/domain/rules/dsl/condition_formatter.dart';
import 'package:guayan_trainer/domain/rules/editor/rule_expr_editor_ops.dart';
import 'package:guayan_trainer/domain/rules/facts/rule_value.dart';

void main() {
  PredicateExpr pred(String op, String val) => PredicateExpr(
    operatorId: op,
    operands: [const BindingRefOperand('A'), LiteralOperand(RuleValue.string(val))],
  );

  test('ConditionFormatter formats QuantifiedExpr without stack overflow', () {
    final expr = QuantifiedExpr(
      bindingName: 'A',
      selector: const DynamicBindingSelector(selectorId: 'dynamic.line.all'),
      kind: QuantifierKind.any,
      node: AnyExpr([
        pred('position_is', '5'),
        pred('spirit', 'spirit.bai_hu'),
      ]),
    );
    final buf = StringBuffer();
    const ConditionFormatter().format(expr, 1, buf);
    final text = buf.toString();
    expect(text, contains('任一爻'));
    expect(text, contains('或'));
  });

  test('RuleExprEditorOps replaces predicate inside QuantifiedExpr', () {
    final p1 = pred('position_is', '5');
    final p2 = pred('spirit', 'spirit.bai_hu');
    final expr = QuantifiedExpr(
      bindingName: 'A',
      selector: const DynamicBindingSelector(selectorId: 'dynamic.line.all'),
      kind: QuantifierKind.any,
      node: AnyExpr([p1, p2]),
    );
    final replacement = pred('position_is', '3');
    final updated = RuleExprEditorOps.replacePredicate(expr, p1, replacement);
    expect(updated, isA<QuantifiedExpr>());
    final inner = (updated as QuantifiedExpr).node as AnyExpr;
    expect(identical(inner.nodes.first, replacement), isTrue);
  });

  test('RuleExprEditorOps toggles single joiner and NotExpr independently', () {
    final p1 = pred('position_is', '5');
    final p2 = pred('spirit', 'spirit.bai_hu');
    final p3 = pred('branch_is', '申');
    final root = AllExpr([p1, p2, p3]);

    final switched = RuleExprEditorOps.setJoinerBefore(root, p2, true);
    expect(switched, isA<AllExpr>());
    final nodes = (switched as AllExpr).nodes;
    expect(nodes.length, 2);
    expect(nodes.first, isA<AnyExpr>());
    expect(identical(nodes.last, p3), isTrue);

    final negated = RuleExprEditorOps.toggleNot(root, p2);
    expect((negated as AllExpr).nodes[1], isA<NotExpr>());
    final unwrapped = RuleExprEditorOps.unwrapNot(
      negated,
      negated.nodes[1] as NotExpr,
    );
    expect(identical((unwrapped as AllExpr).nodes[1], p2), isTrue);
  });

  test('RuleExprEditorOps detects unset placeholders', () {
    expect(
      RuleExprEditorOps.hasUnsetPlaceholder(
        const PredicateExpr(operatorId: '__unset__', operands: []),
        const [],
      ),
      isTrue,
    );
    expect(
      RuleExprEditorOps.hasUnsetPlaceholder(
        pred('position_is', '5'),
        const [TagAction(categoryId: 'image', tagId: '__unset__')],
      ),
      isTrue,
    );
  });
}
