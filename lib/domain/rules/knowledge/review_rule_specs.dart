import '../ast/binding_selector.dart';
import '../ast/rule_action.dart';
import '../ast/rule_binding.dart';
import '../ast/rule_expr.dart';
import '../ast/rule_operand.dart';
import '../core/rule_definition.dart';
import '../core/rule_id.dart';
import '../core/rule_origin.dart';
import '../core/rule_stage.dart';
import '../core/rule_version.dart';
import 'execution_rule_ref.dart';
import 'knowledge_rule.dart';
import 'rule_variant.dart';

class ReviewRuleSpec {
  const ReviewRuleSpec({
    required this.suffix,
    required this.name,
    required this.categoryId,
    required this.primaryCategoryId,
    required this.summary,
    required this.tags,
    required this.variantName,
    required this.scopeLabel,
  });

  final String suffix;
  final String name;
  final String categoryId;
  final String primaryCategoryId;
  final String summary;
  final List<String> tags;
  final String variantName;
  final String scopeLabel;

  KnowledgeRule toKnowledgeRule() => KnowledgeRule(
    id: 'knowledge.$suffix',
    name: name,
    categoryId: categoryId,
    summary: summary,
    primaryCategoryId: primaryCategoryId,
    tags: tags,
    variants: [
      RuleVariant(
        id: 'variant.$suffix.review',
        knowledgeRuleId: 'knowledge.$suffix',
        name: variantName,
        origin: 'system',
        version: '1.0.0',
        executionRules: [
          ExecutionRuleRef(
            ruleId: 'review.$suffix',
            displayName: scopeLabel,
            order: 1,
          ),
        ],
      ),
    ],
  );

  RuleDefinition toExecutionRule() => RuleDefinition(
    ruleId: RuleId('review.$suffix'),
    version: RuleVersion('1.0.0'),
    origin: RuleOrigin.SYSTEM,
    namespace: 'review',
    categoryId: categoryId,
    stage: RuleStage.tag,
    title: name,
    description: summary,
    provenance: 'builtin.review.v1',
    bindings: const [RuleBinding(name: 'A', selector: DirectSelector('line/1'))],
    condition: PredicateExpr(
      operatorId: suffix,
      operands: const [BindingRefOperand('A')],
    ),
    actions: [
      TagAction(categoryId: 'review', tagId: suffix, subjectBinding: 'A'),
    ],
  );
}
