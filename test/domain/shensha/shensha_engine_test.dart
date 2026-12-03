import 'package:flutter_test/flutter_test.dart';
import 'package:guayan_trainer/domain/shensha/shensha_engine.dart';
import 'package:guayan_trainer/domain/shensha/shensha_models.dart';

import 'shensha_golden_fixture.dart';

void main() {
  test('Golden A computes all confirmed date/month/day shen sha', () {
    final results = const ShenShaEngine().calculate(goldenShenShaContext);
    final values = {
      for (final result in results) result.displayName: result.value,
    };

    expect(results, hasLength(19));
    expect(values, containsPair('卦身', '酉'));
    expect(values, containsPair('香闺', '寅卯'));
    expect(values, containsPair('床帐', '子亥'));
    for (final entry in goldenDateMonthDayExpected.entries) {
      expect(values, containsPair(entry.key, entry.value));
    }
  });

  test('Golden B freezes gua shen and multi-branch order', () {
    final results = const ShenShaEngine().calculate(goldenShenShaContext);
    final byName = {for (final result in results) result.displayName: result};

    expect(byName['卦身']!.branches, ['酉']);
    expect(byName['香闺']!.branches, ['寅', '卯']);
    expect(byName['床帐']!.branches, ['子', '亥']);
    expect(byName['贵人']!.branches, ['卯', '巳']);
    expect(byName['贵人']!.ruleSetId, 'shensha.standard.v1');
    expect(byName['贵人']!.reasonSnapshot, '日干=癸 → 卯巳');
  });

  test('results round trip without losing identity or reason snapshot', () {
    final original = const ShenShaEngine()
        .calculate(goldenShenShaContext)
        .first;
    expect(original, ShenShaResult.fromJson(original.toJson()));
  });

  test('matches Mingyi ShenSha for GuaShen and TianXi across cases', () {
    Map<String, String> calc(String month, String day, int shiPos, bool symYang) {
      final results = const ShenShaEngine().calculate(
        ShenShaContext(
          yearGanZhi: '丙午',
          monthGanZhi: month,
          dayGanZhi: day,
          hourGanZhi: '戊戌',
          shiPosition: shiPos,
          shiIsYang: symYang,
        ),
      );
      return {for (final r in results) r.displayName: r.value};
    }

    // 风天小畜（shi=1，对称6爻阳）：卦身午、香闺申酉、床帐辰戌丑未；辛亥日天喜戌
    final xiaoXu = calc('己亥', '辛亥', 1, true);
    expect(xiaoXu['卦身'], '午');
    expect(xiaoXu['香闺'], '申酉');
    expect(xiaoXu['床帐'], '辰戌丑未');
    expect(xiaoXu['天喜'], '戌');

    // 山天大畜（shi=2，对称5爻阴）：卦身丑、香闺子亥、床帐申酉
    final daXu = calc('己亥', '辛亥', 2, false);
    expect(daXu['卦身'], '丑');
    expect(daXu['香闺'], '子亥');
    expect(daXu['床帐'], '申酉');

    // 地水师（shi=3，对称4爻阴）：卦身寅、香闺辰戌丑未、床帐巳午；己酉日天喜子
    final shi = calc('己亥', '己酉', 3, false);
    expect(shi['卦身'], '寅');
    expect(shi['天喜'], '子');

    // 雷风恒（shi=3，对称4爻阳）：卦身申、香闺寅卯、床帐子亥；庚寅日天喜未
    final heng = calc('丁酉', '庚寅', 3, true);
    expect(heng['卦身'], '申');
    expect(heng['天喜'], '未');
  });
}
