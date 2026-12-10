/// 八字干支关系判定对照表与纯判定函数（纯 Dart，零 Flutter 依赖）。
library;

import '../di_zhi.dart';
import '../tian_gan.dart';

const List<(DiZhi, DiZhi, DiZhi, String, bool)> baziTriads = [
  (DiZhi.shen, DiZhi.zi, DiZhi.chen, '申子辰三合水局', false),
  (DiZhi.hai, DiZhi.mao, DiZhi.wei, '亥卯未三合木局', false),
  (DiZhi.yin, DiZhi.wu, DiZhi.xu, '寅午戌三合火局', false),
  (DiZhi.si, DiZhi.you, DiZhi.chou, '巳酉丑三合金局', false),
  (DiZhi.hai, DiZhi.zi, DiZhi.chou, '亥子丑三会水局', true),
  (DiZhi.yin, DiZhi.mao, DiZhi.chen, '寅卯辰三会木局', true),
  (DiZhi.si, DiZhi.wu, DiZhi.wei, '巳午未三会火局', true),
  (DiZhi.shen, DiZhi.you, DiZhi.xu, '申酉戌三会金局', true),
];

const List<(DiZhi, DiZhi, DiZhi, String)> baziSanHeDefs = [
  (DiZhi.shen, DiZhi.zi, DiZhi.chen, '水'),
  (DiZhi.hai, DiZhi.mao, DiZhi.wei, '木'),
  (DiZhi.yin, DiZhi.wu, DiZhi.xu, '火'),
  (DiZhi.si, DiZhi.you, DiZhi.chou, '金'),
];

const List<(DiZhi, DiZhi, DiZhi, String)> baziThreeXing = [
  (DiZhi.yin, DiZhi.si, DiZhi.shen, '寅巳申三刑'),
  (DiZhi.chou, DiZhi.xu, DiZhi.wei, '丑戌未三刑'),
];

String? baziStemHe(TianGan a, TianGan b) {
  final pair = {a, b};
  if (pair.length != 2) return null;
  const table = [
    ({TianGan.jia, TianGan.ji}, '甲己合土'),
    ({TianGan.yi, TianGan.geng}, '乙庚合金'),
    ({TianGan.bing, TianGan.xin}, '丙辛合水'),
    ({TianGan.ding, TianGan.ren}, '丁壬合木'),
    ({TianGan.wu, TianGan.gui}, '戊癸合火'),
  ];
  for (final (s, label) in table) {
    if (s.containsAll(pair)) return label;
  }
  return null;
}

bool baziIsStemChong(TianGan a, TianGan b) =>
    (a.index - b.index).abs() == 6 &&
    a != TianGan.wu &&
    b != TianGan.wu &&
    a != TianGan.ji &&
    b != TianGan.ji;

String baziLiuHeElement(DiZhi a, DiZhi b) {
  final s = {a, b};
  if (s.contains(DiZhi.zi) || s.contains(DiZhi.wu)) return '土';
  if (s.contains(DiZhi.yin)) return '木';
  if (s.contains(DiZhi.mao)) return '火';
  if (s.contains(DiZhi.chen)) return '金';
  return '水';
}

(String, String)? baziBanHeLabel(
  DiZhi a,
  DiZhi b,
  Set<Set<DiZhi>> fullTriads,
) {
  if (a == b) return null;
  for (final (x, mid, z, elem) in baziSanHeDefs) {
    final triad = {x, mid, z};
    if (fullTriads.any((t) => t.containsAll(triad))) continue;
    if (triad.contains(a) && triad.contains(b)) {
      final hasMid = a == mid || b == mid;
      return hasMid
          ? ('半合', '${a.label}${b.label}半合$elem局')
          : ('拱合', '${a.label}${b.label}拱$elem局');
    }
  }
  return null;
}

String? baziPairXing(DiZhi a, DiZhi b, Set<Set<DiZhi>> fullXing) {
  if (a == b &&
      (a == DiZhi.chen || a == DiZhi.wu || a == DiZhi.you || a == DiZhi.hai)) {
    return '${a.label}${b.label}自刑';
  }
  if ((a == DiZhi.zi && b == DiZhi.mao) || (a == DiZhi.mao && b == DiZhi.zi)) {
    return '子卯相刑';
  }
  for (final s in const [
    {DiZhi.yin, DiZhi.si, DiZhi.shen},
    {DiZhi.chou, DiZhi.xu, DiZhi.wei},
  ]) {
    if (fullXing.any((f) => f.containsAll(s))) continue;
    if (a != b && s.contains(a) && s.contains(b)) {
      return '${a.label}${b.label}相刑';
    }
  }
  return null;
}

bool baziIsHai(DiZhi a, DiZhi b) => const {
  (DiZhi.zi, DiZhi.wei), (DiZhi.chou, DiZhi.wu), (DiZhi.yin, DiZhi.si),
  (DiZhi.mao, DiZhi.chen), (DiZhi.shen, DiZhi.hai), (DiZhi.you, DiZhi.xu),
}.any((p) => (p.$1 == a && p.$2 == b) || (p.$1 == b && p.$2 == a));

bool baziIsPo(DiZhi a, DiZhi b) => const {
  (DiZhi.zi, DiZhi.you), (DiZhi.wu, DiZhi.mao), (DiZhi.chen, DiZhi.chou),
  (DiZhi.xu, DiZhi.wei), (DiZhi.yin, DiZhi.hai), (DiZhi.si, DiZhi.shen),
}.any((p) => (p.$1 == a && p.$2 == b) || (p.$1 == b && p.$2 == a));

bool baziIsAnHe(DiZhi a, DiZhi b) => const {
  (DiZhi.wu, DiZhi.hai), (DiZhi.yin, DiZhi.chou), (DiZhi.mao, DiZhi.shen),
}.any((p) => (p.$1 == a && p.$2 == b) || (p.$1 == b && p.$2 == a));
