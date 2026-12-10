/// 胎元、命宫、身宫及人元司令分野计算（纯 Dart，零 Flutter 依赖）。
library;

import '../calendar/calendar_pillars.dart';
import '../calendar/day/ganzhi_day.dart';
import '../calendar/day/xun_kong.dart';
import '../calendar/solar_term/solar_term.dart';
import '../calendar/solar_term/solar_term_provider.dart';
import '../di_zhi.dart';
import '../tian_gan.dart';
import 'bazi_models.dart';

class BaziAuxiliary {
  BaziAuxiliary._();

  static int cycleIndexOf(TianGan gan, DiZhi zhi) {
    for (var i = 0; i < 60; i++) {
      if (TianGan.fromCycleIndex(i) == gan && DiZhi.values[i % 12] == zhi) {
        return i;
      }
    }
    throw ArgumentError('非法干支组合：${gan.label}${zhi.label}');
  }

  static GanZhiPair pairOf(TianGan gan, DiZhi zhi) {
    final idx = cycleIndexOf(gan, zhi);
    return GanZhiPair(
      gan: gan,
      zhi: zhi,
      naYin: CalendarPillars.naYinFor('${gan.label}${zhi.label}'),
      kongWang: xunKongOf(GanZhiDay.fromCycleIndex(idx)).label,
    );
  }

  /// 胎元：月干进一位，月支进三位。
  static GanZhiPair taiYuan(TianGan monthGan, DiZhi monthZhi) {
    final gan = TianGan.values[(monthGan.index + 1) % 10];
    final zhi = DiZhi.values[(monthZhi.index + 3) % 12];
    return pairOf(gan, zhi);
  }

  /// 命宫：寅=1..丑=12，14 - (月支 + 时支)，五虎遁求干。
  static GanZhiPair mingGong(TianGan yearGan, DiZhi monthZhi, DiZhi hourZhi) {
    final mYin = (monthZhi.index - 2 + 12) % 12 + 1;
    final hYin = (hourZhi.index - 2 + 12) % 12 + 1;
    final mingYin = ((14 - mYin - hYin - 1) % 12 + 12) % 12 + 1;
    final zhi = DiZhi.values[(mingYin + 1) % 12];
    final ganZhi = CalendarPillars.monthGanZhi(yearGan, zhi.label);
    return pairOf(TianGan.fromLabel(ganZhi.substring(0, 1)), zhi);
  }

  /// 身宫：寅=1..丑=12，月支 + 时支 + 2，五虎遁求干。
  static GanZhiPair shenGong(TianGan yearGan, DiZhi monthZhi, DiZhi hourZhi) {
    final mYin = (monthZhi.index - 2 + 12) % 12 + 1;
    final hYin = (hourZhi.index - 2 + 12) % 12 + 1;
    final shenYin = ((mYin + hYin + 2 - 1) % 12) + 1;
    final zhi = DiZhi.values[(shenYin + 1) % 12];
    final ganZhi = CalendarPillars.monthGanZhi(yearGan, zhi.label);
    return pairOf(TianGan.fromLabel(ganZhi.substring(0, 1)), zhi);
  }

  /// 人元司令分野（按交节后天数查当令藏干）。
  static TianGan commanderStem(DiZhi monthZhi, int daysSinceTerm) {
    final segments = _commanderTable[monthZhi]!;
    var passed = 0;
    for (final (stem, span) in segments) {
      passed += span;
      if (daysSinceTerm < passed) return stem;
    }
    return segments.last.$1;
  }

  /// 节气上下文与司令分野计算。
  static BaziSolarTermInfo buildTermInfo(
    SolarTermProvider provider,
    DateTime instantUtc,
    DiZhi monthZhi,
  ) {
    final terms = <SolarTerm>[
      for (final y in [instantUtc.year - 1, instantUtc.year, instantUtc.year + 1])
        ...provider.termsOfYear(y),
    ]..sort((a, b) => a.instantUtc.compareTo(b.instantUtc));
    final cur = terms.lastWhere((t) => !t.instantUtc.isAfter(instantUtc));
    final next = terms.firstWhere((t) => t.instantUtc.isAfter(instantUtc));
    final diff = instantUtc.difference(cur.instantUtc);
    final monthTerms = terms.where((t) => t.id.isMonthStart).toList();
    final curJie = monthTerms.lastWhere((t) => !t.instantUtc.isAfter(instantUtc));
    final jieDays = instantUtc.difference(curJie.instantUtc).inDays;
    return BaziSolarTermInfo(
      currentTerm: cur.id.label,
      elapsedText: '${cur.id.label}后${diff.inDays}天${diff.inHours % 24}时',
      nextTerm: next.id.label,
      commanderStem: commanderStem(monthZhi, jieDays),
    );
  }
}

const Map<DiZhi, List<(TianGan, int)>> _commanderTable = {
  DiZhi.yin: [(TianGan.wu, 7), (TianGan.bing, 7), (TianGan.jia, 16)],
  DiZhi.mao: [(TianGan.jia, 10), (TianGan.yi, 20)],
  DiZhi.chen: [(TianGan.yi, 9), (TianGan.gui, 3), (TianGan.wu, 18)],
  DiZhi.si: [(TianGan.wu, 5), (TianGan.geng, 9), (TianGan.bing, 16)],
  DiZhi.wu: [(TianGan.bing, 10), (TianGan.ji, 9), (TianGan.ding, 11)],
  DiZhi.wei: [(TianGan.ding, 9), (TianGan.yi, 3), (TianGan.ji, 18)],
  DiZhi.shen: [(TianGan.wu, 10), (TianGan.ren, 3), (TianGan.geng, 17)],
  DiZhi.you: [(TianGan.geng, 10), (TianGan.xin, 20)],
  DiZhi.xu: [(TianGan.xin, 9), (TianGan.ding, 3), (TianGan.wu, 18)],
  DiZhi.hai: [(TianGan.wu, 7), (TianGan.jia, 5), (TianGan.ren, 18)],
  DiZhi.zi: [(TianGan.ren, 10), (TianGan.gui, 20)],
  DiZhi.chou: [(TianGan.gui, 9), (TianGan.xin, 3), (TianGan.ji, 18)],
};
