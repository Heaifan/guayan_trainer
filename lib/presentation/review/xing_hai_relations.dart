import '../../domain/di_zhi.dart';
import 'review_page_state.dart';

enum XingHaiKind { xing, hai }

class XingHaiLink {
  const XingHaiLink({
    required this.kind,
    required this.posA,
    required this.posB,
    required this.branchA,
    required this.branchB,
  });

  final XingHaiKind kind;
  final int posA;
  final int posB;
  final DiZhi branchA;
  final DiZhi branchB;

  bool get isXing => kind == XingHaiKind.xing;
  String get label =>
      '${branchA.label}${branchB.label}${isXing ? '刑' : '害'}';
}

bool isXingPair(DiZhi a, DiZhi b) {
  if (a == b) {
    return a == DiZhi.chen ||
        a == DiZhi.wu ||
        a == DiZhi.you ||
        a == DiZhi.hai;
  }
  final pair = {a, b};
  if (pair.containsAll(const {DiZhi.zi, DiZhi.mao})) return true;
  const group1 = {DiZhi.yin, DiZhi.si, DiZhi.shen};
  if (group1.contains(a) && group1.contains(b)) return true;
  const group2 = {DiZhi.chou, DiZhi.xu, DiZhi.wei};
  if (group2.contains(a) && group2.contains(b)) return true;
  return false;
}

bool isHaiPair(DiZhi a, DiZhi b) {
  if (a == b) return false;
  final pair = {a, b};
  return pair.containsAll(const {DiZhi.zi, DiZhi.wei}) ||
      pair.containsAll(const {DiZhi.chou, DiZhi.wu}) ||
      pair.containsAll(const {DiZhi.yin, DiZhi.si}) ||
      pair.containsAll(const {DiZhi.mao, DiZhi.chen}) ||
      pair.containsAll(const {DiZhi.shen, DiZhi.hai}) ||
      pair.containsAll(const {DiZhi.you, DiZhi.xu});
}

/// 主卦六爻两两相见的刑/害关系（至少有一方为动爻，或任意两爻相见时过滤静静冗余可按需；
/// 此处按“两两相见就算”扫描主卦六爻对）。
List<XingHaiLink> computeXingHaiLinks(ReviewPageState state) {
  final branches = <({int pos, DiZhi zhi})>[];
  for (final line in state.lines) {
    final z = line.branch == null ? null : DiZhi.tryFromLabel(line.branch!);
    if (z != null) branches.add((pos: line.position, zhi: z));
  }
  final out = <XingHaiLink>[];
  for (var i = 0; i < branches.length; i++) {
    for (var j = i + 1; j < branches.length; j++) {
      final a = branches[i];
      final b = branches[j];
      if (isXingPair(a.zhi, b.zhi)) {
        out.add(XingHaiLink(
          kind: XingHaiKind.xing,
          posA: a.pos,
          posB: b.pos,
          branchA: a.zhi,
          branchB: b.zhi,
        ));
      }
      if (isHaiPair(a.zhi, b.zhi)) {
        out.add(XingHaiLink(
          kind: XingHaiKind.hai,
          posA: a.pos,
          posB: b.pos,
          branchA: a.zhi,
          branchB: b.zhi,
        ));
      }
    }
  }
  return out;
}
