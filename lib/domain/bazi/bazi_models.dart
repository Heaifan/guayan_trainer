/// 八字命盘与柱位模型（纯 Dart，零 Flutter 依赖）。
library;

import '../tian_gan.dart';
import '../di_zhi.dart';
import 'bazi_hidden_stems.dart';
import 'bazi_input_models.dart';
import 'bazi_luck_models.dart';

export 'bazi_input_models.dart';
export 'bazi_luck_models.dart';

class BaziShenShaHit {
  const BaziShenShaHit({
    required this.id,
    required this.name,
    required this.category,
    required this.basisDesc,
  });

  final String id;
  final String name;
  final String category;
  final String basisDesc;
}

class BaziPillar {
  const BaziPillar({
    required this.role,
    required this.gan,
    required this.zhi,
    required this.tenGod,
    required this.hiddenStems,
    required this.xingYun,
    required this.ziZuo,
    required this.naYin,
    required this.kongWang,
    required this.isKongWangByDay,
    this.shenSha = const [],
  });

  final PillarRole role;
  final TianGan gan;
  final DiZhi zhi;
  final String tenGod;
  final List<HiddenStemEntry> hiddenStems;
  final String xingYun;
  final String ziZuo;
  final String naYin;
  final String kongWang;
  final bool isKongWangByDay;
  final List<BaziShenShaHit> shenSha;

  String get label => '${gan.label}${zhi.label}';

  BaziPillar copyWith({List<BaziShenShaHit>? shenSha}) => BaziPillar(
    role: role,
    gan: gan,
    zhi: zhi,
    tenGod: tenGod,
    hiddenStems: hiddenStems,
    xingYun: xingYun,
    ziZuo: ziZuo,
    naYin: naYin,
    kongWang: kongWang,
    isKongWangByDay: isKongWangByDay,
    shenSha: shenSha ?? this.shenSha,
  );
}

class BaziSolarTermInfo {
  const BaziSolarTermInfo({
    required this.currentTerm,
    required this.elapsedText,
    required this.nextTerm,
    required this.commanderStem,
  });

  final String currentTerm;
  final String elapsedText;
  final String nextTerm;
  final TianGan commanderStem;
}

class BaziChart {
  const BaziChart({
    required this.input,
    required this.effectiveTime,
    required this.trueSolarOffsetMinutes,
    required this.lunarLabel,
    required this.pillars,
    required this.yearKongWang,
    required this.dayKongWang,
    required this.termInfo,
    required this.taiYuan,
    required this.mingGong,
    required this.shenGong,
    required this.qiYun,
    required this.daYun,
  });

  final BaziInput input;
  final DateTime effectiveTime;
  final double trueSolarOffsetMinutes;
  final String lunarLabel;
  final List<BaziPillar> pillars;
  final String yearKongWang;
  final String dayKongWang;
  final BaziSolarTermInfo termInfo;
  final GanZhiPair taiYuan;
  final GanZhiPair mingGong;
  final GanZhiPair shenGong;
  final QiYunInfo qiYun;
  final List<DaYunStep> daYun;

  BaziPillar get year => pillars[0];
  BaziPillar get month => pillars[1];
  BaziPillar get day => pillars[2];
  BaziPillar get hour => pillars[3];
  TianGan get dayMaster => day.gan;
}
