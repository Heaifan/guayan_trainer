import '../ast/rule_action.dart';
import '../ast/rule_expr.dart';
import '../ast/rule_operand.dart';

/// 纯 AST 编辑操作，供可视化规则编辑器复用，避免在 Widget 中手写递归。
class RuleExprEditorOps {
  const RuleExprEditorOps._();

  static RuleExpr replacePredicate(
    RuleExpr root,
    PredicateExpr target,
    PredicateExpr replacement,
  ) {
    if (identical(root, target)) return replacement;
    if (root is AllExpr) {
      return AllExpr(
        root.nodes.map((n) => replacePredicate(n, target, replacement)).toList(),
      );
    }
    if (root is AnyExpr) {
      return AnyExpr(
        root.nodes.map((n) => replacePredicate(n, target, replacement)).toList(),
      );
    }
    if (root is NotExpr) {
      return NotExpr(replacePredicate(root.node, target, replacement));
    }
    if (root is QuantifiedExpr) {
      return QuantifiedExpr(
        bindingName: root.bindingName,
        selector: root.selector,
        kind: root.kind,
        count: root.count,
        node: replacePredicate(root.node, target, replacement),
      );
    }
    return root;
  }

  static RuleExpr removeExpr(RuleExpr root, RuleExpr target) {
    if (identical(root, target)) return const AllExpr([]);
    if (root is AllExpr) {
      final next = <RuleExpr>[];
      for (final node in root.nodes) {
        if (identical(node, target)) continue;
        final updated = removeExpr(node, target);
        if (!_isEmptyGroup(updated)) next.add(updated);
      }
      return next.length == 1 ? next.first : AllExpr(next);
    }
    if (root is AnyExpr) {
      final next = <RuleExpr>[];
      for (final node in root.nodes) {
        if (identical(node, target)) continue;
        final updated = removeExpr(node, target);
        if (!_isEmptyGroup(updated)) next.add(updated);
      }
      return next.length == 1 ? next.first : AnyExpr(next);
    }
    if (root is NotExpr) {
      if (identical(root.node, target)) return const AllExpr([]);
      final updated = removeExpr(root.node, target);
      return _isEmptyGroup(updated) ? const AllExpr([]) : NotExpr(updated);
    }
    if (root is QuantifiedExpr) {
      if (identical(root.node, target)) return const AllExpr([]);
      final updated = removeExpr(root.node, target);
      if (_isEmptyGroup(updated)) return const AllExpr([]);
      return QuantifiedExpr(
        bindingName: root.bindingName,
        selector: root.selector,
        kind: root.kind,
        count: root.count,
        node: updated,
      );
    }
    return root;
  }

  static RuleExpr unwrapQuantifier(RuleExpr root, QuantifiedExpr target) {
    if (identical(root, target)) return target.node;
    return _mapChildren(root, (child) => unwrapQuantifier(child, target));
  }

  static RuleExpr unwrapNot(RuleExpr root, NotExpr target) {
    if (identical(root, target)) return target.node;
    return _mapChildren(root, (child) => unwrapNot(child, target));
  }

  static RuleExpr toggleNot(RuleExpr root, RuleExpr target) {
    if (identical(root, target)) {
      return root is NotExpr ? root.node : NotExpr(root);
    }
    return _mapChildren(root, (child) => toggleNot(child, target));
  }

  static RuleExpr wrapInGroup(RuleExpr root, RuleExpr target) {
    if (identical(root, target)) {
      return (root is AllExpr || root is AnyExpr) ? root : AllExpr([root]);
    }
    return _mapChildren(root, (child) => wrapInGroup(child, target));
  }

  /// 仅切换 [childAfterJoiner] 前方连接词（且/或），不强制改动无关兄弟节点。
  static RuleExpr setJoinerBefore(
    RuleExpr root,
    RuleExpr childAfterJoiner,
    bool useOr,
  ) {
    if (root is AllExpr || root is AnyExpr) {
      final nodes = root is AllExpr ? root.nodes : (root as AnyExpr).nodes;
      final idx = nodes.indexWhere((n) => identical(n, childAfterJoiner));
      if (idx > 0) {
        if (nodes.length == 2) {
          return useOr ? AnyExpr(nodes) : AllExpr(nodes);
        }
        final parentIsOr = root is AnyExpr;
        if (parentIsOr == useOr) return root;
        final pair = useOr
            ? AnyExpr([nodes[idx - 1], nodes[idx]])
            : AllExpr([nodes[idx - 1], nodes[idx]]);
        final merged = [
          ...nodes.sublist(0, idx - 1),
          pair,
          ...nodes.sublist(idx + 1),
        ];
        return parentIsOr ? AnyExpr(merged) : AllExpr(merged);
      }
    }
    return _mapChildren(
      root,
      (child) => setJoinerBefore(child, childAfterJoiner, useOr),
    );
  }

  static bool hasUnsetPlaceholder(RuleExpr? expr, List<RuleAction> actions) {
    bool checkExpr(RuleExpr? node) {
      if (node == null) return false;
      if (node is PredicateExpr) {
        if (node.operatorId == '__unset__') return true;
        return node.operands.any((op) {
          if (op is BindingRefOperand) return op.bindingName == '__unset__';
          if (op is LiteralOperand) {
            return (op.value.value?.toString() ?? '').isEmpty;
          }
          return false;
        });
      }
      if (node is AllExpr) return node.nodes.any(checkExpr);
      if (node is AnyExpr) return node.nodes.any(checkExpr);
      if (node is NotExpr) return checkExpr(node.node);
      if (node is QuantifiedExpr) return checkExpr(node.node);
      return false;
    }

    if (checkExpr(expr)) return true;
    for (final action in actions) {
      if (action is TagAction && action.tagId == '__unset__') {
        return true;
      }
      if (action is DeriveAction && action.factKey == '__unset__') {
        return true;
      }
    }
    return false;
  }

  static bool _isEmptyGroup(RuleExpr expr) =>
      (expr is AllExpr && expr.nodes.isEmpty) ||
      (expr is AnyExpr && expr.nodes.isEmpty);

  static RuleExpr _mapChildren(RuleExpr root, RuleExpr Function(RuleExpr) fn) {
    if (root is AllExpr) return AllExpr(root.nodes.map(fn).toList());
    if (root is AnyExpr) return AnyExpr(root.nodes.map(fn).toList());
    if (root is NotExpr) return NotExpr(fn(root.node));
    if (root is QuantifiedExpr) {
      return QuantifiedExpr(
        bindingName: root.bindingName,
        selector: root.selector,
        kind: root.kind,
        count: root.count,
        node: fn(root.node),
      );
    }
    return root;
  }
}
