/// 八字大运与流年、流月模型（纯 Dart，零 Flutter 依赖）。
library;

import '../di_zhi.dart';
import '../tian_gan.dart';

class QiYunInfo {
  const QiYunInfo({
    required this.isForward,
    required this.startYears,
    required this.startMonths,
    required this.startDays,
    required this.startSolarDate,
    required this.startVirtualAge,
    required this.targetTermLabel,
  });

  final bool isForward;
  final int startYears;
  final int startMonths;
  final int startDays;
  final DateTime startSolarDate;
  final int startVirtualAge;
  final String targetTermLabel;

  String get summaryLabel {
    final parts = <String>[
      if (startYears > 0) '$startYears年',
      if (startMonths > 0) '$startMonths个月',
      if (startDays > 0 || (startYears == 0 && startMonths == 0)) '$startDays天',
    ];
    return '出生后${parts.join()}起运';
  }
}

class LiuNianItem {
  const LiuNianItem({
    required this.year,
    required this.age,
    required this.gan,
    required this.zhi,
    required this.tenGod,
    required this.naYin,
    required this.xingYun,
    required this.ziZuo,
  });

  final int year;
  final int age;
  final TianGan gan;
  final DiZhi zhi;
  final String tenGod;
  final String naYin;
  final String xingYun;
  final String ziZuo;

  String get label => '${gan.label}${zhi.label}';
}

class LiuYueItem {
  const LiuYueItem({
    required this.monthIndex,
    required this.termLabel,
    required this.gan,
    required this.zhi,
    required this.tenGod,
    required this.naYin,
  });

  final int monthIndex;
  final String termLabel;
  final TianGan gan;
  final DiZhi zhi;
  final String tenGod;
  final String naYin;

  String get label => '${gan.label}${zhi.label}';
}

class DaYunStep {
  const DaYunStep({
    required this.index,
    required this.gan,
    required this.zhi,
    required this.tenGod,
    required this.startAge,
    required this.endAge,
    required this.startYear,
    required this.endYear,
    required this.naYin,
    required this.xingYun,
    required this.ziZuo,
    required this.liuNian,
  });

  final int index;
  final TianGan gan;
  final DiZhi zhi;
  final String tenGod;
  final int startAge;
  final int endAge;
  final int startYear;
  final int endYear;
  final String naYin;
  final String xingYun;
  final String ziZuo;
  final List<LiuNianItem> liuNian;

  String get label => '${gan.label}${zhi.label}';
}
