/// 十二地支藏干（问真正宗标准：本气、中气、余气）。
library;

import '../di_zhi.dart';
import '../tian_gan.dart';
import 'bazi_ten_gods.dart';

class HiddenStemEntry {
  const HiddenStemEntry({
    required this.gan,
    required this.tenGod,
    required this.qiType,
  });

  final TianGan gan;
  final TenGod tenGod;
  final String qiType;
}

const Map<DiZhi, List<(TianGan, String)>> _hiddenStemTable = {
  DiZhi.zi: [(TianGan.gui, '本气')],
  DiZhi.chou: [(TianGan.ji, '本气'), (TianGan.gui, '中气'), (TianGan.xin, '余气')],
  DiZhi.yin: [(TianGan.jia, '本气'), (TianGan.bing, '中气'), (TianGan.wu, '余气')],
  DiZhi.mao: [(TianGan.yi, '本气')],
  DiZhi.chen: [(TianGan.wu, '本气'), (TianGan.yi, '中气'), (TianGan.gui, '余气')],
  DiZhi.si: [(TianGan.bing, '本气'), (TianGan.wu, '中气'), (TianGan.geng, '余气')],
  DiZhi.wu: [(TianGan.ding, '本气'), (TianGan.ji, '中气')],
  DiZhi.wei: [(TianGan.ji, '本气'), (TianGan.ding, '中气'), (TianGan.yi, '余气')],
  DiZhi.shen: [(TianGan.geng, '本气'), (TianGan.ren, '中气'), (TianGan.wu, '余气')],
  DiZhi.you: [(TianGan.xin, '本气')],
  DiZhi.xu: [(TianGan.wu, '本气'), (TianGan.xin, '中气'), (TianGan.ding, '余气')],
  DiZhi.hai: [(TianGan.ren, '本气'), (TianGan.jia, '中气')],
};

List<TianGan> rawHiddenStemsFor(DiZhi zhi) =>
    _hiddenStemTable[zhi]!.map((e) => e.$1).toList(growable: false);

List<HiddenStemEntry> hiddenStemsFor(DiZhi zhi, TianGan dayMaster) {
  return [
    for (final (gan, qiType) in _hiddenStemTable[zhi]!)
      HiddenStemEntry(
        gan: gan,
        tenGod: tenGodOf(dayMaster, gan),
        qiType: qiType,
      ),
  ];
}
