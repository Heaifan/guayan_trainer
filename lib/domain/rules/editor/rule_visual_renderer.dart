import '../ast/rule_action.dart';
import '../ast/rule_binding.dart';
import '../ast/binding_selector.dart';
import '../ast/rule_expr.dart';
import '../ast/rule_operand.dart';
import '../facts/rule_value.dart';
import '../core/rule_definition.dart';
import 'rule_value_catalog.dart';
import 'rule_tag_catalog.dart';
import '../objects/dynamic_object_catalog.dart';

enum VisualTokenKind {
  keyword,
  object,
  property,
  operator,
  value,
  resultType,
  resultValue,
}

class VisualToken {
  const VisualToken(
    this.text,
    this.kind, {
    this.actionIndex,
    this.predicate,
    this.expr,
  });
  final String text;
  final VisualTokenKind kind;
  final int? actionIndex;
  final PredicateExpr? predicate;
  final RuleExpr? expr;
}

class VisualRuleLine {
  const VisualRuleLine(
    this.indent,
    this.tokens, {
    this.conditionPredicate,
    this.actionIndex,
    this.expr,
  });
  final int indent;
  final List<VisualToken> tokens;
  final PredicateExpr? conditionPredicate;
  final int? actionIndex;
  final RuleExpr? expr;
}

/// AST 的只读投影。编辑器只保存 AST，Token 只是渲染结果。
class RuleVisualRenderer {
  const RuleVisualRenderer();

  List<VisualRuleLine> render(RuleDefinition rule) {
    final lines = <VisualRuleLine>[
      const VisualRuleLine(0, [VisualToken('若', VisualTokenKind.keyword)]),
    ];
    _renderExpr(rule.condition, rule.bindings, lines, 1, null, isRoot: true);
    lines.add(
      const VisualRuleLine(0, [VisualToken('则', VisualTokenKind.keyword)]),
    );
    for (var i = 0; i < rule.actions.length; i++) {
      lines.add(
        VisualRuleLine(
          1,
          _actionTokens(rule.actions[i], i),
          actionIndex: i,
        ),
      );
    }
    return lines;
  }

  void _renderExpr(
    RuleExpr expr,
    List<RuleBinding> bindings,
    List<VisualRuleLine> lines,
    int indent,
    String? joiner, {
    bool isRoot = false,
  }) {
    if (expr is AllExpr || expr is AnyExpr) {
      final nodes = expr is AllExpr ? expr.nodes : (expr as AnyExpr).nodes;
      final childIndent = isRoot ? indent : indent + 1;
      for (var i = 0; i < nodes.length; i++) {
        _renderExpr(
          nodes[i],
          bindings,
          lines,
          childIndent,
          i == 0
              ? (isRoot ? null : joiner)
              : expr is AllExpr
              ? '且'
              : '或',
        );
      }
      return;
    }
    if (expr is NotExpr) {
      final rendered = _predicate(expr.node, bindings);
      lines.add(
        VisualRuleLine(
          indent,
          [
            if (joiner != null)
              VisualToken(joiner, VisualTokenKind.keyword, expr: expr),
            VisualToken('非', VisualTokenKind.keyword, expr: expr),
            ...rendered,
          ],
          conditionPredicate: expr.node is PredicateExpr
              ? expr.node as PredicateExpr
              : null,
          expr: expr,
        ),
      );
      return;
    }
    if (expr is QuantifiedExpr) {
      final hasChildren = switch (expr.node) {
        AllExpr(:final nodes) => nodes.isNotEmpty,
        AnyExpr(:final nodes) => nodes.isNotEmpty,
        _ => true,
      };
      final omitRedundantHeader =
          expr.kind == QuantifierKind.any && joiner == null && hasChildren;
      if (!omitRedundantHeader) {
        lines.add(
          VisualRuleLine(
            indent,
            [
              if (joiner != null)
                VisualToken(joiner, VisualTokenKind.keyword, expr: expr),
              VisualToken(
                _quantifierText(expr),
                VisualTokenKind.object,
                expr: expr,
              ),
            ],
            expr: expr,
          ),
        );
      }
      _renderExpr(
        expr.node,
        [...bindings, RuleBinding(name: expr.bindingName, selector: expr.selector)],
        lines,
        omitRedundantHeader ? indent : indent + 1,
        null,
        isRoot: expr.node is AllExpr || expr.node is AnyExpr,
      );
      return;
    }
    if (expr is PredicateExpr) {
      final tokens = <VisualToken>[];
      if (joiner != null) {
        tokens.add(VisualToken(joiner, VisualTokenKind.keyword, expr: expr));
      }
      tokens.addAll(_predicate(expr, bindings));
      lines.add(
        VisualRuleLine(indent, tokens, conditionPredicate: expr, expr: expr),
      );
    }
  }

  List<VisualToken> _predicate(RuleExpr expr, List<RuleBinding> bindings) {
    if (expr is! PredicateExpr) {
      return const [VisualToken('[选择条件]', VisualTokenKind.operator)];
    }
    if (expr.operatorId == '__unset__') {
      return [
        if (expr.operands.isNotEmpty)
          VisualToken(
            _operandText(expr.operands.first, bindings),
            VisualTokenKind.object,
            predicate: expr,
          )
        else
          VisualToken('[选择对象]', VisualTokenKind.object, predicate: expr),
        VisualToken('[选择条件]', VisualTokenKind.property, predicate: expr),
      ];
    }
    if (expr.operatorId == 'always') {
      return [
        VisualToken(
          expr.operands.isNotEmpty
              ? _operandText(expr.operands.first, bindings)
              : '[选择对象]',
          VisualTokenKind.object,
          predicate: expr,
        ),
      ];
    }
    final op = _operatorName(expr.operatorId);
    final result = <VisualToken>[];
    if (expr.operatorId == 'structure_formed') {
      return [
        VisualToken('整卦', VisualTokenKind.object, predicate: expr),
        VisualToken('成三合局', VisualTokenKind.property, predicate: expr),
        VisualToken(
          expr.operands.isEmpty
              ? '[选择值]'
              : _operandText(expr.operands.first, bindings),
          VisualTokenKind.value,
          predicate: expr,
        ),
      ];
    }
    if (expr.operands.isNotEmpty) {
      result.add(
        VisualToken(
          _operandText(expr.operands.first, bindings),
          VisualTokenKind.object,
          predicate: expr,
        ),
      );
    } else {
      result.add(
        VisualToken('[选择对象]', VisualTokenKind.object, predicate: expr),
      );
    }
    final prop = _propertyName(expr.operatorId);
    if (prop != null) {
      result.add(
        VisualToken(
          prop,
          VisualTokenKind.property,
          predicate: expr,
        ),
      );
    }
    result.add(
      VisualToken(
        op,
        VisualTokenKind.operator,
        predicate: expr,
      ),
    );
    if (expr.operands.length > 1) {
      result.add(
        VisualToken(
          _operandText(expr.operands[1], bindings),
          VisualTokenKind.value,
          predicate: expr,
        ),
      );
    } else if (!_unary(expr.operatorId)) {
      result.add(
        VisualToken('[选择值]', VisualTokenKind.value, predicate: expr),
      );
    }
    return result;
  }

  String _operandText(RuleOperand operand, List<RuleBinding> bindings) {
    if (operand is LiteralOperand) return _valueText(operand.value);
    final name = (operand as BindingRefOperand).bindingName;
    RuleBinding? binding;
    for (final item in bindings) {
      if (item.name == name) binding = item;
    }
    if (binding?.selector case final DirectSelector selector) {
      final target = selector.target;
      if (target == 'trigram/inner') return '内卦';
      if (target == 'trigram/outer') return '外卦';
      if (target == 'hexagram/base') return '本卦';
      if (target == 'hexagram/changed') return '变卦';
      final match = RegExp(r'line/([1-6])').firstMatch(target);
      if (match != null) {
        return const [
          '初爻',
          '二爻',
          '三爻',
          '四爻',
          '五爻',
          '上爻',
        ][int.parse(match.group(1)!) - 1];
      }
    }
    if (binding?.selector case final DynamicBindingSelector selector) {
      return DynamicObjectCatalog.displayNameFor(selector);
    }
    return '[选择对象]';
  }

  String _valueText(RuleValue value) {
    final raw = value.value?.toString() ?? '';
    return raw.isEmpty ? '[选择值]' : RuleValueCatalog.display(raw);
  }

  String? _propertyName(String id) => switch (id) {
    'relative' => '六亲',
    'spirit' => '六神',
    'nayin_is' => '纳音',
    'stem_is' => '天干',
    'branch_is' => '地支',
    'element_is' => '五行',
    'position_is' => '爻位',
    'moving_is' => '动静',
    'trigram_is' => '卦象',
    'has_branch' => '含地支',
    'tomb_san_he' => '库逢三合',
    'rank_is' => '卦位',
    'missing_element' => '缺五行',
    'guashen_palace' => '卦身',
    'strength_is' => '旺衰',
    _ => null,
  };

  String _operatorName(String id) => switch (id) {
    'relative' ||
    'spirit' ||
    'nayin_is' ||
    'stem_is' ||
    'branch_is' ||
    'element_is' ||
    'position_is' ||
    'moving_is' ||
    'trigram_is' ||
    'rank_is' ||
    'strength_is' => '为',
    'has_branch' => '包含',
    'missing_element' => '缺',
    'guashen_palace' => '临宫',
    'tomb_san_he' => '六亲',
    'always' => '恒成立',
    'empty' || 'xun_kong' => '旬空',
    'yue_po' => '月破',
    'ri_po' => '日破',
    'in_tomb' => '在库',
    'chu_ku' => '已出库',
    'in_san_he' => '逢三合',
    'hua_jue' => '化绝',
    'fei_fu' => '有伏神',
    'generate' => '生',
    'wuxing_overcomes' => '克',
    'branch_clashes' => '冲',
    'branch_combines' => '合',
    'branch_punishes' => '刑',
    'branch_harms' => '害',
    'branch_breaks' => '破',
    'ru_mu' => '入库于',
    'chong_mu' => '冲库',
    'chu_mu' => '出库',
    _ => '有',
  };

  String _quantifierText(QuantifiedExpr expr) {
    final object = DynamicObjectCatalog.displayNameFor(expr.selector);
    return switch (expr.kind) {
      QuantifierKind.any => object,
      QuantifierKind.all => '全部$object',
      QuantifierKind.none => '不存在$object',
    QuantifierKind.atLeast => '至少 ${expr.count} 个',
    QuantifierKind.exactly => '恰好 ${expr.count} 个',
    };
  }

  bool _unary(String id) => const {
    'empty',
    'xun_kong',
    'yue_po',
    'ri_po',
    'in_tomb',
    'always',
    'in_san_he',
    'hua_jue',
    'chu_ku',
    'fei_fu',
  }.contains(id);

  List<VisualToken> _actionTokens(RuleAction action, int index) {
    if (action is TagAction) {
      final type = action.categoryId == 'image' ? '取象' : '标签';
      return [
        VisualToken(type, VisualTokenKind.resultType, actionIndex: index),
        VisualToken(
          _tagText(action.tagId),
          VisualTokenKind.resultValue,
          actionIndex: index,
        ),
      ];
    }
    if (action is DeriveAction) {
      return [
        VisualToken('状态', VisualTokenKind.resultType, actionIndex: index),
        VisualToken(
          _textOrPlaceholder(action.factKey),
          VisualTokenKind.resultValue,
          actionIndex: index,
        ),
      ];
    }
    if (action is StructureAction) {
      return [
        VisualToken('记录结果', VisualTokenKind.resultType, actionIndex: index),
        VisualToken(
          _textOrPlaceholder(action.structureId),
          VisualTokenKind.resultValue,
          actionIndex: index,
        ),
      ];
    }
    final record = action as RecordAction;
    return [
      VisualToken('记录结果', VisualTokenKind.resultType, actionIndex: index),
      VisualToken(
        _textOrPlaceholder(record.content['text']?.value?.toString() ?? ''),
        VisualTokenKind.resultValue,
        actionIndex: index,
      ),
    ];
  }

  String _tagText(String id) {
    if (id.isEmpty || id == '__unset__') return '[选择结果值]';
    return id == 'custom' ? '[自定义填写]' : RuleTagCatalog.display(id);
  }

  String _textOrPlaceholder(String text) {
    if (text == '__unset__') return '[选择结果值]';
    return text.isEmpty || text == 'custom.state' ? '[自定义填写]' : text;
  }
}
