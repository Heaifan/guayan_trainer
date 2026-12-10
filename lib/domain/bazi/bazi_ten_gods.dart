/// 八字十神推导（纯 Dart，零 Flutter 依赖）。
library;

import '../tian_gan.dart';
import '../wu_xing.dart';

enum TenGod {
  biJian('比肩', '比'),
  jieCai('劫财', '劫'),
  shiShen('食神', '食'),
  shangGuan('伤官', '伤'),
  pianCai('偏财', '才'),
  zhengCai('正财', '财'),
  qiSha('七杀', '杀'),
  zhengGuan('正官', '官'),
  pianYin('偏印', '枭'),
  zhengYin('正印', '印');

  const TenGod(this.label, this.shortLabel);

  final String label;
  final String shortLabel;
}

/// 依据日主与目标天干推导十神。
TenGod tenGodOf(TianGan dayMaster, TianGan target) {
  final samePolarity = dayMaster.isYang == target.isYang;
  return switch (target.wuXing.relationTo(dayMaster.wuXing)) {
    WuXingRelation.same => samePolarity ? TenGod.biJian : TenGod.jieCai,
    WuXingRelation.iGenerate => samePolarity ? TenGod.shiShen : TenGod.shangGuan,
    WuXingRelation.iControl => samePolarity ? TenGod.pianCai : TenGod.zhengCai,
    WuXingRelation.controlsMe => samePolarity ? TenGod.qiSha : TenGod.zhengGuan,
    WuXingRelation.generatesMe => samePolarity ? TenGod.pianYin : TenGod.zhengYin,
  };
}
