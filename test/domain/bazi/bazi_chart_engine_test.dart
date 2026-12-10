import 'package:flutter_test/flutter_test.dart';
import 'package:guayan_trainer/domain/bazi/bazi_auxiliary.dart';
import 'package:guayan_trainer/domain/bazi/bazi_chart_engine.dart';
import 'package:guayan_trainer/domain/bazi/bazi_hidden_stems.dart';
import 'package:guayan_trainer/domain/bazi/bazi_models.dart';
import 'package:guayan_trainer/domain/bazi/bazi_reverse_lookup.dart';
import 'package:guayan_trainer/domain/bazi/bazi_ten_gods.dart';
import 'package:guayan_trainer/domain/bazi/bazi_true_solar_time.dart';
import 'package:guayan_trainer/domain/bazi/bazi_twelve_stages.dart';
import 'package:guayan_trainer/domain/calendar/calendar_pillars.dart';
import 'package:guayan_trainer/domain/calendar/day/ganzhi_day.dart';
import 'package:guayan_trainer/domain/di_zhi.dart';
import 'package:guayan_trainer/domain/tian_gan.dart';

void main() {
  final engine = BaziChartEngine();

  test('LiChun boundary switches year and month pillars accurately', () {
    final before = engine.build(
      BaziInput(
        gender: BaziGender.male,
        birthDateTime: DateTime(2024, 2, 4, 16, 10),
      ),
    );
    final after = engine.build(
      BaziInput(
        gender: BaziGender.male,
        birthDateTime: DateTime(2024, 2, 4, 16, 40),
      ),
    );

    expect(before.year.label, '癸卯');
    expect(before.month.label, '乙丑');
    expect(after.year.label, '甲辰');
    expect(after.month.label, '丙寅');
  });

  test('QingMing boundary switches month pillar from Mao to Chen', () {
    final before = engine.build(
      BaziInput(
        gender: BaziGender.female,
        birthDateTime: DateTime(2024, 4, 4, 14, 30),
      ),
    );
    final after = engine.build(
      BaziInput(
        gender: BaziGender.female,
        birthDateTime: DateTime(2024, 4, 4, 15, 30),
      ),
    );

    expect(before.month.label, '丁卯');
    expect(after.month.label, '戊辰');
  });

  test('early and late Zi hour modes match WenZhen standard', () {
    final d1 = ganzhiDayOfDate(2024, 5, 15);
    final d2 = ganzhiDayOfDate(2024, 5, 16);
    final expectedHour = CalendarPillars.hourGanZhiForBranch(d2.gan, 0);

    final splitLate = engine.build(
      BaziInput(
        gender: BaziGender.male,
        birthDateTime: DateTime(2024, 5, 15, 23, 30),
        ziHourMode: ZiHourMode.splitEarlyLate,
      ),
    );
    expect(splitLate.day.label, d1.label);
    expect(splitLate.hour.label, expectedHour);

    final changeAt23 = engine.build(
      BaziInput(
        gender: BaziGender.male,
        birthDateTime: DateTime(2024, 5, 15, 23, 30),
        ziHourMode: ZiHourMode.changeDayAt23,
      ),
    );
    expect(changeAt23.day.label, d2.label);
    expect(changeAt23.hour.label, expectedHour);

    final earlyZiSplit = engine.build(
      BaziInput(
        gender: BaziGender.male,
        birthDateTime: DateTime(2024, 5, 16, 0, 30),
        ziHourMode: ZiHourMode.splitEarlyLate,
      ),
    );
    expect(earlyZiSplit.day.label, d2.label);
    expect(earlyZiSplit.hour.label, expectedHour);
  });

  test('ten gods, hidden stems, and twelve stages (fire-earth same palace)', () {
    expect(tenGodOf(TianGan.jia, TianGan.jia), TenGod.biJian);
    expect(tenGodOf(TianGan.jia, TianGan.yi), TenGod.jieCai);
    expect(tenGodOf(TianGan.jia, TianGan.geng), TenGod.qiSha);
    expect(tenGodOf(TianGan.jia, TianGan.gui), TenGod.zhengYin);

    final chenHidden = hiddenStemsFor(DiZhi.chen, TianGan.jia);
    expect(chenHidden.map((e) => e.gan), [TianGan.wu, TianGan.yi, TianGan.gui]);
    expect(chenHidden.map((e) => e.tenGod), [
      TenGod.pianCai,
      TenGod.jieCai,
      TenGod.zhengYin,
    ]);

    expect(baziTwelveStage(TianGan.jia, DiZhi.hai), '长生');
    expect(baziTwelveStage(TianGan.yi, DiZhi.wu), '长生');
    expect(baziTwelveStage(TianGan.yi, DiZhi.si), '沐浴');
    expect(baziTwelveStage(TianGan.wu, DiZhi.yin), '长生');
    expect(baziTwelveStage(TianGan.ji, DiZhi.you), '长生');
  });

  test('taiYuan, mingGong, and shenGong match standard formulas', () {
    final ty = BaziAuxiliary.taiYuan(TianGan.jia, DiZhi.yin);
    expect(ty.label, '乙巳');
    final mg = BaziAuxiliary.mingGong(TianGan.jia, DiZhi.yin, DiZhi.zi);
    expect(mg.label, '丁卯');
    final sg = BaziAuxiliary.shenGong(TianGan.jia, DiZhi.yin, DiZhi.zi);
    expect(sg.label, '丁卯');
  });

  test('true solar time adjusts longitude and equation of time', () {
    final bj = BaziTrueSolarTime.convert(
      DateTime(2024, 6, 15, 12, 0),
      longitude: 120.0,
    );
    expect(bj.longitudeOffsetMinutes, 0.0);
    expect(bj.eotMinutes.abs(), lessThan(20.0));

    final urumqi = engine.build(
      BaziInput(
        gender: BaziGender.male,
        birthDateTime: DateTime(2024, 6, 15, 12, 0),
        useTrueSolarTime: true,
        longitude: 87.62,
        cityName: '乌鲁木齐',
      ),
    );
    expect(urumqi.trueSolarOffsetMinutes, lessThan(-120));
    expect(urumqi.effectiveTime.hour, 9);
    expect(urumqi.hour.zhi, DiZhi.si);
  });

  test('reverse lookup recovers exact birth date and hour from 4 pillars', () {
    final chart = engine.build(
      BaziInput(
        gender: BaziGender.male,
        birthDateTime: DateTime(1995, 6, 15, 10, 30),
      ),
    );
    final matches = BaziReverseLookup().find(
      yearGan: chart.year.gan,
      yearZhi: chart.year.zhi,
      monthGan: chart.month.gan,
      monthZhi: chart.month.zhi,
      dayGan: chart.day.gan,
      dayZhi: chart.day.zhi,
      hourGan: chart.hour.gan,
      hourZhi: chart.hour.zhi,
    );
    expect(
      matches.any(
        (m) =>
            m.dateTime.year == 1995 &&
            m.dateTime.month == 6 &&
            m.dateTime.day == 15 &&
            m.dateTime.hour == 10,
      ),
      isTrue,
    );
  });
}
