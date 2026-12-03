import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:guayan_trainer/presentation/casting/casting_tokens.dart';
import 'package:guayan_trainer/presentation/rules/rule_folder_tree_page.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets(
    'uses the rules library palette and offers custom rule creation',
    (tester) async {
      await tester.pumpWidget(const MaterialApp(home: RuleFolderTreePage()));
      await tester.pumpAndSettle();

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
      final appBar = tester.widget<AppBar>(find.byType(AppBar).first);
      expect(scaffold.backgroundColor, CastingTokens.page);
      expect(appBar.backgroundColor, CastingTokens.surface);
      expect(find.byTooltip('新建规则'), findsOneWidget);
      expect(find.text('导入 JSON'), findsOneWidget);
    },
  );

  testWidgets(
    'new custom rule opens editor and saves into the uncategorized folder',
    (tester) async {
      await tester.pumpWidget(const MaterialApp(home: RuleFolderTreePage()));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('新建规则'));
      await tester.pumpAndSettle();
      expect(find.text('规则编辑器'), findsOneWidget);

      await tester.tap(find.text('点击添加条件'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('旬空'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('点击添加结果'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('标签'));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.save));
      await tester.pumpAndSettle();

      expect(find.text('规则编辑器'), findsNothing);
      expect(find.text('新规则'), findsOneWidget);

      final ruleTile = find.ancestor(
        of: find.text('新规则'),
        matching: find.byType(ListTile),
      );
      await tester.tap(
        find.descendant(of: ruleTile, matching: find.byType(Switch)),
      );
      await tester.pumpAndSettle();
      final prefs = await SharedPreferences.getInstance();
      final saved =
          jsonDecode(prefs.getString('guayan_custom_rules_v1')!) as List;
      expect((saved.single as Map)['enabled'], isFalse);
    },
  );
}
