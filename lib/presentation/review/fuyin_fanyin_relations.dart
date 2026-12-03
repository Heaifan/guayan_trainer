import '../../domain/di_zhi.dart';
import 'review_page_state.dart';

enum YinStructureKind { fuYin, fanYin }

enum YinScope { inner, outer, full }

class FuFanYinLink {
  const FuFanYinLink({
    required this.kind,
    required this.scope,
    required this.positions,
  });

  final YinStructureKind kind;
  final YinScope scope;
  final List<int> positions;

  bool get isFuYin => kind == YinStructureKind.fuYin;

  String get label {
    final prefix = switch (scope) {
      YinScope.inner => '内卦',
      YinScope.outer => '外卦',
      YinScope.full => '全卦',
    };
    return '$prefix${isFuYin ? '伏吟' : '反吟'}';
  }
}

/// 识别内卦（1..3）、外卦（4..6）及全卦（1..6）的伏吟（主变地支全同）与反吟（主变地支两两六冲）。
/// 要求对应经卦内至少有 1 个动爻触发变卦，静卦不判伏吟。
List<FuFanYinLink> computeFuFanYinLinks(ReviewPageState state) {
  final byPos = {for (final l in state.lines) l.position: l};
  if (byPos.length < 6) return const [];

  bool matches(List<int> positions, bool Function(DiZhi a, DiZhi b) pred) {
    var hasMoving = false;
    for (final p in positions) {
      final line = byPos[p];
      if (line == null) return false;
      if (line.movementType.isMoving) hasMoving = true;
      final a = line.branch == null ? null : DiZhi.tryFromLabel(line.branch!);
      final bRaw = line.changed?.earthlyBranch;
      final b = bRaw == null ? null : DiZhi.tryFromLabel(bRaw);
      if (a == null || b == null || !pred(a, b)) return false;
    }
    return hasMoving;
  }

  const innerPos = [1, 2, 3];
  const outerPos = [4, 5, 6];
  const fullPos = [1, 2, 3, 4, 5, 6];

  final out = <FuFanYinLink>[];

  final innerFu = matches(innerPos, (a, b) => a == b);
  final outerFu = matches(outerPos, (a, b) => a == b);
  if (innerFu && outerFu) {
    out.add(const FuFanYinLink(
      kind: YinStructureKind.fuYin,
      scope: YinScope.full,
      positions: fullPos,
    ));
  } else {
    if (innerFu) {
      out.add(const FuFanYinLink(
        kind: YinStructureKind.fuYin,
        scope: YinScope.inner,
        positions: innerPos,
      ));
    }
    if (outerFu) {
      out.add(const FuFanYinLink(
        kind: YinStructureKind.fuYin,
        scope: YinScope.outer,
        positions: outerPos,
      ));
    }
  }

  final innerFan = matches(innerPos, (a, b) => a.chong == b);
  final outerFan = matches(outerPos, (a, b) => a.chong == b);
  if (innerFan && outerFan) {
    out.add(const FuFanYinLink(
      kind: YinStructureKind.fanYin,
      scope: YinScope.full,
      positions: fullPos,
    ));
  } else {
    if (innerFan) {
      out.add(const FuFanYinLink(
        kind: YinStructureKind.fanYin,
        scope: YinScope.inner,
        positions: innerPos,
      ));
    }
    if (outerFan) {
      out.add(const FuFanYinLink(
        kind: YinStructureKind.fanYin,
        scope: YinScope.outer,
        positions: outerPos,
      ));
    }
  }
  return out;
}
