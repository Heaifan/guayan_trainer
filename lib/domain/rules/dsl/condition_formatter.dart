library;

import '../ast/rule_expr.dart';
import '../ast/rule_operand.dart';
import 'dsl_vocabulary.dart';

class ConditionFormatter {
  const ConditionFormatter();

  void format(RuleExpr expr, int indentLevel, StringBuffer buffer) {
    if (expr is AllExpr) {
      for (int i = 0; i < expr.nodes.length; i++) {
        final prefix = i == 0 ? '' : '且 ';
        _formatExprLogic(expr.nodes[i], indentLevel, buffer, prefix);
      }
    } else if (expr is AnyExpr) {
      for (int i = 0; i < expr.nodes.length; i++) {
        final prefix = i == 0 ? '' : '或 ';
        _formatExprLogic(expr.nodes[i], indentLevel, buffer, prefix);
      }
    } else {
      _formatExprLogic(expr, indentLevel, buffer, '');
    }
  }

  void _formatExprLogic(
    RuleExpr expr,
    int indentLevel,
    StringBuffer buffer,
    String prefix,
  ) {
    final indent = '    ' * indentLevel;

    if (expr is NotExpr) {
      buffer.write('$indent$prefix非 ');
      if (expr.node is PredicateExpr) {
        buffer.writeln(_formatPredicate(expr.node as PredicateExpr));
      } else {
        buffer.writeln('');
        format(expr.node, indentLevel + 1, buffer);
      }
    } else if (expr is QuantifiedExpr) {
      final header = _formatQuantifier(expr);
      buffer.writeln('$indent$prefix$header');
      format(expr.node, indentLevel + 1, buffer);
    } else if (expr is PredicateExpr) {
      buffer.writeln('$indent$prefix${_formatPredicate(expr)}');
    } else {
      buffer.writeln('$indent$prefix');
      format(expr, indentLevel + 1, buffer);
    }
  }

  String _formatQuantifier(QuantifiedExpr expr) {
    final target = switch (expr.selector.selectorId) {
      'dynamic.line.moving' => '动爻',
      _ => '爻',
    };
    return switch (expr.kind) {
      QuantifierKind.any => '任一$target',
      QuantifierKind.all => '全部$target',
      QuantifierKind.none => '不存在$target',
      QuantifierKind.atLeast => '至少${expr.count}个$target',
      QuantifierKind.exactly => '恰好${expr.count}个$target',
    };
  }

  String _formatPredicate(PredicateExpr p) {
    final op = DslVocabulary.mapToChinese(p.operatorId);
    final subject = _formatOperand(p.operands.isNotEmpty ? p.operands[0] : null);
    if (p.operands.length == 1) {
      return '$subject $op';
    } else if (p.operands.length >= 2) {
      final rval = _formatOperand(p.operands[1]);
      return '$subject $op $rval';
    }
    return '';
  }

  String _formatOperand(RuleOperand? operand) {
    if (operand is BindingRefOperand) {
      return operand.bindingName;
    }
    if (operand is LiteralOperand) {
      return DslVocabulary.mapToChinese(
        operand.value.value?.toString() ?? 'null',
      );
    }
    return '';
  }
}
