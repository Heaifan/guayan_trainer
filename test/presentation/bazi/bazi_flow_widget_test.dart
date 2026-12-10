import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guayan_trainer/app/app_shell.dart';
import 'package:guayan_trainer/domain/bazi/bazi_shensha_engine.dart';
import 'package:guayan_trainer/services/bazi/bazi_case_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('AppShell defaults to LiuYao and runs complete BaZi SVG-aligned flow', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final jsonStr = File('assets/shensha/bazi.v1.json').readAsStringSync();
    final shenSha = BaziShenShaEngine.fromJson(jsonStr);
    final repo = await tester.runAsync(() => JsonBaziCaseRepository.open());

    await tester.pumpWidget(
      MaterialApp(
        home: AppShell(
          baziRepository: repo,
          baziShenShaEngine: shenSha,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 默认仍在六爻排卦
    expect(find.text('排卦'), findsWidgets);
    expect(find.byKey(const Key('mode_switch_bazi')), findsOneWidget);

    // 切至八字排盘页
    await tester.tap(find.byKey(const Key('mode_switch_bazi')));
    await tester.pumpAndSettle();

    expect(find.text('按时间排盘'), findsOneWidget);
    expect(find.byKey(const Key('bazi_time_selector')), findsOneWidget);

    // 填姓名并排盘
    await tester.enterText(find.byKey(const Key('bazi_name_field')), '王五');
    await tester.ensureVisible(find.byKey(const Key('bazi_cast_button')));
    await tester.tap(find.byKey(const Key('bazi_cast_button')));
    await tester.pumpAndSettle();

    // 默认停在「专业细盘」子页，展示元男、起运、且默认已并入当前流年+大运（含分组徽标）
    expect(find.textContaining('王五'), findsOneWidget);
    expect(find.text('元男'), findsOneWidget);
    expect(find.textContaining('起运：'), findsOneWidget);
    expect(find.text('原盘'), findsOneWidget);
    expect(find.text('大运'), findsWidgets);
    expect(find.text('流年'), findsWidgets);

    // 点选第一步流月，动态并入最左侧；再点选其他大运切换
    await tester.ensureVisible(find.byKey(const Key('bazi_liuyue_0')));
    await tester.tap(find.byKey(const Key('bazi_liuyue_0')));
    await tester.pumpAndSettle();
    expect(find.text('流月'), findsWidgets);

    await tester.ensureVisible(find.byKey(const Key('bazi_dayun_1')));
    await tester.tap(find.byKey(const Key('bazi_dayun_1')));
    await tester.pumpAndSettle();
    expect(find.text('大运'), findsWidgets);

    // 切换四维关系视图：流通 / 宫位 / 六亲
    await tester.ensureVisible(find.byKey(const Key('bazi_view_liuTong')));
    await tester.tap(find.byKey(const Key('bazi_view_liuTong')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('bazi_view_gongWei')));
    await tester.tap(find.byKey(const Key('bazi_view_gongWei')));
    await tester.pumpAndSettle();
    expect(find.text('年·祖上'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('bazi_view_liuQin')));
    await tester.tap(find.byKey(const Key('bazi_view_liuQin')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('bazi_tai_ming_shen_switch')));
    await tester.tap(find.byKey(const Key('bazi_tai_ming_shen_switch')));
    await tester.pumpAndSettle();

    // 切到「旺衰详析」子页
    await tester.ensureVisible(find.byKey(const Key('bazi_subtab_detail')));
    await tester.tap(find.byKey(const Key('bazi_subtab_detail')));
    await tester.pumpAndSettle();
    expect(find.text('五行能量与旺衰透视'), findsOneWidget);
    expect(find.text('胎元 · 命宫 · 身宫'), findsOneWidget);
    expect(find.text('神煞分类总览'), findsOneWidget);

    // 切到「断事笔记」子页
    await tester.ensureVisible(find.byKey(const Key('bazi_subtab_notes')));
    await tester.tap(find.byKey(const Key('bazi_subtab_notes')));
    await tester.pumpAndSettle();
    expect(find.text('断事笔记'), findsNWidgets(2));

    // 切回「专业细盘」
    await tester.tap(find.byKey(const Key('bazi_subtab_chart')));
    await tester.pumpAndSettle();
    expect(find.textContaining('起运：'), findsOneWidget);

    // 切至「命例」Tab 验证保存记录与性别筛选
    await tester.tap(find.text('命例'));
    await tester.pumpAndSettle();
    expect(find.text('王五'), findsOneWidget);
    expect(find.text('共 1 例'), findsOneWidget);

    await tester.tap(find.byKey(const Key('bazi_cases_filter_female')));
    await tester.pumpAndSettle();
    expect(find.text('共 0 例'), findsOneWidget);

    await tester.tap(find.byKey(const Key('bazi_cases_filter_male')));
    await tester.pumpAndSettle();
    expect(find.text('共 1 例'), findsOneWidget);

    // 切至「排盘」Tab 验证最近排盘卡片
    await tester.tap(find.text('排盘').last);
    await tester.pumpAndSettle();
    expect(find.text('最近排盘'), findsOneWidget);
    expect(find.text('王五'), findsNWidgets(2));

    // 切回六爻模式
    await tester.tap(find.byKey(const Key('mode_switch_liuyao')));
    await tester.pumpAndSettle();
    expect(find.text('排卦'), findsWidgets);
  });
}
