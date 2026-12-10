/// 八字十干十二长生（阳干顺行、阴干逆行、火土同宫）。
library;

import '../casting/twelve_stages.dart';
import '../di_zhi.dart';
import '../tian_gan.dart';

const Map<TianGan, DiZhi> _changShengStart = {
  TianGan.jia: DiZhi.hai,
  TianGan.yi: DiZhi.wu,
  TianGan.bing: DiZhi.yin,
  TianGan.ding: DiZhi.you,
  TianGan.wu: DiZhi.yin,
  TianGan.ji: DiZhi.you,
  TianGan.geng: DiZhi.si,
  TianGan.xin: DiZhi.zi,
  TianGan.ren: DiZhi.shen,
  TianGan.gui: DiZhi.mao,
};

/// 求十天干落于某地支的十二长生阶段。
TwelveStage baziTwelveStageOf(TianGan gan, DiZhi branch) {
  final start = _changShengStart[gan]!.index;
  final offset = gan.isYang
      ? (branch.index - start + 12) % 12
      : (start - branch.index + 12) % 12;
  return TwelveStage.values[offset];
}

String baziTwelveStage(TianGan gan, DiZhi branch) =>
    baziTwelveStageOf(gan, branch).label;
