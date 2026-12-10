/// 八字五行能量统计与得令/得地/得势客观分析（纯 Dart，零 Flutter 依赖）。
library;

import '../di_zhi.dart';
import '../wu_xing.dart';
import 'bazi_hidden_stems.dart';
import 'bazi_models.dart';

class BaziStrengthReport {
  const BaziStrengthReport({
    required this.explicitCounts,
    required this.weightedScores,
    required this.monthSeasonState,
    required this.deLing,
    required this.rootPillars,
    required this.deDi,
    required this.stemHelpCount,
    required this.deShi,
    required this.samePartyRatio,
    required this.summaryLabel,
  });

  final Map<WuXing, int> explicitCounts;
  final Map<WuXing, double> weightedScores;
  final String monthSeasonState;
  final bool deLing;
  final List<String> rootPillars;
  final bool deDi;
  final int stemHelpCount;
  final bool deShi;
  final double samePartyRatio;
  final String summaryLabel;
}

class BaziStrengthAnalyzer {
  BaziStrengthAnalyzer._();

  static BaziStrengthReport analyze(BaziChart chart) {
    final explicit = {for (final w in WuXing.values) w: 0};
    final weighted = {for (final w in WuXing.values) w: 0.0};
    final natal = chart.pillars.take(4).toList();
    final dm = chart.dayMaster.wuXing;

    for (var i = 0; i < natal.length; i++) {
      final p = natal[i];
      explicit[p.gan.wuXing] = explicit[p.gan.wuXing]! + 1;
      explicit[p.zhi.wuXing] = explicit[p.zhi.wuXing]! + 1;
      weighted[p.gan.wuXing] = weighted[p.gan.wuXing]! + 1.0;

      final branchFactor = i == 1 ? 1.8 : 1.0;
      for (final h in p.hiddenStems) {
        final qiWeight = switch (h.qiType) {
          '本气' => 1.0,
          '中气' => 0.5,
          _ => 0.3,
        };
        weighted[h.gan.wuXing] = weighted[h.gan.wuXing]! + qiWeight * branchFactor;
      }
    }

    final monthSeason = _seasonState(dm, chart.month.zhi);
    final deLing = monthSeason == '旺' || monthSeason == '相';

    final rootPillars = <String>[];
    for (final p in natal) {
      final hasRoot = rawHiddenStemsFor(p.zhi).any(
        (g) => g.wuXing == dm || g.wuXing == dm.generatedBy,
      );
      if (hasRoot) rootPillars.add(p.role.label.substring(0, 1));
    }
    final deDi = rootPillars.isNotEmpty;

    var stemHelp = 0;
    for (final i in [0, 1, 3]) {
      final w = natal[i].gan.wuXing;
      if (w == dm || w == dm.generatedBy) stemHelp++;
    }
    final deShi = stemHelp >= 1;

    final totalScore = weighted.values.fold(0.0, (a, b) => a + b);
    final sameScore = weighted[dm]! + weighted[dm.generatedBy]!;
    final ratio = totalScore == 0 ? 0.5 : sameScore / totalScore;
    final label = ratio >= 0.56 ? '身偏旺' : (ratio <= 0.42 ? '身偏弱' : '中和');

    return BaziStrengthReport(
      explicitCounts: explicit,
      weightedScores: weighted,
      monthSeasonState: monthSeason,
      deLing: deLing,
      rootPillars: rootPillars,
      deDi: deDi,
      stemHelpCount: stemHelp,
      deShi: deShi,
      samePartyRatio: ratio,
      summaryLabel: label,
    );
  }

  static String _seasonState(WuXing dayMaster, DiZhi monthZhi) {
    final m = monthZhi.wuXing;
    if (m == dayMaster) return '旺';
    if (m.generates == dayMaster) return '相';
    if (dayMaster.generates == m) return '休';
    if (dayMaster.controls == m) return '囚';
    return '死';
  }
}
