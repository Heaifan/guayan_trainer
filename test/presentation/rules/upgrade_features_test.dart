import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guayan_trainer/domain/bazi/bazi_input_models.dart';
import 'package:guayan_trainer/domain/casting/casting_engine.dart';
import 'package:guayan_trainer/domain/cases/rule_run.dart';
import 'package:guayan_trainer/domain/hexagram_case.dart';
import 'package:guayan_trainer/domain/line_state.dart';
import 'package:guayan_trainer/domain/rule_execution_context.dart';
import 'package:guayan_trainer/domain/rules/engine/rule_trace.dart';
import 'package:guayan_trainer/domain/rules/facts/canonical_fact_snapshot_builder.dart';
import 'package:guayan_trainer/domain/rules/natural_rules/natural_query_codec.dart';
import 'package:guayan_trainer/domain/rules/natural_rules/natural_query_evaluator.dart';
import 'package:guayan_trainer/domain/rules/natural_rules/natural_rule_store.dart';
import 'package:guayan_trainer/domain/tian_gan.dart';
import 'package:guayan_trainer/presentation/bazi/bazi_custom_rules_page.dart';
import 'package:guayan_trainer/presentation/bazi/bazi_rule_editor_page.dart';
import 'package:guayan_trainer/presentation/review/review_page_state.dart';
import 'package:guayan_trainer/presentation/review/widgets/review_rule_runs_card.dart';
import 'package:guayan_trainer/presentation/rules/natural_rule_editor_page.dart';
import 'package:guayan_trainer/services/bazi/bazi_case_record.dart';
import 'package:guayan_trainer/services/bazi/bazi_case_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

HexagramCase _sampleHexagramCase() {
  final chart = CastingEngine.cast(
    const [
      MovementType.shaoYang,
      MovementType.shaoYang,
      MovementType.shaoYang,
      MovementType.shaoYang,
      MovementType.shaoYang,
      MovementType.shaoYang,
    ],
    dayGan: TianGan.jia,
  );
  return HexagramCase(
    id: 'test_case_1',
    question: '测试',
    createdAt: DateTime(2026, 12, 11, 10, 0),
    lines: [
      for (final l in chart.lines)
        LineState(
          position: l.position,
          movementType: MovementType.shaoYang,
          branch: l.branch.label,
        ),
    ],
  );
}

void main() {
  test('palace field and inner/outer scopes decode and evaluate', () {
    final hexCase = _sampleHexagramCase(); // 乾为天 -> palace 乾
    final snapshot = CanonicalFactSnapshotBuilder.build(hexCase);
    final evaluator = NaturalQueryEvaluator(snapshot);

    final palaceQuery = NaturalQueryCodec.decode({
      'type': 'object',
      'field': 'palace',
      'value': '乾',
      'scope': 'default',
      'filters': const [],
    });
    expect(evaluator.find(palaceQuery), isNotEmpty);

    final innerQuery = NaturalQueryCodec.decode({
      'type': 'object',
      'field': 'relative',
      'value': 'relative.brother',
      'scope': 'inner',
      'filters': const [],
    });
    final outerQuery = NaturalQueryCodec.decode({
      'type': 'object',
      'field': 'relative',
      'value': 'relative.brother',
      'scope': 'outer',
      'filters': const [],
    });
    for (final ref in evaluator.find(innerQuery)) {
      expect(int.parse(ref.key), inInclusiveRange(1, 3));
    }
    for (final ref in evaluator.find(outerQuery)) {
      expect(int.parse(ref.key), inInclusiveRange(4, 6));
    }
  });

  testWidgets('NaturalRuleEditorPage supports preset, live match, and undo/redo', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = NaturalRuleStore();
    await store.load();
    final hexCase = _sampleHexagramCase();

    await tester.pumpWidget(
      MaterialApp(
        home: NaturalRuleEditorPage(store: store, testCase: hexCase),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('natural-category-常用')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('preset-世爻旬空')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('natural-live-summary')), findsOneWidget);

    await tester.tap(find.byKey(const Key('natural-undo')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('natural-live-summary')), findsNothing);

    await tester.tap(find.byKey(const Key('natural-redo')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('natural-live-summary')), findsOneWidget);
  });

  testWidgets('ReviewRuleRunsCard groups traces by folder name', (tester) async {
    final now = DateTime(2026, 12, 11);
    final state = ReviewPageState(
      question: '测试',
      lines: const [],
      focusedRelations: const [],
      allRelations: const [],
      ruleRuns: [
        RuleRun(
          id: 'r1',
          executedAt: now,
          ruleContext: RuleExecutionContext(const [RuleVersionRef('wwfs_bridge', 1)]),
          result: const {},
          evidence: const [],
          traces: const [
            RuleTrace(
              kind: RuleTraceKind.rule,
              label: '桥梁取象',
              status: RuleTraceStatus.matched,
            ),
          ],
        ),
        RuleRun(
          id: 'r2',
          executedAt: now,
          ruleContext: RuleExecutionContext(const [RuleVersionRef('jkmj_01_rules', 1)]),
          result: const {},
          evidence: const [],
          traces: const [
            RuleTrace(
              kind: RuleTraceKind.rule,
              label: '健康断病八大法则',
              status: RuleTraceStatus.notMatched,
            ),
          ],
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: ReviewRuleRunsCard(state: state))),
    );
    await tester.tap(find.text('规则运行    1 / 2'));
    await tester.pumpAndSettle();

    expect(find.text('文王卦风水秘法  (1 / 1)'), findsOneWidget);
    expect(find.text('文王卦健康秘籍  (0 / 1)'), findsOneWidget);
  });

  testWidgets('BaziRuleEditorPage supports combo pill append and saved case testing', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final repo = await JsonBaziCaseRepository.open();
    final now = DateTime(2026, 12, 11);
    await repo.save(
      BaziCaseRecord(
        id: 'bazi_case_1',
        pillarSummary: '庚午 癸未 庚辰 辛巳',
        createdAt: now,
        updatedAt: now,
        input: BaziInput(
          gender: BaziGender.male,
          birthDateTime: DateTime(1990, 5, 15, 10, 0),
        ),
      ),
    );

    await tester.pumpWidget(const MaterialApp(home: BaziRuleEditorPage()));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('bazi_editor_case_selector')), findsOneWidget);

    await tester.tap(find.byKey(const Key('bazi_palette_tab_4')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('透官'));
    await tester.tap(find.text('透官'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('透财'));
    await tester.tap(find.text('透财'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('bazi_combo_chip_0')), findsOneWidget);
    expect(find.byKey(const Key('bazi_combo_chip_1')), findsOneWidget);
  });

  testWidgets('BaziCustomRulesPage filters by category and search query', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(home: BaziCustomRulesPage()));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('bazi_rules_search_field')), '驿马');
    await tester.pumpAndSettle();
    expect(find.text('驿马或巳亥相冲'), findsOneWidget);

    await tester.tap(find.byKey(const Key('bazi_rules_cat_婚姻')));
    await tester.pumpAndSettle();
    expect(find.text('当前筛选下无匹配规则'), findsOneWidget);
  });
}
