/// 四柱反查公历时刻（1900–2100，纯 Dart，零 Flutter 依赖）。
library;

import '../calendar/calendar_pillars.dart';
import '../calendar/day/ganzhi_day.dart';
import '../calendar/solar_term/astronomical_solar_term_provider.dart';
import '../calendar/solar_term/month_branch_resolver.dart';
import '../calendar/solar_term/solar_term.dart';
import '../calendar/solar_term/solar_term_id.dart';
import '../calendar/solar_term/solar_term_provider.dart';
import '../di_zhi.dart';
import '../tian_gan.dart';

class BaziReverseMatch {
  const BaziReverseMatch({required this.dateTime, required this.note});

  final DateTime dateTime;
  final String note;
}

class BaziReverseLookup {
  BaziReverseLookup({SolarTermProvider? provider})
    : _provider =
          provider ?? AstronomicalSolarTermProvider(minYear: 1899, maxYear: 2101);

  final SolarTermProvider _provider;

  /// 根据四柱干支反查 1900–2100 年内匹配的本地北京时间。
  List<BaziReverseMatch> find({
    required TianGan yearGan,
    required DiZhi yearZhi,
    required TianGan monthGan,
    required DiZhi monthZhi,
    required TianGan dayGan,
    required DiZhi dayZhi,
    required TianGan hourGan,
    required DiZhi hourZhi,
  }) {
    if (CalendarPillars.monthGanZhi(yearGan, monthZhi.label) !=
        '${monthGan.label}${monthZhi.label}') {
      return const [];
    }
    final expectedLate = CalendarPillars.hourGanZhiForBranch(
      TianGan.values[(dayGan.index + 1) % 10],
      0,
    );
    final expectedNormal = CalendarPillars.hourGanZhiForBranch(
      dayGan,
      hourZhi.index,
    );
    final isNormalHour = expectedNormal == '${hourGan.label}${hourZhi.label}';
    final isLateZi = hourZhi == DiZhi.zi &&
        expectedLate == '${hourGan.label}${hourZhi.label}';
    if (!isNormalHour && !isLateZi) return const [];

    final yearCycle = _cycleOf(yearGan, yearZhi);
    final dayCycle = _cycleOf(dayGan, dayZhi);
    final resolver = MonthBranchResolver(_provider);
    final matches = <BaziReverseMatch>[];

    for (var y = 1900; y <= 2100; y++) {
      if (((y - 1984) % 60 + 60) % 60 != yearCycle) continue;
      final interval = _monthInterval(y, monthZhi);
      if (interval == null) continue;
      final startLocal = interval.$1.add(const Duration(hours: 8));
      final endLocal = interval.$2.add(const Duration(hours: 8));
      var d = DateTime(startLocal.year, startLocal.month, startLocal.day);
      final last = DateTime(endLocal.year, endLocal.month, endLocal.day);
      while (!d.isAfter(last)) {
        if (ganzhiDayOfDate(d.year, d.month, d.day).cycleIndex == dayCycle) {
          final hours = <int>[
            if (isNormalHour) hourZhi == DiZhi.zi ? 0 : hourZhi.index * 2,
            if (isLateZi) 23,
          ];
          for (final h in hours) {
            final cand = DateTime(d.year, d.month, d.day, h, 30);
            final utc = DateTime.utc(
              cand.year,
              cand.month,
              cand.day,
              cand.hour,
              cand.minute,
              cand.second,
            ).subtract(const Duration(hours: 8));
            final liChun = _provider
                .termsOfYear(cand.year)
                .firstWhere((t) => t.id == SolarTermId.liChun);
            final effYear = utc.isBefore(liChun.instantUtc) ? cand.year - 1 : cand.year;
            if (effYear == y && resolver.resolve(utc) == monthZhi) {
              matches.add(
                BaziReverseMatch(
                  dateTime: cand,
                  note: h == 23 ? '晚子时' : '${hourZhi.label}时',
                ),
              );
            }
          }
        }
        d = d.add(const Duration(days: 1));
      }
    }
    return matches;
  }

  (DateTime, DateTime)? _monthInterval(int baziYear, DiZhi monthZhi) {
    final terms = <SolarTerm>[
      for (final y in [baziYear, baziYear + 1])
        for (final t in _provider.termsOfYear(y))
          if (t.id.isMonthStart) t,
    ]..sort((a, b) => a.instantUtc.compareTo(b.instantUtc));
    final startIdx = terms.indexWhere(
      (t) => t.id.monthBranch == monthZhi &&
          (monthZhi != DiZhi.chou && monthZhi != DiZhi.zi
              ? t.instantUtc.year == baziYear
              : t.instantUtc.year >= baziYear),
    );
    if (startIdx < 0 || startIdx + 1 >= terms.length) return null;
    // 确保子月、丑月取的是该八字年岁尾的那一轮
    final validIdx = (monthZhi == DiZhi.zi || monthZhi == DiZhi.chou)
        ? terms.indexWhere(
            (t) => t.id.monthBranch == monthZhi &&
                ((monthZhi == DiZhi.zi && t.instantUtc.year == baziYear) ||
                    (monthZhi == DiZhi.chou && t.instantUtc.year == baziYear + 1)),
          )
        : startIdx;
    if (validIdx < 0 || validIdx + 1 >= terms.length) return null;
    return (terms[validIdx].instantUtc, terms[validIdx + 1].instantUtc);
  }

  static int _cycleOf(TianGan gan, DiZhi zhi) {
    for (var i = 0; i < 60; i++) {
      if (TianGan.fromCycleIndex(i) == gan && DiZhi.values[i % 12] == zhi) {
        return i;
      }
    }
    throw ArgumentError('非法干支：${gan.label}${zhi.label}');
  }
}
