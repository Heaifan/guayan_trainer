/// 四柱八字排盘主引擎（纯 Dart，零 Flutter 依赖）。
library;

import '../calendar/calendar_pillars.dart';
import '../calendar/day/ganzhi_day.dart';
import '../calendar/day/xun_kong.dart';
import '../calendar/lunar_calendar.dart';
import '../calendar/solar_term/astronomical_solar_term_provider.dart';
import '../calendar/solar_term/month_branch_resolver.dart';
import '../calendar/solar_term/solar_term_id.dart';
import '../calendar/solar_term/solar_term_provider.dart';
import '../di_zhi.dart';
import '../tian_gan.dart';
import 'bazi_auxiliary.dart';
import 'bazi_hidden_stems.dart';
import 'bazi_luck_engine.dart';
import 'bazi_models.dart';
import 'bazi_shensha_engine.dart';
import 'bazi_ten_gods.dart';
import 'bazi_true_solar_time.dart';
import 'bazi_twelve_stages.dart';

class BaziChartEngine {
  BaziChartEngine({SolarTermProvider? provider, BaziShenShaEngine? shenShaEngine})
    : _provider =
          provider ?? AstronomicalSolarTermProvider(minYear: 1899, maxYear: 2101),
      _shenShaEngine = shenShaEngine;

  final SolarTermProvider _provider;
  final BaziShenShaEngine? _shenShaEngine;

  BaziChart build(BaziInput input) {
    final solar = input.useTrueSolarTime
        ? BaziTrueSolarTime.convert(
            input.birthDateTime,
            longitude: input.longitude,
          )
        : null;
    final effective = solar?.corrected ?? input.birthDateTime;
    final offsetMin = solar?.totalOffsetMinutes ?? 0.0;
    final instantUtc = DateTime.utc(
      effective.year,
      effective.month,
      effective.day,
      effective.hour,
      effective.minute,
      effective.second,
    ).subtract(const Duration(hours: 8));

    final liChun = _provider
        .termsOfYear(effective.year)
        .firstWhere((t) => t.id == SolarTermId.liChun);
    final baziYear = instantUtc.isBefore(liChun.instantUtc)
        ? effective.year - 1
        : effective.year;
    final yearGz = GanZhiDay.fromCycleIndex(((baziYear - 1984) % 60 + 60) % 60);

    final monthZhi = MonthBranchResolver(_provider).resolve(instantUtc);
    final monthStr = CalendarPillars.monthGanZhi(yearGz.gan, monthZhi.label);
    final monthGan = TianGan.fromLabel(monthStr.substring(0, 1));

    final baseDay = DateTime(effective.year, effective.month, effective.day);
    final dayDt = (effective.hour == 23 &&
            input.ziHourMode == ZiHourMode.changeDayAt23)
        ? baseDay.add(const Duration(days: 1))
        : baseDay;
    final dayGz = ganzhiDayOfDate(dayDt.year, dayDt.month, dayDt.day);

    final hourDayGan = (effective.hour == 23 &&
            input.ziHourMode == ZiHourMode.splitEarlyLate)
        ? ganzhiDayOfDate(
            dayDt.add(const Duration(days: 1)).year,
            dayDt.add(const Duration(days: 1)).month,
            dayDt.add(const Duration(days: 1)).day,
          ).gan
        : dayGz.gan;
    final hourStr = CalendarPillars.hourGanZhi(hourDayGan, effective.hour);
    final hourGan = TianGan.fromLabel(hourStr.substring(0, 1));
    final hourZhi = DiZhi.fromLabel(hourStr.substring(1));

    final dayMaster = dayGz.gan;
    final yearKw = xunKongOf(yearGz).label;
    final dayKw = xunKongOf(dayGz);

    var pillars = [
      _makePillar(PillarRole.year, yearGz.gan, yearGz.zhi, dayMaster, input.gender, dayKw, isDay: false),
      _makePillar(PillarRole.month, monthGan, monthZhi, dayMaster, input.gender, dayKw, isDay: false),
      _makePillar(PillarRole.day, dayGz.gan, dayGz.zhi, dayMaster, input.gender, dayKw, isDay: true),
      _makePillar(PillarRole.hour, hourGan, hourZhi, dayMaster, input.gender, dayKw, isDay: false),
    ];
    if (_shenShaEngine != null) {
      pillars = _shenShaEngine.attachToPillars(pillars);
    }

    final (qiYun, daYun) = BaziLuckEngine(_provider).compute(
      effectiveLocal: effective,
      instantUtc: instantUtc,
      gender: input.gender,
      yearGan: yearGz.gan,
      monthGan: monthGan,
      monthZhi: monthZhi,
      dayMaster: dayMaster,
    );

    return BaziChart(
      input: input,
      effectiveTime: effective,
      trueSolarOffsetMinutes: offsetMin,
      lunarLabel: LunarCalendar.dateFor(effective).displayLabel,
      pillars: pillars,
      yearKongWang: yearKw,
      dayKongWang: dayKw.label,
      termInfo: BaziAuxiliary.buildTermInfo(_provider, instantUtc, monthZhi),
      taiYuan: BaziAuxiliary.taiYuan(monthGan, monthZhi),
      mingGong: BaziAuxiliary.mingGong(yearGz.gan, monthZhi, hourZhi),
      shenGong: BaziAuxiliary.shenGong(yearGz.gan, monthZhi, hourZhi),
      qiYun: qiYun,
      daYun: daYun,
    );
  }

  BaziPillar _makePillar(
    PillarRole role,
    TianGan gan,
    DiZhi zhi,
    TianGan dayMaster,
    BaziGender gender,
    XunKong dayKw, {
    required bool isDay,
  }) {
    final gz = GanZhiDay.fromCycleIndex(BaziAuxiliary.cycleIndexOf(gan, zhi));
    return BaziPillar(
      role: role,
      gan: gan,
      zhi: zhi,
      tenGod: isDay ? gender.masterLabel : tenGodOf(dayMaster, gan).label,
      hiddenStems: hiddenStemsFor(zhi, dayMaster),
      xingYun: baziTwelveStage(dayMaster, zhi),
      ziZuo: baziTwelveStage(gan, zhi),
      naYin: CalendarPillars.naYinFor(gz.label),
      kongWang: xunKongOf(gz).label,
      isKongWangByDay: !isDay && dayKw.contains(zhi),
    );
  }
}
