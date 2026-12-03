import '../../domain/di_zhi.dart';
import '../../domain/wu_xing.dart';
import 'review_page_state.dart';

/// 动爻化绝（水土同宫：木绝于申、火绝于亥、金绝于寅、水/土绝于巳）。
class HuaJueLink {
  const HuaJueLink({
    required this.position,
    required this.fromBranch,
    required this.toBranch,
  });

  final int position;
  final DiZhi fromBranch;
  final DiZhi toBranch;

  String get pillLabel => '化绝';
  String get detailLabel =>
      '化绝 · ${fromBranch.wuXing.label}绝于${toBranch.label}';
}

DiZhi jueBranchOf(WuXing element) => switch (element) {
  WuXing.mu => DiZhi.shen,
  WuXing.huo => DiZhi.hai,
  WuXing.jin => DiZhi.yin,
  WuXing.shui => DiZhi.si,
  WuXing.tu => DiZhi.si,
};

Map<int, HuaJueLink> computeHuaJueLinks(ReviewPageState state) {
  final out = <int, HuaJueLink>{};
  for (final line in state.lines) {
    if (!line.movementType.isMoving) continue;
    final fromRaw = line.branch;
    final toRaw = line.changed?.earthlyBranch;
    if (fromRaw == null || toRaw == null) continue;
    final from = DiZhi.tryFromLabel(fromRaw);
    final to = DiZhi.tryFromLabel(toRaw);
    if (from == null || to == null) continue;
    if (jueBranchOf(from.wuXing) == to) {
      out[line.position] = HuaJueLink(
        position: line.position,
        fromBranch: from,
        toBranch: to,
      );
    }
  }
  return out;
}
