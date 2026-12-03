import '../../domain/di_zhi.dart';
import '../../domain/relation_endpoint.dart';
import '../../domain/wu_xing.dart';
import 'review_page_state.dart';

enum SanHeFormation { threeMoving, twoMovingOneChanged, oneMovingTwoChanged }

class SanHeMember {
  const SanHeMember({
    required this.scope,
    required this.position,
    required this.branch,
  });
  final LineScope scope;
  final int position;
  final DiZhi branch;
}

class SanHeLink {
  const SanHeLink({
    required this.element,
    required this.branchesLabel,
    required this.formation,
    required this.members,
    this.shiPosition,
    this.shiRelationLabel,
  });
  final WuXing element;
  final String branchesLabel;
  final SanHeFormation formation;
  final List<SanHeMember> members;
  final int? shiPosition;
  final String? shiRelationLabel;

  String get headerPillLabel => '$branchesLabel·三合${element.label}局';
  String get detailLabel => shiRelationLabel == null
      ? headerPillLabel
      : '$headerPillLabel · $shiRelationLabel';
}

const _sanHeGroups = [
  (element: WuXing.shui, label: '申子辰', branches: {DiZhi.shen, DiZhi.zi, DiZhi.chen}),
  (element: WuXing.mu, label: '亥卯未', branches: {DiZhi.hai, DiZhi.mao, DiZhi.wei}),
  (element: WuXing.huo, label: '寅午戌', branches: {DiZhi.yin, DiZhi.wu, DiZhi.xu}),
  (element: WuXing.jin, label: '巳酉丑', branches: {DiZhi.si, DiZhi.you, DiZhi.chou}),
];

/// 三合局判定（不做半合）：三动 / 两动一变 / 一动两变；
/// 参与成员均不能旬空、不能被月建、日辰或卦中他爻（含原爻与变爻）冲破。
List<SanHeLink> computeSanHeLinks(ReviewPageState state) {
  final monthZhi = _pillarZhi(state.monthPillar);
  final dayZhi = _pillarZhi(state.dayPillar);
  final allLineBranches = <(LineScope, int, DiZhi)>[
    for (final line in state.lines) ...[
      if (line.branch != null)
        if (DiZhi.tryFromLabel(line.branch!) case final z?)
          (LineScope.original, line.position, z),
      if (line.movementType.isMoving && line.changed?.earthlyBranch != null)
        if (DiZhi.tryFromLabel(line.changed!.earthlyBranch!) case final z?)
          (LineScope.changed, line.position, z),
    ],
  ];
  final movingOrig = <SanHeMember>[];
  final movingChg = <SanHeMember>[];
  int? shiPos;
  WuXing? shiElement;

  bool isValid(LineScope scope, int position, DiZhi z, bool isVoid) =>
      !isVoid &&
      (monthZhi == null || monthZhi.chong != z) &&
      (dayZhi == null || dayZhi.chong != z) &&
      !allLineBranches.any(
        (other) =>
            (other.$1 != scope || other.$2 != position) && other.$3.chong == z,
      );

  for (final line in state.lines) {
    final orig = line.branch == null ? null : DiZhi.tryFromLabel(line.branch!);
    if (line.shiYing == '世' && orig != null) {
      shiPos = line.position;
      shiElement = orig.wuXing;
    }
    if (!line.movementType.isMoving) continue;
    final origVoid =
        line.isVoid ||
        (orig != null && (state.xunKong?.contains(orig.label) ?? false));
    if (orig != null &&
        isValid(LineScope.original, line.position, orig, origVoid)) {
      movingOrig.add(SanHeMember(scope: LineScope.original, position: line.position, branch: orig));
    }
    final chgRaw = line.changed?.earthlyBranch;
    final chg = chgRaw == null ? null : DiZhi.tryFromLabel(chgRaw);
    final chgVoid =
        (line.changed?.isVoid ?? false) ||
        (chg != null && (state.xunKong?.contains(chg.label) ?? false));
    // 空爻化出的变爻同样不能参与三合局
    if (chg != null &&
        !origVoid &&
        isValid(LineScope.changed, line.position, chg, chgVoid)) {
      movingChg.add(SanHeMember(scope: LineScope.changed, position: line.position, branch: chg));
    }
  }
  if (movingOrig.isEmpty) return const [];

  final out = <SanHeLink>[];
  for (final g in _sanHeGroups) {
    final origMap = {
      for (final m in movingOrig)
        if (g.branches.contains(m.branch)) m.branch: m,
    };
    final chgMap = {
      for (final m in movingChg)
        if (g.branches.contains(m.branch)) m.branch: m,
    };
    final shiRel = shiElement == null ? null : _shiRelationLabel(g.element, shiElement);
    SanHeFormation? formation;
    List<SanHeMember>? members;

    if (origMap.length == 3) {
      formation = SanHeFormation.threeMoving;
      members = origMap.values.toList(growable: false);
    } else if (origMap.length == 2) {
      final miss = g.branches.difference(origMap.keys.toSet()).first;
      if (chgMap.containsKey(miss)) {
        formation = SanHeFormation.twoMovingOneChanged;
        members = [...origMap.values, chgMap[miss]!];
      }
    } else if (origMap.length == 1) {
      final miss = g.branches.difference(origMap.keys.toSet());
      if (miss.every(chgMap.containsKey)) {
        formation = SanHeFormation.oneMovingTwoChanged;
        members = [...origMap.values, for (final b in miss) chgMap[b]!];
      }
    }
    if (formation != null && members != null) {
      out.add(SanHeLink(
        element: g.element,
        branchesLabel: g.label,
        formation: formation,
        members: members,
        shiPosition: shiPos,
        shiRelationLabel: shiRel,
      ));
    }
  }
  return out;
}

String _shiRelationLabel(WuXing bureau, WuXing shi) => switch (bureau.relationTo(shi)) {
  WuXingRelation.generatesMe => '生世',
  WuXingRelation.controlsMe => '克世',
  WuXingRelation.same => '比世',
  WuXingRelation.iGenerate => '泄世',
  WuXingRelation.iControl => '世克局',
};

DiZhi? _pillarZhi(String? pillar) {
  if (pillar == null || pillar.isEmpty) return null;
  for (final z in DiZhi.values) {
    if (pillar.contains(z.label)) return z;
  }
  return null;
}
