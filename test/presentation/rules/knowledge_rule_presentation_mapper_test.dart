import 'package:flutter_test/flutter_test.dart';
import 'package:guayan_trainer/domain/rules/knowledge/system_knowledge_rule_catalog.dart';
import 'package:guayan_trainer/presentation/rules/presentation/knowledge_rule_presentation_mapper.dart';

void main() {
  test('maps the real catalog to 17 KnowledgeRule display models', () {
    final models = KnowledgeRulePresentationMapper.mapAll(
      SystemKnowledgeRuleCatalog.rules,
    );

    expect(models, hasLength(17));
    expect(models.first.name, '旬空');
    expect(models.first.executionRuleCount, 6);
    expect(models.expand((model) => model.variantNames), contains('通用判法'));
    expect(models.expand((model) => model.variantNames), contains('审卦判法'));
  });

  test('searches KnowledgeRule name, variant name, and KnowledgeRule id', () {
    final models = KnowledgeRulePresentationMapper.mapAll(
      SystemKnowledgeRuleCatalog.rules,
    );

    expect(
      KnowledgeRulePresentationMapper.search(
        models,
        '旬空',
      ).map((model) => model.name),
      contains('旬空'),
    );
    expect(
      KnowledgeRulePresentationMapper.search(models, '审卦判法'),
      hasLength(11),
    );
    expect(
      KnowledgeRulePresentationMapper.search(
        models,
        'knowledge.yue_po',
      ).single.name,
      '月破',
    );
  });
}
