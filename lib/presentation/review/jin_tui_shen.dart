import '../../domain/di_zhi.dart';
import 'review_page_state.dart';

enum JinTuiKind { jin, tui }

class JinTuiLink {
  const JinTuiLink({
    required this.position,
    required this.kind,
    required this.fromBranch,
    required this.toBranch,
  });

  final int position;
  final JinTuiKind kind;
  final DiZhi fromBranch;
  final DiZhi toBranch;

  bool get isJin => kind == JinTuiKind.jin;
  String get pillLabel => isJin ? '进→' : '←退';
  String get detailLabel =>
      '${isJin ? '化进神' : '化退神'} ${fromBranch.label}→${toBranch.label}';
}

const Map<DiZhi, DiZhi> _jinPairs = {
  DiZhi.hai: DiZhi.zi,
  DiZhi.yin: DiZhi.mao,
  DiZhi.si: DiZhi.wu,
  DiZhi.shen: DiZhi.you,
  DiZhi.chou: DiZhi.chen,
  DiZhi.wei: DiZhi.xu,
};

JinTuiKind? classifyJinTui(DiZhi from, DiZhi to) {
  if (_jinPairs[from] == to) return JinTuiKind.jin;
  if (_jinPairs[to] == from) return JinTuiKind.tui;
  return null;
}

Map<int, JinTuiLink> computeJinTuiLinks(ReviewPageState state) {
  final out = <int, JinTuiLink>{};
  for (final line in state.lines) {
    if (!line.movementType.isMoving) continue;
    final fromRaw = line.branch;
    final toRaw = line.changed?.earthlyBranch;
    if (fromRaw == null || toRaw == null) continue;
    final from = DiZhi.tryFromLabel(fromRaw);
    final to = DiZhi.tryFromLabel(toRaw);
    if (from == null || to == null) continue;
    final kind = classifyJinTui(from, to);
    if (kind == null) continue;
    out[line.position] = JinTuiLink(
      position: line.position,
      kind: kind,
      fromBranch: from,
      toBranch: to,
    );
  }
  return out;
}
