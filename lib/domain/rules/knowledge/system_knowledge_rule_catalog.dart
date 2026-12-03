import '../core/rule_definition.dart';
import '../corpus/common_rule_corpus.dart';
import 'execution_rule_ref.dart';
import 'knowledge_rule.dart';
import 'knowledge_rule_catalog_coverage.dart';
import 'knowledge_rule_catalog_validator.dart';
import 'knowledge_rule_category.dart';
import 'review_rule_catalog_data.dart';
import 'rule_variant.dart';

class SystemKnowledgeRuleCatalog {
  static final List<RuleDefinition> _commonRules = CommonRuleCorpus.v1();
  static final List<RuleDefinition> _reviewRules = [
    for (final spec in reviewRuleCatalogSpecs) spec.toExecutionRule(),
  ];

  static final List<RuleDefinition> systemExecutionRules = [
    ..._commonRules,
    ..._reviewRules,
  ];

  static final List<KnowledgeRule> rules = [
    _common(
      'xun_kong',
      '旬空',
      KnowledgeRuleCategory.voidTombGrowth,
      '判断某爻是否处于旬空状态。',
      'knowledge.category.state',
      ['旬空', '空库', '状态'],
    ),
    _common(
      'yue_po',
      '月破',
      KnowledgeRuleCategory.voidTombGrowth,
      '判断某爻是否受月破影响。',
      'knowledge.category.calendar_influence',
      ['月', '月建', '破', '时令'],
    ),
    _common(
      'ri_po',
      '日破',
      KnowledgeRuleCategory.voidTombGrowth,
      '判断某爻是否受日破影响（含静爻暗动/日破）。',
      'knowledge.category.calendar_influence',
      ['日', '日辰', '破', '时令'],
    ),
    _common(
      'in_tomb',
      '入库',
      KnowledgeRuleCategory.voidTombGrowth,
      '判断某爻是否入月、日或动爻之墓库。',
      'knowledge.category.state',
      ['库', '入库', '空库', '状态'],
    ),
    _common(
      'month_generate',
      '月生',
      KnowledgeRuleCategory.monthDayStrength,
      '判断某爻是否得月令相生。',
      'knowledge.category.calendar_influence',
      ['月', '月建', '生', '时令'],
    ),
    _common(
      'day_generate',
      '日生',
      KnowledgeRuleCategory.monthDayStrength,
      '判断某爻是否得日辰相生。',
      'knowledge.category.calendar_influence',
      ['日', '日辰', '生', '时令'],
    ),
    for (final spec in reviewRuleCatalogSpecs) spec.toKnowledgeRule(),
  ];

  static KnowledgeRule _common(
    String suffix,
    String name,
    String category,
    String summary,
    String primaryCategoryId,
    List<String> tags,
  ) {
    return KnowledgeRule(
      id: 'knowledge.$suffix',
      name: name,
      categoryId: category,
      summary: summary,
      primaryCategoryId: primaryCategoryId,
      tags: tags,
      variants: [
        RuleVariant(
          id: 'variant.$suffix.common',
          knowledgeRuleId: 'knowledge.$suffix',
          name: '通用判法',
          origin: 'system',
          version: '1.0.0',
          executionRules: _lineRefs('common.line', suffix),
        ),
      ],
    );
  }

  static List<ExecutionRuleRef> _lineRefs(String prefix, String suffix) {
    const names = ['初爻', '二爻', '三爻', '四爻', '五爻', '上爻'];
    return [
      for (var index = 0; index < names.length; index++)
        ExecutionRuleRef(
          ruleId: '$prefix.${index + 1}.$suffix',
          displayName: names[index],
          order: index + 1,
        ),
    ];
  }

  static KnowledgeRuleCatalogCoverage validateCoverage() {
    final issues = KnowledgeRuleCatalogValidator.validate(
      rules,
      systemExecutionRules.map((rule) => rule.ruleId.id).toList(),
    );
    final mapped = rules
        .expand((rule) => rule.variants)
        .expand((variant) => variant.executionRules)
        .map((ref) => ref.ruleId)
        .toSet();
    final systemIds = systemExecutionRules
        .map((rule) => rule.ruleId.id)
        .toSet();
    return KnowledgeRuleCatalogCoverage(
      systemExecutionRuleCount: systemIds.length,
      mappedExecutionRuleCount: mapped.length,
      orphanExecutionRuleIds: systemIds.difference(mapped).toList(),
      validationIssues: issues,
    );
  }
}
