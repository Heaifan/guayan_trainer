import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guayan_trainer/domain/rules/editor/custom_rule_service.dart';
import 'package:guayan_trainer/domain/rules/editor/custom_rule_store.dart';
import 'package:guayan_trainer/domain/rules/editor/user_governance_state.dart';
import 'package:guayan_trainer/presentation/rules/rule_editor_page.dart';

void main() {
  Future<void> tapText(WidgetTester tester, String label) async {
    var finder = find.text(label);
    if (finder.evaluate().isEmpty) {
      final listView = find.byType(Scrollable).last;
      await tester.scrollUntilVisible(finder, 120, scrollable: listView);
      await tester.pumpAndSettle();
      finder = find.text(label);
    }
    final target = finder.last;
    await tester.ensureVisible(target);
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<void> tapDeleteOnObjectInRowContaining(
    WidgetTester tester,
    String rowText,
    String objText,
  ) async {
    final anchor = find.text(rowText).first;
    await tester.ensureVisible(anchor);
    final row = find.ancestor(of: anchor, matching: find.byType(Wrap)).first;
    final objChip = find.descendant(of: row, matching: find.text(objText)).first;
    final objContainer = find
        .ancestor(of: objChip, matching: find.byType(Stack))
        .first;
    final closeIcon = find.descendant(
      of: objContainer,
      matching: find.byIcon(Icons.close_rounded),
    );
    await tester.tap(closeIcon.first);
    await tester.pumpAndSettle();
  }

  testWidgets('exhaustive button & combination check on RuleEditorPage', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final service = CustomRuleService(CustomRuleStore(), UserGovernanceState());
    await tester.pumpWidget(
      MaterialApp(home: RuleEditorPage(service: service)),
    );
    await tester.pumpAndSettle();

    // 1. 连续添加 4 个条件：爻位为、六亲为、六神为、地支为（默认对象为世爻，不再是五爻为五爻）
    for (final cond in ['爻位为', '六亲为', '六神为', '地支为']) {
      await tapText(tester, '添加条件');
      await tapText(tester, cond);
    }
    expect(find.text('世爻'), findsNWidgets(4));
    expect(find.text('[选择对象]'), findsNothing);

    // 2. 把第一行对象改成「任一爻」，验证不会出现多余嵌套「若」，也不会出现 [选择对象]
    await tapText(tester, '世爻');
    await tapText(tester, '任一爻');
    expect(find.text('任一爻'), findsWidgets);
    // 根节点只有 1 个「若」（不再出现第 2 个嵌套「若」）
    expect(find.text('若'), findsOneWidget);
    expect(find.text('[选择对象]'), findsNothing);

    // 3. 删掉一个对象产生 [选择对象]，再点击 [选择对象] 选回具体对象，验证可正常修复
    await tapDeleteOnObjectInRowContaining(tester, '六亲', '任一爻');
    expect(find.text('[选择对象]'), findsOneWidget);
    await tapText(tester, '[选择对象]');
    await tapText(tester, '四爻');
    expect(find.text('[选择对象]'), findsNothing);
    expect(find.text('四爻'), findsOneWidget);

    // 4. 点「添加范围」->「全部」，不会叠加多个「若」或双层量词
    await tapText(tester, '添加范围');
    await tapText(tester, '全部');
    expect(find.text('若'), findsOneWidget);

    // 5. 「整组：且 ⇄ 或」切换，再切回
    await tapText(tester, '整组：且 ⇄ 或');
    expect(find.text('或'), findsWidgets);
    await tapText(tester, '整组：或 ⇄ 且');
    expect(find.text('且'), findsWidgets);

    // 6. 点行内「且」->「设为 或（满足其一）」->「切换 非（否定此条件）」->「撤销/重做」
    await tapText(tester, '且');
    await tapText(tester, '设为 或（满足其一）');
    await tapText(tester, '或');
    await tapText(tester, '切换 非（否定此条件）');
    expect(find.text('非'), findsOneWidget);

    // 撤销两次回到未加非/未改或之前
    await tester.tap(find.byIcon(Icons.undo_rounded));
    await tester.pumpAndSettle();
    expect(find.text('非'), findsNothing);
    await tester.tap(find.byIcon(Icons.redo_rounded));
    await tester.pumpAndSettle();
    expect(find.text('非'), findsOneWidget);

    // 7. 「嵌套若组」->「全部满足（且）」，依然只保留 1 个「若」
    await tapText(tester, '嵌套若组');
    await tapText(tester, '全部满足（且）');
    expect(find.text('若'), findsOneWidget);

    // 8. 「添加结果」->「取象」->「道路」；「并列若则」
    await tapText(tester, '添加结果');
    await tapText(tester, '取象');
    await tapText(tester, '并列若则');
    expect(find.text('则'), findsNWidgets(2));

    // 9. 打开 AST JSON 检查无崩溃
    await tester.tap(find.byIcon(Icons.data_object));
    await tester.pumpAndSettle();
    expect(find.text('AST JSON'), findsOneWidget);
    await tapText(tester, '关闭');
  });

  testWidgets('simple object-only and step-by-step blank block flows', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final service = CustomRuleService(CustomRuleStore(), UserGovernanceState());

    // Flow A: 若 五爻 则 取象 道路（无多余“恒成立”“任一爻”）
    await tester.pumpWidget(MaterialApp(home: RuleEditorPage(service: service)));
    await tester.pumpAndSettle();
    await tapText(tester, '点击添加条件');
    await tapText(tester, '仅选对象（如：五爻）');
    await tapText(tester, '五爻');
    await tapText(tester, '点击添加结果');
    await tapText(tester, '取象');
    await tapText(tester, '[选择结果值]');
    await tester.enterText(find.byType(TextField).last, '道路');
    await tapText(tester, '确定');
    expect(find.text('五爻'), findsOneWidget);
    expect(find.text('恒成立'), findsNothing);
    expect(find.text('任一爻'), findsNothing);
    expect(find.text('取象'), findsOneWidget);
    expect(find.text('道路'), findsOneWidget);

    // Flow B: 空白积木（逐个拼接） -> [选择对象] -> 四爻 -> [选择条件] -> 爻位
    await tapText(tester, '添加条件');
    await tapText(tester, '空白积木（逐个拼接）');
    expect(find.text('[选择对象]'), findsOneWidget);
    expect(find.text('[选择条件]'), findsOneWidget);
    await tapText(tester, '[选择对象]');
    await tapText(tester, '四爻');
    await tapText(tester, '[选择条件]');
    await tapText(tester, '爻位');
    expect(find.text('[选择对象]'), findsNothing);
    expect(find.text('[选择条件]'), findsNothing);
    expect(find.text('四爻'), findsOneWidget);
    expect(find.text('爻位'), findsOneWidget);
  });

  testWidgets('一爻水，二爻木则为桥：同页修改多行对象互不覆盖', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final service = CustomRuleService(CustomRuleStore(), UserGovernanceState());
    await tester.pumpWidget(MaterialApp(home: RuleEditorPage(service: service)));
    await tester.pumpAndSettle();

    await tapText(tester, '点击添加条件');
    await tapText(tester, '五行为');
    await tapText(tester, '添加条件');
    await tapText(tester, '五行为');

    // 第一行改初爻、水
    await tester.tap(find.text('世爻').first);
    await tester.pumpAndSettle();
    await tapText(tester, '初爻');
    await tester.tap(find.text('金').first);
    await tester.pumpAndSettle();
    await tapText(tester, '水');

    // 第二行改二爻、木（不应把第一行的初爻覆盖掉）
    await tester.tap(find.text('世爻').last);
    await tester.pumpAndSettle();
    await tapText(tester, '二爻');
    await tester.tap(find.text('金').last);
    await tester.pumpAndSettle();
    await tapText(tester, '木');

    expect(find.text('初爻'), findsOneWidget);
    expect(find.text('二爻'), findsOneWidget);
    expect(find.text('水'), findsOneWidget);
    expect(find.text('木'), findsOneWidget);
  });
}
