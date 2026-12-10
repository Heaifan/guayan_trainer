/// 八字起运、大运、流年、流月推演（纯 Dart，零 Flutter 依赖）。
library;

import '../calendar/calendar_pillars.dart';
import '../calendar/day/ganzhi_day.dart';
import '../calendar/solar_term/solar_term.dart';
import '../calendar/solar_term/solar_term_provider.dart';
import '../di_zhi.dart';
import '../tian_gan.dart';
import 'bazi_auxiliary.dart';
import 'bazi_models.dart';
import 'bazi_ten_gods.dart';
import 'bazi_twelve_stages.dart';

class BaziLuckEngine {
  const BaziLuckEngine(this._provider);

  final SolarTermProvider _provider;

  (QiYunInfo, List<DaYunStep>) compute({
    required DateTime effectiveLocal,
    required DateTime instantUtc,
    required BaziGender gender,
    required TianGan yearGan,
    required TianGan monthGan,
    required DiZhi monthZhi,
    required TianGan dayMaster,
  }) {
    final isForward =
        (yearGan.isYang && gender == BaziGender.male) ||
        (!yearGan.isYang && gender == BaziGender.female);
    final boundaries = _monthTermsAround(instantUtc.year);
    final target = isForward
        ? boundaries.firstWhere((t) => !t.instantUtc.isBefore(instantUtc))
        : boundaries.lastWhere((t) => !t.instantUtc.isAfter(instantUtc));
    final deltaMin = target.instantUtc.difference(instantUtc).inMinutes.abs();
    var years = deltaMin ~/ 4320;
    var months = (deltaMin % 4320) ~/ 360;
    var days = (((deltaMin % 4320) % 360) / 12.0).round();
    if (days >= 30) {
      months += 1;
      days -= 30;
    }
    if (months >= 12) {
      years += 1;
      months -= 12;
    }
    final startSolar = _addYmd(effectiveLocal, years, months, days);
    final startVirtualAge = startSolar.year - effectiveLocal.year + 1;
    final qiYun = QiYunInfo(
      isForward: isForward,
      startYears: years,
      startMonths: months,
      startDays: days,
      startSolarDate: startSolar,
      startVirtualAge: startVirtualAge,
      targetTermLabel: target.id.label,
    );
    final monthCycle = BaziAuxiliary.cycleIndexOf(monthGan, monthZhi);
    final steps = <DaYunStep>[];
    for (var i = 1; i <= 10; i++) {
      final cycle = isForward
          ? (monthCycle + i) % 60
          : ((monthCycle - i) % 60 + 60) % 60;
      final gz = GanZhiDay.fromCycleIndex(cycle);
      final sYear = startSolar.year + (i - 1) * 10;
      final sAge = startVirtualAge + (i - 1) * 10;
      steps.add(
        DaYunStep(
          index: i,
          gan: gz.gan,
          zhi: gz.zhi,
          tenGod: tenGodOf(dayMaster, gz.gan).label,
          startAge: sAge,
          endAge: sAge + 9,
          startYear: sYear,
          endYear: sYear + 9,
          naYin: CalendarPillars.naYinFor(gz.label),
          xingYun: baziTwelveStage(dayMaster, gz.zhi),
          ziZuo: baziTwelveStage(gz.gan, gz.zhi),
          liuNian: _buildLiuNian(sYear, effectiveLocal.year, dayMaster),
        ),
      );
    }
    return (qiYun, steps);
  }

  static List<LiuYueItem> liuYueOf(int year, TianGan dayMaster) {
    const terms = ['立春', '惊蛰', '清明', '立夏', '芒种', '小暑', '立秋', '白露', '寒露', '立冬', '大雪', '小寒'];
    final yIdx = ((year - 1984) % 60 + 60) % 60;
    final yearGan = TianGan.fromCycleIndex(yIdx);
    return [
      for (var m = 0; m < 12; m++)
        () {
          final zhi = DiZhi.values[(2 + m) % 12];
          final gz = CalendarPillars.monthGanZhi(yearGan, zhi.label);
          final gan = TianGan.fromLabel(gz.substring(0, 1));
          return LiuYueItem(
            monthIndex: m + 1,
            termLabel: terms[m],
            gan: gan,
            zhi: zhi,
            tenGod: tenGodOf(dayMaster, gan).label,
            naYin: CalendarPillars.naYinFor(gz),
          );
        }(),
    ];
  }

  List<LiuNianItem> _buildLiuNian(int startYear, int birthYear, TianGan dayMaster) {
    return [
      for (var k = 0; k < 10; k++)
        () {
          final y = startYear + k;
          final gz = GanZhiDay.fromCycleIndex(((y - 1984) % 60 + 60) % 60);
          return LiuNianItem(
            year: y,
            age: y - birthYear + 1,
            gan: gz.gan,
            zhi: gz.zhi,
            tenGod: tenGodOf(dayMaster, gz.gan).label,
            naYin: CalendarPillars.naYinFor(gz.label),
            xingYun: baziTwelveStage(dayMaster, gz.zhi),
            ziZuo: baziTwelveStage(gz.gan, gz.zhi),
          );
        }(),
    ];
  }

  List<SolarTerm> _monthTermsAround(int year) {
    final list = <SolarTerm>[
      for (final y in [year - 1, year, year + 1])
        for (final t in _provider.termsOfYear(y))
          if (t.id.isMonthStart) t,
    ];
    list.sort((a, b) => a.instantUtc.compareTo(b.instantUtc));
    return list;
  }

  static DateTime _addYmd(DateTime base, int years, int months, int days) {
    var y = base.year + years + (base.month + months - 1) ~/ 12;
    var m = (base.month + months - 1) % 12 + 1;
    final maxD = daysInMonth(y, m);
    final d = base.day > maxD ? maxD : base.day;
    return DateTime(y, m, d, base.hour, base.minute).add(Duration(days: days));
  }
}
