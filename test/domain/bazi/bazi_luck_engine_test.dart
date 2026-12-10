import 'package:flutter_test/flutter_test.dart';
import 'package:guayan_trainer/domain/bazi/bazi_chart_engine.dart';
import 'package:guayan_trainer/domain/bazi/bazi_luck_engine.dart';
import 'package:guayan_trainer/domain/bazi/bazi_models.dart';
import 'package:guayan_trainer/domain/di_zhi.dart';
import 'package:guayan_trainer/domain/tian_gan.dart';

void main() {
  final engine = BaziChartEngine();

  test('Yang male and Yin female go forward; Yin male and Yang female go reverse', () {
    // 2024 甲辰年（阳年）
    final yangMale = engine.build(
      BaziInput(
        gender: BaziGender.male,
        birthDateTime: DateTime(2024, 5, 10, 12, 0),
      ),
    );
    final yangFemale = engine.build(
      BaziInput(
        gender: BaziGender.female,
        birthDateTime: DateTime(2024, 5, 10, 12, 0),
      ),
    );
    expect(yangMale.qiYun.isForward, isTrue);
    expect(yangFemale.qiYun.isForward, isFalse);
    expect(yangMale.month.label, '己巳');
    expect(yangMale.daYun.first.label, '庚午');
    expect(yangFemale.daYun.first.label, '戊辰');

    // 2023 癸卯年（阴年）
    final yinFemale = engine.build(
      BaziInput(
        gender: BaziGender.female,
        birthDateTime: DateTime(2023, 5, 10, 12, 0),
      ),
    );
    final yinMale = engine.build(
      BaziInput(
        gender: BaziGender.male,
        birthDateTime: DateTime(2023, 5, 10, 12, 0),
      ),
    );
    expect(yinFemale.qiYun.isForward, isTrue);
    expect(yinMale.qiYun.isForward, isFalse);
    expect(yinFemale.daYun.length, 10);
    expect(yinFemale.daYun.first.liuNian.length, 10);
  });

  test('QiYun converts solar term delta to years, months, days and liuYue', () {
    // 2024-02-05 (1 day after LiChun, reverse ~1 day = ~4 months)
    final chart = engine.build(
      BaziInput(
        gender: BaziGender.female,
        birthDateTime: DateTime(2024, 2, 5, 16, 27),
      ),
    );
    expect(chart.qiYun.isForward, isFalse);
    expect(chart.qiYun.startYears, 0);
    expect(chart.qiYun.startMonths, 4);

    final liuYue = BaziLuckEngine.liuYueOf(2024, TianGan.jia);
    expect(liuYue.length, 12);
    expect(liuYue.first.gan, TianGan.bing);
    expect(liuYue.first.zhi, DiZhi.yin);
    expect(liuYue.last.zhi, DiZhi.chou);
  });
}
