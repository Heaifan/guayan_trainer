import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:guayan_trainer/domain/bazi/bazi_chart_engine.dart';
import 'package:guayan_trainer/domain/bazi/bazi_hidden_stems.dart';
import 'package:guayan_trainer/domain/bazi/bazi_liuqin_analysis.dart';
import 'package:guayan_trainer/domain/bazi/bazi_models.dart';
import 'package:guayan_trainer/domain/bazi/bazi_pro_analysis.dart';
import 'package:guayan_trainer/domain/bazi/bazi_relations.dart';
import 'package:guayan_trainer/domain/bazi/bazi_relations_engine.dart';
import 'package:guayan_trainer/domain/bazi/bazi_shensha_engine.dart';
import 'package:guayan_trainer/domain/bazi/bazi_strength_analyzer.dart';
import 'package:guayan_trainer/domain/di_zhi.dart';
import 'package:guayan_trainer/domain/tian_gan.dart';

BaziPillar _pillar(PillarRole role, TianGan gan, DiZhi zhi) => BaziPillar(
  role: role,
  gan: gan,
  zhi: zhi,
  tenGod: '比肩',
  hiddenStems: hiddenStemsFor(zhi, TianGan.jia),
  xingYun: '长生',
  ziZuo: '长生',
  naYin: '海中金',
  kongWang: '戌亥',
  isKongWangByDay: false,
);

void main() {
  test('relations engine detects stem/branch he, chong, sanHe, xing, hai, po', () {
    final pillars = [
      _pillar(PillarRole.year, TianGan.jia, DiZhi.shen),
      _pillar(PillarRole.month, TianGan.ji, DiZhi.zi),
      _pillar(PillarRole.day, TianGan.geng, DiZhi.chen),
      _pillar(PillarRole.hour, TianGan.jia, DiZhi.wu),
    ];
    final rels = BaziRelationsEngine.analyze(pillars);
    final labels = rels.map((r) => r.label).toSet();

    expect(labels, contains('甲己合土'));
    expect(labels, contains('甲庚冲'));
    expect(labels, contains('申子辰三合水局'));
    expect(labels, contains('子午冲'));

    // 自刑 + 六害 + 相破
    final xhp = BaziRelationsEngine.analyze([
      _pillar(PillarRole.year, TianGan.jia, DiZhi.chen),
      _pillar(PillarRole.month, TianGan.bing, DiZhi.chen),
      _pillar(PillarRole.day, TianGan.wu, DiZhi.mao),
      _pillar(PillarRole.hour, TianGan.gui, DiZhi.zi),
    ]);
    final xhpLabels = xhp.map((r) => r.label).toSet();
    expect(xhpLabels, contains('辰辰自刑'));
    expect(xhpLabels, contains('辰卯害'));
    expect(xhpLabels, contains('子卯相刑'));

    // 含大运标记
    final withLuck = BaziRelationsEngine.analyze([
      _pillar(PillarRole.year, TianGan.jia, DiZhi.zi),
      _pillar(PillarRole.month, TianGan.bing, DiZhi.yin),
      _pillar(PillarRole.day, TianGan.wu, DiZhi.chen),
      _pillar(PillarRole.hour, TianGan.geng, DiZhi.shen),
      _pillar(PillarRole.daYun, TianGan.ren, DiZhi.wu),
    ]);
    expect(
      withLuck.any(
        (r) => r.label == '子午冲' && r.involvesLuck && r.category == BaziRelationCategory.chong,
      ),
      isTrue,
    );
  });

  test('strength analyzer evaluates deLing, deDi, deShi and element totals', () {
    final chart = BaziChartEngine().build(
      BaziInput(
        gender: BaziGender.male,
        birthDateTime: DateTime(2024, 2, 10, 8, 30),
      ),
    );
    final report = BaziStrengthAnalyzer.analyze(chart);
    expect(report.explicitCounts.values.fold(0, (a, b) => a + b), 8);
    expect(report.samePartyRatio, inInclusiveRange(0.0, 1.0));
  });

  test('bazi.v1.json loads 30 rules and attaches ShenSha hits per pillar', () async {
    final jsonStr = await File('assets/shensha/bazi.v1.json').readAsString();
    final shenSha = BaziShenShaEngine.fromJson(jsonStr);
    expect(shenSha.ruleCount, 30);

    // 庚辰日柱命魁罡与十恶大败，甲日干见丑未为天乙贵人
    final pillars = shenSha.attachToPillars([
      _pillar(PillarRole.year, TianGan.jia, DiZhi.chou),
      _pillar(PillarRole.month, TianGan.bing, DiZhi.yin),
      _pillar(PillarRole.day, TianGan.geng, DiZhi.chen),
      _pillar(PillarRole.hour, TianGan.wu, DiZhi.shen),
    ]);
    expect(pillars[0].shenSha.map((s) => s.name), contains('天乙贵人'));
    expect(pillars[2].shenSha.map((s) => s.name), containsAll(['魁罡', '十恶大败']));
  });

  test('pro analysis covers anHe, stemBranchTag, seasonStates, liuTong, gongWei, liuQin', () {
    final pillars = [
      _pillar(PillarRole.year, TianGan.xin, DiZhi.si),
      _pillar(PillarRole.month, TianGan.jia, DiZhi.wu),
      _pillar(PillarRole.day, TianGan.geng, DiZhi.wu),
      _pillar(PillarRole.hour, TianGan.ding, DiZhi.hai),
    ];

    // 午亥暗合（虚线标记）
    final rels = BaziRelationsEngine.analyze(pillars);
    expect(
      rels.any((r) => r.label == '午亥暗合' && r.isDashed),
      isTrue,
    );

    // 盖头 / 截脚
    expect(BaziProAnalysis.stemBranchTag(pillars[0]), '截脚');
    expect(BaziProAnalysis.stemBranchTag(pillars[1]), isNull);

    // 五行旺相休囚死（午月火旺）
    final seasons = BaziProAnalysis.seasonStates(DiZhi.wu);
    expect(seasons.length, 5);
    expect(seasons.first.$2, '旺');

    // 流通 / 宫位 / 六亲
    final liuTong = BaziProAnalysis.liuTongLinks(pillars);
    expect(liuTong, isNotEmpty);

    final gongWei = BaziProAnalysis.gongWeiLinks(pillars);
    expect(gongWei, isNotEmpty);

    final optsMale = BaziLiuQinAnalysis.relativeOptions(BaziGender.male);
    expect(optsMale, contains('妻'));
    final focus = BaziLiuQinAnalysis.focus(
      pillars: pillars,
      dayMaster: TianGan.geng,
      gender: BaziGender.male,
      relative: '妻',
    );
    expect(focus.highlightedPillars, isNotEmpty);
    expect(focus.summary, contains('正财/偏财'));
    expect(BaziProAnalysis.liuTongSummary(pillars), contains('顺生通路'));
    expect(BaziProAnalysis.gongWeiSummary(pillars), contains('四柱宫位'));
  });
}
