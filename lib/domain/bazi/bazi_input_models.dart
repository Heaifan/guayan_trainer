/// 八字输入与基础枚举模型（纯 Dart，零 Flutter 依赖）。
library;

import '../di_zhi.dart';
import '../tian_gan.dart';

enum BaziGender {
  male('乾造', '元男'),
  female('坤造', '元女');

  const BaziGender(this.zaoLabel, this.masterLabel);
  final String zaoLabel;
  final String masterLabel;
}

enum ZiHourMode {
  splitEarlyLate('区分早晚子时'),
  changeDayAt23('23:00 换次日');

  const ZiHourMode(this.label);
  final String label;
}

enum PillarRole {
  year('年柱'),
  month('月柱'),
  day('日柱'),
  hour('时柱'),
  daYun('大运'),
  liuNian('流年'),
  liuYue('流月');

  const PillarRole(this.label);
  final String label;
}

class GanZhiPair {
  const GanZhiPair({
    required this.gan,
    required this.zhi,
    required this.naYin,
    required this.kongWang,
  });

  final TianGan gan;
  final DiZhi zhi;
  final String naYin;
  final String kongWang;

  String get label => '${gan.label}${zhi.label}';
}

class BaziInput {
  const BaziInput({
    this.name = '',
    required this.gender,
    required this.birthDateTime,
    this.isLunar = false,
    this.isLeapMonth = false,
    this.useTrueSolarTime = false,
    this.longitude = 120.0,
    this.cityName = '北京时间（基准）',
    this.ziHourMode = ZiHourMode.splitEarlyLate,
  });

  final String name;
  final BaziGender gender;

  /// 本地公历北京时间（若以农历录入，调用前已转换为公历）。
  final DateTime birthDateTime;
  final bool isLunar;
  final bool isLeapMonth;
  final bool useTrueSolarTime;
  final double longitude;
  final String cityName;
  final ZiHourMode ziHourMode;
}
