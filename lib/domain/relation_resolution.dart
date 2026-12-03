library;

export 'relation_resolution_model.dart';

import 'action_resolution.dart';
import 'calendar/day/ganzhi_day.dart';
import 'calendar/day/xun_kong.dart';
import 'di_zhi.dart';
import 'hexagram_case.dart';
import 'relation_calculator.dart';
import 'relation_endpoint.dart';
import 'relation_instance.dart';
import 'relation_resolution_model.dart';
import 'relation_type.dart';

RelationResolutionResult resolveRelationResult(HexagramCase hexagramCase) {
  final facts = calculateRelations(hexagramCase);
  return resolveRelationCandidates(
    [for (final fact in facts) RelationCandidate.fromInstance(fact)],
    emptyOriginalPositions: _kongWangOriginalPositions(hexagramCase),
    emptyChangedPositions: _kongWangChangedPositions(hexagramCase),
    clashedEndpoints: _clashedYaoEndpoints(hexagramCase),
    activeOriginalPositions: {
      for (final line in hexagramCase.lines)
        if (line.movementType.isMoving) line.position,
    },
  );
}

RelationResolutionResult resolveRelationCandidates(
  Iterable<RelationCandidate> candidates, {
  Set<int>? activeOriginalPositions,
  Set<int> emptyOriginalPositions = const {},
  Set<int> emptyChangedPositions = const {},
  Set<YaoEndpoint> clashedEndpoints = const {},
}) {
  final list = candidates.toList(growable: false);
  final returnActions = resolveReturnActionResolution([
    for (final candidate in list) candidate.relation,
  ]);
  final returnOvercomePositions = returnActions.blockedOriginalPositions;
  final movingPairCombinedPositions = <int>{};
  if (activeOriginalPositions != null) {
    for (final candidate in list) {
      if (candidate.relation.type != RelationType.liuHe) continue;
      if (_hasEmptyEndpoint(
            candidate.relation,
            emptyOriginalPositions,
            emptyChangedPositions,
          ) ||
          _hasClashedEndpoint(candidate.relation, clashedEndpoints)) {
        continue;
      }
      final source = candidate.relation.source;
      final target = candidate.relation.target;
      if (source is! YaoEndpoint ||
          target is! YaoEndpoint ||
          source.scope != LineScope.original ||
          target.scope != LineScope.original) {
        continue;
      }
      if (activeOriginalPositions.contains(source.position) &&
          activeOriginalPositions.contains(target.position)) {
        movingPairCombinedPositions
          ..add(source.position)
          ..add(target.position);
      }
    }
  }
  final calendarCombinedPositions = <int>{};
  if (activeOriginalPositions != null) {
    for (final candidate in list) {
      if (candidate.relation.type != RelationType.liuHe) continue;
      if (_hasEmptyEndpoint(
            candidate.relation,
            emptyOriginalPositions,
            emptyChangedPositions,
          ) ||
          _hasClashedEndpoint(candidate.relation, clashedEndpoints)) {
        continue;
      }
      final source = candidate.relation.source;
      final target = candidate.relation.target;
      if ((source is MonthEndpoint || source is DayEndpoint) &&
          target is YaoEndpoint &&
          target.scope == LineScope.original &&
          activeOriginalPositions.contains(target.position)) {
        calendarCombinedPositions.add(target.position);
      }
    }
  }
  // 关系与状态分层：空亡、破、墓、绝、合等状态不得反向删除
  // 已经成立的生克事实。状态只负责追加修正/解释；是否能主动发力，
  // 仍由来源自身的作用资格单独裁决。
  final entries = <RelationResolutionEntry>[];
  final states = <RelationDerivedState>[];

  for (final candidate in list) {
    final suppression = _suppressionFor(
      candidate,
      activeOriginalPositions,
      returnOvercomePositions,
      movingPairCombinedPositions,
      calendarCombinedPositions,
      emptyOriginalPositions,
      emptyChangedPositions,
      clashedEndpoints,
    );
    entries.add(
      RelationResolutionEntry(
        candidate: candidate,
        effective: suppression == null,
        reason: suppression ?? RelationResolutionReason.effective,
      ),
    );
    _appendState(states, candidate);
  }

  return RelationResolutionResult(
    entries: List.unmodifiable(entries),
    effectiveRelationSet: List.unmodifiable([
      for (final entry in entries)
        if (entry.effective) entry,
    ]),
    derivedStates: List.unmodifiable(states),
  );
}

String? _suppressionFor(
  RelationCandidate candidate,
  Set<int>? activeOriginalPositions,
  Set<int> returnOvercomePositions,
  Set<int> movingPairCombinedPositions,
  Set<int> calendarCombinedPositions,
  Set<int> emptyOriginalPositions,
  Set<int> emptyChangedPositions,
  Set<YaoEndpoint> clashedEndpoints,
) {
  // 合以双方真实参与且未受冲破为前提（含六合、回头合）：
  // 空亡爻（含空爻化出变爻）或任一参与爻被月/日/他爻相冲，均不成合。
  if (candidate.relation.type == RelationType.liuHe ||
      candidate.relation.type == RelationType.huiTouHe) {
    if (_hasEmptyEndpoint(
      candidate.relation,
      emptyOriginalPositions,
      emptyChangedPositions,
    )) {
      return RelationResolutionReason.emptyCombination;
    }
    if (_hasClashedEndpoint(candidate.relation, clashedEndpoints)) {
      return RelationResolutionReason.clashedCombination;
    }
  }
  if (activeOriginalPositions == null ||
      candidate.candidateSourcePosition == null ||
      candidate.sourceRole != RelationSourceRole.original) {
    return null;
  }
  final position = candidate.candidateSourcePosition!;
  // 普通五行事实可以完整保留在候选账本中，但静爻没有主动作用资格。
  // 因此这里只压制“实际作用”，不删除事实本身。
  if (!activeOriginalPositions.contains(position) &&
      (candidate.relation.type == RelationType.sheng ||
          candidate.relation.type == RelationType.ke)) {
    return RelationResolutionReason.staticSource;
  }
  // 两个原卦动爻六合时，双方都有主动资格，因此互相合住。
  // 六合事实本身仍保留，只压制双方继续向其他爻外放的普通生克。
  if (movingPairCombinedPositions.contains(position) &&
      (candidate.relation.type == RelationType.sheng ||
          candidate.relation.type == RelationType.ke)) {
    return RelationResolutionReason.movingPairCombinedSource;
  }
  // 已取得作用资格的月建/日辰与动爻六合时形成合绊。
  // 被合绊的动爻保留原有生克事实，但暂停主动向其他爻外放。
  if (calendarCombinedPositions.contains(position) &&
      (candidate.relation.type == RelationType.sheng ||
          candidate.relation.type == RelationType.ke)) {
    return RelationResolutionReason.calendarCombinedSource;
  }
  // 回头生克本身属于关系事实；对主动行为资格的影响由
  // ActionResolution 独立裁决：
  // - 回头克：阻断普通主动生克；
  // - 回头生：保留普通主动生克。
  if (returnOvercomePositions.contains(position) &&
      (candidate.relation.type == RelationType.sheng ||
          candidate.relation.type == RelationType.ke)) {
    return RelationResolutionReason.returnOvercomeSource;
  }
  return null;
}

void _appendState(
  List<RelationDerivedState> states,
  RelationCandidate candidate,
) {
  final type = candidate.relation.type;
  if (type == RelationType.hiddenOvercomesFlying) {
    states.add(
      RelationDerivedState(
        name: '飞神压制解除证据',
        evidence: [candidate.relation],
        hiddenState: HiddenResolutionState.hidden,
      ),
    );
  } else if (type == RelationType.flyingOvercomesHidden) {
    states.add(
      RelationDerivedState(
        name: '飞神压制证据',
        evidence: [candidate.relation],
        hiddenState: HiddenResolutionState.hidden,
      ),
    );
  }
}

extension on RelationCandidate {
  int? get candidateSourcePosition => switch (relation.source) {
    YaoEndpoint(:final position) => position,
    _ => null,
  };
}

Set<int> _kongWangOriginalPositions(HexagramCase c) {
  final calendar = c.calendar;
  if (calendar == null) return const {};
  final day = _ganZhiDayFromLabel(calendar.dayGanZhi);
  if (day == null) return const {};
  final kong = xunKongOf(day);
  return {
    for (final line in c.lines)
      if (line.branch != null && kong.contains(DiZhi.fromLabel(line.branch!)))
        line.position,
  };
}

Set<int> _kongWangChangedPositions(HexagramCase c) {
  final calendar = c.calendar;
  if (calendar == null) return const {};
  final day = _ganZhiDayFromLabel(calendar.dayGanZhi);
  if (day == null) return const {};
  final kong = xunKongOf(day);
  return {
    for (final line in c.lines)
      if (line.movementType.isMoving && line.changedBranch != null)
        if (DiZhi.tryFromLabel(line.changedBranch!) case final zhi?)
          if (kong.contains(zhi)) line.position,
  };
}

Set<YaoEndpoint> _clashedYaoEndpoints(HexagramCase c) {
  final calendar = c.calendar;
  final monthZhi = calendar == null
      ? null
      : DiZhi.tryFromLabel(calendar.monthBranch);
  final dayZhi = calendar == null
      ? null
      : _ganZhiDayFromLabel(calendar.dayGanZhi)?.zhi;
  final endpoints = <(YaoEndpoint, DiZhi)>[
    for (final line in c.lines) ...[
      if (line.branch != null)
        if (DiZhi.tryFromLabel(line.branch!) case final zhi?)
          (YaoEndpoint(LineScope.original, line.position), zhi),
      if (line.movementType.isMoving && line.changedBranch != null)
        if (DiZhi.tryFromLabel(line.changedBranch!) case final zhi?)
          (YaoEndpoint(LineScope.changed, line.position), zhi),
    ],
  ];
  return {
    for (final (ep, zhi) in endpoints)
      if ((monthZhi != null && monthZhi.chong == zhi) ||
          (dayZhi != null && dayZhi.chong == zhi) ||
          endpoints.any((other) => other.$1 != ep && other.$2.chong == zhi))
        ep,
  };
}

GanZhiDay? _ganZhiDayFromLabel(String label) {
  for (var i = 0; i < 60; i++) {
    final day = GanZhiDay.fromCycleIndex(i);
    if (day.label == label) return day;
  }
  return null;
}

bool _hasEmptyEndpoint(
  RelationInstance relation,
  Set<int> emptyOriginalPositions,
  Set<int> emptyChangedPositions,
) {
  bool isEmpty(RelationEndpoint endpoint) {
    if (endpoint is! YaoEndpoint) return false;
    return endpoint.scope == LineScope.original
        ? emptyOriginalPositions.contains(endpoint.position)
        : emptyChangedPositions.contains(endpoint.position) ||
              emptyOriginalPositions.contains(endpoint.position);
  }

  return isEmpty(relation.source) || isEmpty(relation.target);
}

bool _hasClashedEndpoint(
  RelationInstance relation,
  Set<YaoEndpoint> clashedEndpoints,
) =>
    clashedEndpoints.contains(relation.source) ||
    clashedEndpoints.contains(relation.target);
