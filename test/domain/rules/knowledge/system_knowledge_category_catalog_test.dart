import 'package:flutter_test/flutter_test.dart';
import 'package:guayan_trainer/domain/rules/knowledge/system_knowledge_category_catalog.dart';
import 'package:guayan_trainer/domain/rules/knowledge/system_knowledge_rule_catalog.dart';

void main() {
  test(
    'SYSTEM knowledge category catalog has exactly twelve ordered categories',
    () {
      final categories = SystemKnowledgeCategoryCatalog.categories;

      expect(categories, hasLength(12));
      expect(categories.map((category) => category.id).toSet(), hasLength(12));
      expect(categories.map((category) => category.displayName), hasLength(12));
      expect(
        categories.map((category) => category.order),
        orderedEquals(List<int>.generate(12, (index) => index + 1)),
      );
    },
  );

  test('all SYSTEM KnowledgeRules have valid primary category and tags', () {
    final categoryIds = SystemKnowledgeCategoryCatalog.categories
        .map((category) => category.id)
        .toSet();

    expect(SystemKnowledgeRuleCatalog.rules, hasLength(17));
    for (final rule in SystemKnowledgeRuleCatalog.rules) {
      expect(rule.primaryCategoryId, isNotNull);
      expect(categoryIds, contains(rule.primaryCategoryId));
      expect(rule.tags, isNotEmpty);
    }
  });

  test('current SYSTEM KnowledgeRules use valid category mappings', () {
    final expected = <String, String>{
      'knowledge.xun_kong': 'knowledge.category.state',
      'knowledge.in_tomb': 'knowledge.category.state',
      'knowledge.yue_po': 'knowledge.category.calendar_influence',
      'knowledge.ri_po': 'knowledge.category.calendar_influence',
      'knowledge.month_generate': 'knowledge.category.calendar_influence',
      'knowledge.day_generate': 'knowledge.category.calendar_influence',
      'knowledge.chu_ku': 'knowledge.category.state',
      'knowledge.sheng_ke': 'knowledge.category.relation',
      'knowledge.hui_tou': 'knowledge.category.change',
      'knowledge.chong_he': 'knowledge.category.relation',
      'knowledge.month_day_he': 'knowledge.category.calendar_influence',
      'knowledge.san_he': 'knowledge.category.relation',
      'knowledge.xing_hai': 'knowledge.category.relation',
      'knowledge.jin_tui_shen': 'knowledge.category.change',
      'knowledge.hua_jue': 'knowledge.category.change',
      'knowledge.fei_fu': 'knowledge.category.hidden',
      'knowledge.fu_fan_yin': 'knowledge.category.hexagram_structure',
    };

    final actual = {
      for (final rule in SystemKnowledgeRuleCatalog.rules)
        rule.id: rule.primaryCategoryId,
    };
    expect(actual, expected);
  });
}
