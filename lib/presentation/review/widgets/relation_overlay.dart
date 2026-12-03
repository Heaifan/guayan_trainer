import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals, setEquals;
import 'package:flutter/material.dart';

import '../../../domain/relation_endpoint.dart';
import '../../../domain/relation_type.dart';
import '../../../domain/relations/relation_record.dart';
import '../../../domain/wu_xing.dart';
import '../fuyin_fanyin_relations.dart';
import '../hidden_deity_badges.dart';
import '../hua_jue_relations.dart';
import '../jin_tui_shen.dart';
import '../month_day_special_relations.dart';
import '../sanhe_relations.dart';
import '../xing_hai_relations.dart';
import '../relation_label_visual.dart';
import '../tomb_clash_assist.dart';
import '../tomb_relations.dart';
import '../relation_visual_tokens.dart';
import '../return_relation_glyph.dart';
import '../review_relation_filter.dart';
import '../ordinary_relation_route.dart';

class RelationOverlay extends StatefulWidget {
  const RelationOverlay({
    super.key,
    required this.records,
    this.movingPositions = const {},
    this.selectedOrdinaryRelationId,
    this.focus,
    this.onRelationTap,
    this.returnAnchorKeys = const {},
    this.rowKeys = const {},
    this.timeCardKey,
    this.monthDayLinks = const [],
    this.tombLinks = const [],
    this.hiddenLinks = const [],
    this.sanHeLinks = const [],
    this.xingHaiLinks = const [],
    this.selectedMonthDayLink,
    this.selectedTombLink,
    this.selectedHiddenLink,
    this.selectedJinTuiLink,
    this.selectedHuaJueLink,
    this.selectedSanHeLink,
    this.selectedFuFanYinLink,
    this.selectedRelativeEndpoints = const {},
    this.category,
  });

  final List<RelationRecord> records;
  final Set<int> movingPositions;
  final String? selectedOrdinaryRelationId;
  final RelationEndpoint? focus;
  final ValueChanged<String>? onRelationTap;
  final Map<String, GlobalKey> returnAnchorKeys;
  final Map<int, GlobalKey> rowKeys;
  final GlobalKey? timeCardKey;
  final List<MonthDaySpecialLink> monthDayLinks;
  final List<TombLink> tombLinks;
  final List<HiddenRelationLink> hiddenLinks;
  final List<SanHeLink> sanHeLinks;
  final List<XingHaiLink> xingHaiLinks;
  final MonthDaySpecialLink? selectedMonthDayLink;
  final TombLink? selectedTombLink;
  final HiddenRelationLink? selectedHiddenLink;
  final JinTuiLink? selectedJinTuiLink;
  final HuaJueLink? selectedHuaJueLink;
  final SanHeLink? selectedSanHeLink;
  final FuFanYinLink? selectedFuFanYinLink;
  final Set<YaoEndpoint> selectedRelativeEndpoints;
  final String? category;

  static List<RelationRecord> visibleRecords(
    Iterable<RelationRecord> records, {
    RelationEndpoint? focus,
    String? category,
  }) => drawableRecords(
    filterReviewRelationRecords(
      records,
      focus: focus,
      category: category ?? '全部',
    ),
  );

  static List<RelationRecord> drawableRecords(
    Iterable<RelationRecord> records,
  ) => records.where((record) {
    final type = record.relationType;
    return record.kind == RelationKind.relation &&
        type != null &&
        RelationVisualTokens.isBackRelation(type);
  }).toList()..sort((a, b) => a.id.compareTo(b.id));

  static Rect? rectInOverlay(RenderBox box, RenderBox overlay) {
    if (!box.hasSize || !overlay.hasSize) return null;
    final topLeft = overlay.globalToLocal(box.localToGlobal(Offset.zero));
    final bottomRight = overlay.globalToLocal(
      box.localToGlobal(box.size.bottomRight(Offset.zero)),
    );
    return Rect.fromPoints(topLeft, bottomRight);
  }

  @override
  State<RelationOverlay> createState() => _RelationOverlayState();
}

class _RelationOverlayState extends State<RelationOverlay> {
  @override
  Widget build(BuildContext context) => Positioned.fill(
    child: IgnorePointer(
      ignoring: widget.onRelationTap == null,
      child: Builder(
        builder: (context) {
          final activeCategory = widget.category ?? '全部';
          final isRelativeMode = widget.selectedRelativeEndpoints.isNotEmpty;
          final isSoloBadge =
              widget.selectedMonthDayLink != null ||
              widget.selectedTombLink != null ||
              widget.selectedHiddenLink != null ||
              widget.selectedJinTuiLink != null ||
              widget.selectedHuaJueLink != null ||
              widget.selectedSanHeLink != null ||
              widget.selectedFuFanYinLink != null;
          // 「无」= 已撤销选择（清空所有连线）；「全部」= 全选展示所有关系与胶囊连线
          final isCleared =
              !isSoloBadge &&
              !isRelativeMode &&
              widget.focus == null &&
              activeCategory == '无';
          final effectiveCategory = activeCategory == '无'
              ? '全部'
              : activeCategory;
          bool matchesRelativeEndpoint(LineScope scope, int pos) =>
              !isRelativeMode ||
              widget.selectedRelativeEndpoints.contains(
                YaoEndpoint(scope, pos),
              );
          bool matchesFocus(int pos) =>
              widget.focus == null ||
              (widget.focus is YaoEndpoint &&
                  (widget.focus! as YaoEndpoint).position == pos);
          bool matchesEndpoint(LineScope scope, int pos) =>
              matchesRelativeEndpoint(scope, pos) && matchesFocus(pos);

          final visibleMonthDay = <MonthDaySpecialLink>[];
          if (widget.selectedMonthDayLink != null) {
            visibleMonthDay.add(widget.selectedMonthDayLink!);
          } else if (!isSoloBadge &&
              !isCleared &&
              (effectiveCategory == '全部' || effectiveCategory == '冲合')) {
            for (final link in widget.monthDayLinks) {
              if (matchesEndpoint(link.targetScope, link.targetPosition)) {
                visibleMonthDay.add(link);
              }
            }
          }

          final visibleTombs = <TombLink>[];
          if (widget.selectedTombLink != null) {
            final sel = widget.selectedTombLink!;
            for (final link in widget.tombLinks) {
              if (link.sourceScope == sel.sourceScope &&
                  link.sourcePosition == sel.sourcePosition &&
                  link.isOut == sel.isOut) {
                visibleTombs.add(link);
              }
            }
          } else if (!isSoloBadge &&
              !isCleared &&
              (effectiveCategory == '全部' || effectiveCategory == '库')) {
            for (final link in widget.tombLinks) {
              final hitSrc = matchesEndpoint(
                link.sourceScope,
                link.sourcePosition,
              );
              final hitDst =
                  link.targetScope != null &&
                  link.targetPosition != null &&
                  matchesEndpoint(link.targetScope!, link.targetPosition!);
              if (hitSrc || hitDst) {
                visibleTombs.add(link);
              }
            }
          }

          final needTombAssist = visibleTombs.any((t) => t.isOut);
          final tombAssist = needTombAssist
              ? findTombClashAssist(
                  visibleTombs: visibleTombs,
                  allRecords: widget.records,
                  allMonthDayLinks: widget.monthDayLinks,
                  movingPositions: widget.movingPositions,
                )
              : (
                  records: const <RelationRecord>[],
                  monthDayLinks: const <MonthDaySpecialLink>[],
                );
          final isSpecialLayer =
              effectiveCategory == '飞伏' ||
              effectiveCategory == '三合' ||
              effectiveCategory == '刑害';

          final visibleHiddenLinks = <HiddenRelationLink>[];
          if (widget.selectedHiddenLink != null) {
            visibleHiddenLinks.add(widget.selectedHiddenLink!);
          } else if (!isSoloBadge &&
              !isCleared &&
              effectiveCategory == '飞伏') {
            for (final link in widget.hiddenLinks) {
              if (matchesEndpoint(LineScope.original, link.position)) {
                visibleHiddenLinks.add(link);
              }
            }
          }

          final visibleSanHeLinks = <SanHeLink>[];
          if (widget.selectedSanHeLink != null) {
            visibleSanHeLinks.add(widget.selectedSanHeLink!);
          } else if (!isSoloBadge &&
              !isCleared &&
              (effectiveCategory == '全部' || effectiveCategory == '三合')) {
            for (final link in widget.sanHeLinks) {
              if (!isRelativeMode ||
                  link.members.any(
                    (m) => widget.selectedRelativeEndpoints.contains(
                      YaoEndpoint(m.scope, m.position),
                    ),
                  )) {
                visibleSanHeLinks.add(link);
              }
            }
          }

          final visibleXingHaiLinks = <XingHaiLink>[];
          if (!isSoloBadge &&
              !isCleared &&
              (effectiveCategory == '全部' || effectiveCategory == '刑害')) {
            for (final link in widget.xingHaiLinks) {
              if (matchesEndpoint(LineScope.original, link.posA) ||
                  matchesEndpoint(LineScope.original, link.posB)) {
                visibleXingHaiLinks.add(link);
              }
            }
          }

          final baseRecords = (isSoloBadge || isCleared || isSpecialLayer)
              ? const <RelationRecord>[]
              : effectiveCategory == '库'
              ? const <RelationRecord>[]
              : filterReviewRelationRecords(
                  widget.records,
                  focus: widget.focus,
                  category: effectiveCategory,
                ).where(
                  (r) =>
                      !isRelativeMode ||
                      r.participants.any(
                        (e) =>
                            e is YaoEndpoint &&
                            widget.selectedRelativeEndpoints.contains(e),
                      ),
                ).toList();
          final mergedRecords = <RelationRecord>[
            ...baseRecords,
            for (final ar in tombAssist.records)
              if (baseRecords.every((r) => r.id != ar.id)) ar,
          ];
          final mergedMonthDay = <MonthDaySpecialLink>[
            ...visibleMonthDay,
            for (final am in tombAssist.monthDayLinks)
              if (!visibleMonthDay.contains(am)) am,
          ];
          final painter = _ReturnRelationPainter(
            records: mergedRecords,
            movingPositions: widget.movingPositions,
            selectedOrdinaryRelationId: widget.selectedOrdinaryRelationId,
            returnAnchorKeys: widget.returnAnchorKeys,
            rowKeys: widget.rowKeys,
            timeCardKey: widget.timeCardKey,
            monthDayLinks: mergedMonthDay,
            tombLinks: visibleTombs,
            hiddenLinks: visibleHiddenLinks,
            selectedJinTuiLink: widget.selectedJinTuiLink,
            selectedHuaJueLink: widget.selectedHuaJueLink,
            sanHeLinks: visibleSanHeLinks,
            selectedFuFanYinLink: widget.selectedFuFanYinLink,
            xingHaiLinks: visibleXingHaiLinks,
            context: context,
          );
          Offset? downPosition;
          return Listener(
            behavior: HitTestBehavior.deferToChild,
            onPointerDown: (event) => downPosition = event.localPosition,
            onPointerCancel: (_) => downPosition = null,
            onPointerUp: (event) {
              final start = downPosition;
              downPosition = null;
              if (start == null || (event.localPosition - start).distance > 8) {
                return;
              }
              final id = painter.relationIdAt(event.localPosition);
              if (id != null) widget.onRelationTap?.call(id);
            },
            child: RepaintBoundary(child: CustomPaint(painter: painter)),
          );
        },
      ),
    ),
  );
}

class _ReturnRelationPainter extends CustomPainter {
  _ReturnRelationPainter({
    required this.records,
    required this.movingPositions,
    required this.selectedOrdinaryRelationId,
    required this.returnAnchorKeys,
    required this.rowKeys,
    required this.timeCardKey,
    required this.monthDayLinks,
    required this.tombLinks,
    required this.hiddenLinks,
    required this.selectedJinTuiLink,
    required this.selectedHuaJueLink,
    required this.sanHeLinks,
    required this.selectedFuFanYinLink,
    required this.xingHaiLinks,
    required this.context,
  });

  final List<RelationRecord> records;
  final Set<int> movingPositions;
  final String? selectedOrdinaryRelationId;
  final Map<String, GlobalKey> returnAnchorKeys;
  final Map<int, GlobalKey> rowKeys;
  final GlobalKey? timeCardKey;
  final List<MonthDaySpecialLink> monthDayLinks;
  final List<TombLink> tombLinks;
  final List<HiddenRelationLink> hiddenLinks;
  final JinTuiLink? selectedJinTuiLink;
  final HuaJueLink? selectedHuaJueLink;
  final List<SanHeLink> sanHeLinks;
  final FuFanYinLink? selectedFuFanYinLink;
  final List<XingHaiLink> xingHaiLinks;
  final BuildContext context;
  Map<String, Rect> _lastReturnBounds = const {};
  List<Rect> _interactionExclusions = const [];

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = _collect(returnAnchorKeys);
    _lastReturnBounds = bounds;
    _interactionExclusions = [
      for (final rect in bounds.values)
        rect.inflate(RelationVisualTokens.safePadding),
    ];
    _drawMovingOrdinaryArcs(canvas);
    _drawMonthDaySpecialLinks(canvas);
    _drawTombLinks(canvas);
    for (final link in hiddenLinks) {
      _drawHiddenLink(canvas, link);
    }
    _drawJinTuiLink(canvas);
    _drawHuaJueLink(canvas);
    for (final link in sanHeLinks) {
      _drawSanHeLink(canvas, link);
    }
    _drawFuFanYinLink(canvas);
    _drawXingHaiLinks(canvas);
    final sideCounts = <(int, bool), int>{};
    for (final record in records) {
      final type = record.relationType;
      if (type != null && RelationVisualTokens.isBackRelation(type)) {
        final pos = _position(record);
        final isTop =
            type == RelationType.huiTouSheng || type == RelationType.huiTouHe;
        final laneIndex = pos == null
            ? 0
            : (sideCounts[(pos, isTop)] = (sideCounts[(pos, isTop)] ?? 0) + 1) -
                  1;
        _drawReturn(canvas, record, bounds, laneOffset: laneIndex * 6.0);
      }
    }
    final ordinary = _selectedOrdinaryRecord;
    if (ordinary != null && !_isMainColumnArcRecord(ordinary)) {
      _drawOrdinary(canvas, ordinary);
    }
  }

  Map<String, Rect> _collect(Map<String, GlobalKey> keys) {
    final result = <String, Rect>{};
    for (final entry in keys.entries) {
      final box = entry.value.currentContext?.findRenderObject() as RenderBox?;
      final overlay = context.findRenderObject() as RenderBox?;
      if (box == null || overlay == null) continue;
      final rect = RelationOverlay.rectInOverlay(box, overlay);
      if (rect != null) result[entry.key] = rect;
    }
    return result;
  }

  String? relationIdAt(Offset point) {
    if (records.isEmpty) return null;
    if (_interactionExclusions.any((rect) => rect.contains(point))) return null;
    String? nearestId;
    var nearestDistance = 10.0;
    for (final record in records) {
      final type = record.relationType;
      if (type == null || !RelationVisualTokens.isBackRelation(type)) continue;
      final geometry = _returnGeometry(record, _lastReturnBounds);
      if (geometry == null) continue;
      if (!geometry.path.getBounds().inflate(nearestDistance).contains(point)) {
        continue;
      }
      final distance = _distanceToPath(geometry.path, point);
      if (distance < nearestDistance) {
        nearestDistance = distance;
        nearestId = record.id;
      }
    }
    final ordinary = _selectedOrdinaryRecord;
    if (ordinary != null && !_isMainColumnArcRecord(ordinary)) {
      final route = _ordinaryRoute(ordinary);
      if (route != null &&
          route.path.getBounds().inflate(nearestDistance).contains(point) &&
          _distanceToPath(route.path, point) < nearestDistance) {
        nearestId = ordinary.id;
      }
    }
    return nearestId;
  }

  bool _isMainColumnArcRecord(RelationRecord record) {
    if (record.kind != RelationKind.relation) return false;
    final type = record.relationType;
    final source = record.fromRef;
    final target = record.toRef;
    if (source is! YaoEndpoint ||
        target is! YaoEndpoint ||
        source.scope != LineScope.original ||
        target.scope != LineScope.original) {
      return false;
    }
    if (type == RelationType.liuChong || type == RelationType.liuHe) {
      return true;
    }
    if (type != RelationType.sheng && type != RelationType.ke) return false;
    return movingPositions.contains(source.position);
  }

  List<({RelationRecord record, OrdinaryRelationRoute route})>
  _movingOrdinaryArcRoutes() {
    final items = [for (final r in records) if (_isMainColumnArcRecord(r)) r];
    if (items.isEmpty) return const [];
    final board = _boardBounds();
    if (board == null) return const [];
    final mainLeftX = board.left + board.width * (145.0 / 432.0);
    final mainRightX = board.left + board.width * (209.0 / 432.0);

    final shengItems = [
      for (final r in items)
        if (r.relationType == RelationType.sheng) r,
    ]..sort(_compareBySpanAsc);
    final liuHeItems = [
      for (final r in items)
        if (r.relationType == RelationType.liuHe) r,
    ]..sort(_compareBySpanAsc);
    final keItems = [
      for (final r in items)
        if (r.relationType == RelationType.ke) r,
    ]..sort(_compareBySpanAsc);
    final liuChongItems = [
      for (final r in items)
        if (r.relationType == RelationType.liuChong) r,
    ]..sort(_compareBySpanAsc);

    final out = <({RelationRecord record, OrdinaryRelationRoute route})>[];
    void addGroup(
      List<RelationRecord> group, {
      required bool isLeft,
      required int laneOffset,
      required bool doubleEnded,
    }) {
      final anchorX = isLeft ? mainLeftX : mainRightX;
      for (var i = 0; i < group.length; i++) {
        final record = group[i];
        final source = record.fromRef! as YaoEndpoint;
        final target = record.toRef! as YaoEndpoint;
        final sourceKey = rowKeys[source.position];
        final targetKey = rowKeys[target.position];
        if (sourceKey == null || targetKey == null) continue;
        final sourceRow = _rect(sourceKey);
        final targetRow = _rect(targetKey);
        if (sourceRow == null || targetRow == null) continue;
        out.add((
          record: record,
          route: OrdinaryRelationRoute.mainColumnArc(
            anchorX: anchorX,
            sourceRow: sourceRow,
            targetRow: targetRow,
            isLeft: isLeft,
            laneIndex: laneOffset + i,
            doubleEnded: doubleEnded,
          ),
        ));
      }
    }

    addGroup(shengItems, isLeft: true, laneOffset: 0, doubleEnded: false);
    addGroup(
      liuHeItems,
      isLeft: true,
      laneOffset: shengItems.length,
      doubleEnded: true,
    );
    addGroup(keItems, isLeft: false, laneOffset: 0, doubleEnded: false);
    addGroup(
      liuChongItems,
      isLeft: false,
      laneOffset: keItems.length,
      doubleEnded: true,
    );
    return out;
  }

  static int _compareBySpanAsc(RelationRecord a, RelationRecord b) {
    final sa = a.fromRef! as YaoEndpoint;
    final ta = a.toRef! as YaoEndpoint;
    final sb = b.fromRef! as YaoEndpoint;
    final tb = b.toRef! as YaoEndpoint;
    final spanA = (sa.position - ta.position).abs();
    final spanB = (sb.position - tb.position).abs();
    return spanA != spanB
        ? spanA.compareTo(spanB)
        : sa.position.compareTo(sb.position);
  }

  bool _isCrossHexagramRecord(RelationRecord record) {
    if (record.kind != RelationKind.relation) return false;
    final type = record.relationType;
    if (type != RelationType.sheng &&
        type != RelationType.ke &&
        type != RelationType.liuChong &&
        type != RelationType.liuHe) {
      return false;
    }
    final source = record.fromRef;
    final target = record.toRef;
    return source is YaoEndpoint &&
        target is YaoEndpoint &&
        source.scope != target.scope &&
        source.position != target.position;
  }

  List<({RelationRecord record, OrdinaryRelationRoute route})>
  _crossColumnRoutes() {
    final items = [for (final r in records) if (_isCrossHexagramRecord(r)) r];
    if (items.isEmpty) return const [];
    final board = _boardBounds();
    if (board == null) return const [];
    final mainRightX = board.left + board.width * (209.0 / 432.0);
    final changedLeftX = board.left + board.width * (358.0 / 432.0);
    final crossTombs = [
      for (final t in tombLinks)
        if (!t.targetIsMonth &&
            !t.targetIsDay &&
            t.sourceScope != t.targetScope &&
            t.sourcePosition != t.targetPosition)
          t,
    ];
    final dividerTotals = <int, int>{};
    final dividerIndexes = <int, int>{};
    for (final r in items) {
      final base = _dividerKeyFor(
        (r.fromRef! as YaoEndpoint).position,
        (r.toRef! as YaoEndpoint).position,
      );
      if (base != null) dividerTotals[base] = (dividerTotals[base] ?? 0) + 1;
    }
    for (final t in crossTombs) {
      final base = _dividerKeyFor(t.sourcePosition, t.targetPosition!);
      if (base != null) dividerTotals[base] = (dividerTotals[base] ?? 0) + 1;
    }

    final out = <({RelationRecord record, OrdinaryRelationRoute route})>[];
    for (var i = 0; i < items.length; i++) {
      final record = items[i];
      final source = record.fromRef! as YaoEndpoint;
      final target = record.toRef! as YaoEndpoint;
      final sourceKey = rowKeys[source.position];
      final targetKey = rowKeys[target.position];
      if (sourceKey == null || targetKey == null) continue;
      final sourceRow = _rect(sourceKey);
      final targetRow = _rect(targetKey);
      if (sourceRow == null || targetRow == null) continue;
      final type = record.relationType!;
      final baseY = _nearestDividerY(
        (sourceRow.center.dy + targetRow.center.dy) / 2,
      );
      final key = baseY.round();
      final total = dividerTotals[key] ?? 1;
      final idx = dividerIndexes[key] = (dividerIndexes[key] ?? 0) + 1;
      final gapY = baseY + ((idx - 1) - (total - 1) / 2) * 3.8;
      final railX = mainRightX + 10.0 + (i % 6) * 3.2;
      out.add((
        record: record,
        route: OrdinaryRelationRoute.crossColumnGapArc(
          startX: source.scope == LineScope.original
              ? mainRightX
              : changedLeftX,
          endX: target.scope == LineScope.original ? mainRightX : changedLeftX,
          railX: railX,
          gapY: gapY,
          sourceRow: sourceRow,
          targetRow: targetRow,
          doubleEnded:
              type == RelationType.liuChong || type == RelationType.liuHe,
        ),
      ));
    }
    return out;
  }

  int? _dividerKeyFor(int posA, int posB) {
    final ka = rowKeys[posA];
    final kb = rowKeys[posB];
    if (ka == null || kb == null) return null;
    final ra = _rect(ka);
    final rb = _rect(kb);
    if (ra == null || rb == null) return null;
    return _nearestDividerY((ra.center.dy + rb.center.dy) / 2).round();
  }

  double _nearestDividerY(double targetY) {
    final rects = [for (final k in rowKeys.values) ?_rect(k)];
    if (rects.isEmpty) return targetY;
    var best = targetY;
    var bestDist = double.infinity;
    for (final rect in rects) {
      for (final edge in [rect.top, rect.bottom]) {
        final d = (edge - targetY).abs();
        if (d < bestDist) {
          bestDist = d;
          best = edge;
        }
      }
    }
    return best;
  }

  void _drawTombLinks(Canvas canvas) {
    if (tombLinks.isEmpty) return;
    final board = _boardBounds();
    if (board == null) return;
    final timeRect = timeCardKey == null ? null : _rect(timeCardKey!);
    final mainLeftX = board.left + board.width * (145.0 / 432.0);
    final mainRightX = board.left + board.width * (209.0 / 432.0);
    final changedLeftX = board.left + board.width * (358.0 / 432.0);
    final changedGapX = board.left + board.width * (333.0 / 432.0);

    final crossOrdinaries = [
      for (final r in records)
        if (_isCrossHexagramRecord(r)) r,
    ];
    final dividerTotals = <int, int>{};
    final dividerUsedByOrdinary = <int, int>{};
    for (final r in crossOrdinaries) {
      final key = _dividerKeyFor(
        (r.fromRef! as YaoEndpoint).position,
        (r.toRef! as YaoEndpoint).position,
      );
      if (key != null) {
        dividerTotals[key] = (dividerTotals[key] ?? 0) + 1;
        dividerUsedByOrdinary[key] = (dividerUsedByOrdinary[key] ?? 0) + 1;
      }
    }
    for (final t in tombLinks) {
      if (!t.targetIsMonth &&
          !t.targetIsDay &&
          t.sourceScope != t.targetScope &&
          t.sourcePosition != t.targetPosition) {
        final key = _dividerKeyFor(t.sourcePosition, t.targetPosition!);
        if (key != null) dividerTotals[key] = (dividerTotals[key] ?? 0) + 1;
      }
    }
    final tombDividerIdx = <int, int>{};

    final labels = <({Offset center, String text, Color color, bool isOut})>[];

    for (var i = 0; i < tombLinks.length; i++) {
      final link = tombLinks[i];
      final srcKey = rowKeys[link.sourcePosition];
      if (srcKey == null) continue;
      final srcRow = _rect(srcKey);
      if (srcRow == null) continue;

      final color = link.isOut
          ? const Color(0xFF00ACC1)
          : const Color(0xFF00897B);
      late final Path path;
      late final Path arrow;
      late final Offset labelCenter;

      if (link.targetIsMonth || link.targetIsDay) {
        if (timeRect == null) continue;
        final startX = link.sourceScope == LineScope.changed
            ? changedLeftX
            : mainLeftX;
        final railX = link.sourceScope == LineScope.changed
            ? changedGapX
            : mainLeftX - 18.0;
        final endX =
            timeRect.left +
            timeRect.width * (link.targetIsMonth ? 0.30 : 0.50);
        final start = Offset(startX, srcRow.center.dy);
        final end = Offset(endX, timeRect.bottom);
        final c1 = Offset(railX, start.dy + (end.dy - start.dy) * 0.45);
        final c2 = Offset(railX, timeRect.bottom + 24.0);
        final unit = _unitVec(end - c2);
        final tipBase = end - unit * 7.0;
        path = Path()
          ..moveTo(start.dx, start.dy)
          ..cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, tipBase.dx, tipBase.dy);
        arrow = _directionArrow(end, unit);
        final rowY = timeRect.bottom + (i.isEven ? 9.0 : 20.0);
        labelCenter = _pointOnPathAtY(path, rowY, fallbackX: endX);
      } else {
        final dstKey = rowKeys[link.targetPosition];
        if (dstKey == null) continue;
        final dstRow = _rect(dstKey);
        if (dstRow == null) continue;

        if (link.sourceScope == link.targetScope &&
            link.sourceScope == LineScope.original) {
          final route = OrdinaryRelationRoute.mainColumnArc(
            anchorX: mainLeftX,
            sourceRow: srcRow,
            targetRow: dstRow,
            isLeft: true,
            laneIndex: 3 + (i % 3),
          );
          path = route.path;
          arrow = route.arrow;
          labelCenter = _midPointOfPath(path);
        } else if (link.sourcePosition == link.targetPosition &&
            link.sourceScope != link.targetScope) {
          final sx = link.sourceScope == LineScope.original
              ? mainRightX
              : changedLeftX;
          final ex = link.targetScope == LineScope.original
              ? mainRightX
              : changedLeftX;
          final y = srcRow.center.dy;
          final dirX = ex >= sx ? 1.0 : -1.0;
          final ctrlY = y + 14.0;
          final tipBase = Offset(ex - dirX * 7.0, y);
          path = Path()
            ..moveTo(sx, y)
            ..quadraticBezierTo((sx + ex) / 2, ctrlY, tipBase.dx, tipBase.dy);
          arrow = _directionArrow(Offset(ex, y), Offset(dirX, 0));
          labelCenter = Offset((sx + ex) / 2, y + 7.5);
        } else {
          final sx = link.sourceScope == LineScope.original
              ? mainRightX
              : changedLeftX;
          final ex = link.targetScope == LineScope.original
              ? mainRightX
              : changedLeftX;
          final baseY = _nearestDividerY(
            (srcRow.center.dy + dstRow.center.dy) / 2,
          );
          final key = baseY.round();
          final total = dividerTotals[key] ?? 1;
          final baseUsed = dividerUsedByOrdinary[key] ?? 0;
          final idx = tombDividerIdx[key] = (tombDividerIdx[key] ?? 0) + 1;
          final gapY = baseY + ((baseUsed + idx - 1) - (total - 1) / 2) * 3.8;
          final route = OrdinaryRelationRoute.crossColumnGapArc(
            startX: sx,
            endX: ex,
            railX: mainRightX + 10.0 + ((baseUsed + i) % 6) * 3.2,
            gapY: gapY,
            sourceRow: srcRow,
            targetRow: dstRow,
          );
          path = route.path;
          arrow = route.arrow;
          labelCenter = Offset((sx + ex) / 2 + ((idx.isEven ? 1 : -1) * 14.0), gapY);
        }
      }

      _drawDashedPath(
        canvas,
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = link.isOut ? 1.6 : 1.4
          ..strokeCap = StrokeCap.round,
        dash: link.isOut ? 3.0 : 4.5,
        gap: link.isOut ? 3.5 : 2.5,
      );
      _drawArrowWithHalo(canvas, arrow, color, 1.0);
      labels.add((
        center: labelCenter,
        text: link.label,
        color: color,
        isOut: link.isOut,
      ));
    }

    for (final item in labels) {
      final pill = Rect.fromCenter(
        center: item.center,
        width: item.text.length * 6.5 + 8.0,
        height: 11.0,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(pill, const Radius.circular(5.5)),
        Paint()
          ..color = item.isOut
              ? const Color(0xFFE0F7FA)
              : const Color(0xFFE0F2F1),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(pill, const Radius.circular(5.5)),
        Paint()
          ..color = item.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8,
      );
      RelationLabelVisual.paint(
        canvas,
        text: item.text,
        center: item.center,
        color: item.color,
        fontSize: 6.5,
      );
    }
  }

  void _drawDashedPath(
    Canvas canvas,
    Path path,
    Paint paint, {
    required double dash,
    required double gap,
  }) {
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = math.min(distance + dash, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dash + gap;
      }
    }
  }

  Offset _midPointOfPath(Path path) {
    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) return Offset.zero;
    final m = metrics.first;
    return m.getTangentForOffset(m.length / 2)?.position ?? Offset.zero;
  }

  Offset _unitVec(Offset d) {
    final len = d.distance == 0 ? 1.0 : d.distance;
    return Offset(d.dx / len, d.dy / len);
  }

  void _drawMonthDaySpecialLinks(Canvas canvas) {
    if (monthDayLinks.isEmpty || timeCardKey == null) return;
    final timeRect = _rect(timeCardKey!);
    final board = _boardBounds();
    if (timeRect == null || board == null) return;

    final monthX = timeRect.left + timeRect.width * 0.30;
    final dayX = timeRect.left + timeRect.width * 0.50;
    final mainLeftX = board.left + board.width * (145.0 / 432.0);
    final mainRightX = board.left + board.width * (209.0 / 432.0);
    final changedLeftX = board.left + board.width * (358.0 / 432.0);
    final changedGapX = board.left + board.width * (333.0 / 432.0);
    final corridorTop = timeRect.bottom + 3.0;
    final corridorBottom = timeRect.bottom + 25.0;

    final labelItems =
        <({Offset center, String text, Color color})>[];

    for (var i = 0; i < monthDayLinks.length; i++) {
      final link = monthDayLinks[i];
      final rowKey = rowKeys[link.targetPosition];
      if (rowKey == null) continue;
      final targetRow = _rect(rowKey);
      if (targetRow == null) continue;

      final startX = link.isMonth ? monthX : dayX;
      final targetX = link.targetScope == LineScope.changed
          ? changedLeftX
          : (link.isChong ? mainRightX : mainLeftX);
      final railX = link.targetScope == LineScope.changed
          ? changedGapX + (i % 3) * 3.0
          : (link.isChong
                ? mainRightX + 22.0 - (i % 3) * 3.5
                : mainLeftX - 22.0 + (i % 3) * 3.5);
      final targetY = targetRow.center.dy;
      final start = Offset(startX, timeRect.bottom);
      final target = Offset(targetX, targetY);

      final c1 = Offset(
        startX + (railX - startX) * 0.55,
        corridorBottom + 6.0,
      );
      final c2 = Offset(
        railX,
        corridorBottom + (targetY - corridorBottom) * 0.55,
      );
      final tangent = target - c2;
      final len = tangent.distance == 0 ? 1.0 : tangent.distance;
      final unit = Offset(tangent.dx / len, tangent.dy / len);
      final arrowBase = target - unit * 7.0;

      final path = Path()
        ..moveTo(start.dx, start.dy)
        ..cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, arrowBase.dx, arrowBase.dy);
      final arrow = _directionArrow(target, unit);
      final coreColor = link.isChong
          ? const Color(0xFFF4511E)
          : const Color(0xFF1565C0);

      // 细金边 + 细芯线（无模糊光晕，清晰不糊盘面）
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFFFFD54F)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = coreColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1
          ..strokeCap = StrokeCap.round,
      );
      _drawArrowWithHalo(canvas, arrow, coreColor, 1.0);

      final rowY = monthDayLinks.length <= 2
          ? (corridorTop + corridorBottom) / 2
          : (i.isEven ? corridorTop + 5.5 : corridorBottom - 5.5);
      final labelPoint = _pointOnPathAtY(
        path,
        rowY,
        fallbackX: startX,
      );
      labelItems.add((
        center: Offset(
          labelPoint.dx.clamp(board.left + 26.0, board.right - 26.0),
          rowY,
        ),
        text: link.label,
        color: coreColor,
      ));
    }

    // 顶部胶囊防碰撞：同一排内水平距离过近时，自动上下错开或微调推开。
    labelItems.sort((a, b) => a.center.dx.compareTo(b.center.dx));
    final placed = <({Offset center, String text, Color color})>[];
    for (var i = 0; i < labelItems.length; i++) {
      var c = labelItems[i].center;
      for (final prev in placed) {
        if ((c.dy - prev.center.dy).abs() < 9.0 &&
            (c.dx - prev.center.dx).abs() < 42.0) {
          final altY = (c.dy - (corridorTop + 5.5)).abs() < 3.0
              ? corridorBottom - 5.5
              : corridorTop + 5.5;
          c = Offset(c.dx, altY);
        }
      }
      placed.add((center: c, text: labelItems[i].text, color: labelItems[i].color));
    }

    // 所有标签最后统一置顶绘制，确保绝不被任何线条遮挡。
    for (final item in placed) {
      final pillRect = Rect.fromCenter(
        center: item.center,
        width: item.text.length * 6.5 + 8.0,
        height: 11.5,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(pillRect, const Radius.circular(5.75)),
        Paint()..color = const Color(0xFFFFFDE7),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(pillRect, const Radius.circular(5.75)),
        Paint()
          ..color = const Color(0xFFFFD54F)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8,
      );
      RelationLabelVisual.paint(
        canvas,
        text: item.text,
        center: item.center,
        color: item.color,
        fontSize: 6.5,
      );
    }
  }

  Offset _pointOnPathAtY(Path path, double targetY, {required double fallbackX}) {
    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) return Offset(fallbackX, targetY);
    final metric = metrics.first;
    final maxDist = metric.length * 0.45;
    Offset best = Offset(fallbackX, targetY);
    var bestDiff = double.infinity;
    for (var d = 0.0; d <= maxDist; d += 2.0) {
      final pos = metric.getTangentForOffset(d)?.position;
      if (pos == null) continue;
      final diff = (pos.dy - targetY).abs();
      if (diff < bestDiff) {
        bestDiff = diff;
        best = pos;
      }
    }
    return best;
  }

  Path _directionArrow(Offset tip, Offset unit) {
    final base = tip - unit * 7.0;
    final side = Offset(-unit.dy, unit.dx) * 3.0;
    return Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo((base + side).dx, (base + side).dy)
      ..lineTo((base - side).dx, (base - side).dy)
      ..close();
  }

  void _drawMovingOrdinaryArcs(Canvas canvas) {
    final entries = [
      ..._movingOrdinaryArcRoutes(),
      ..._crossColumnRoutes(),
    ];
    if (entries.isEmpty) return;
    entries.sort((a, b) {
      final ac =
          a.record.relationType == RelationType.liuChong ||
          a.record.relationType == RelationType.liuHe;
      final bc =
          b.record.relationType == RelationType.liuChong ||
          b.record.relationType == RelationType.liuHe;
      return ac == bc ? 0 : (ac ? 1 : -1);
    });
    final hasSelection = _selectedOrdinaryRecord != null;
    for (final entry in entries) {
      final type = entry.record.relationType!;
      final isChongHe =
          type == RelationType.liuChong || type == RelationType.liuHe;
      final isSelected = entry.record.id == selectedOrdinaryRelationId;
      final alpha = isSelected
          ? 1.0
          : (hasSelection ? 0.20 : (isChongHe ? 0.88 : 0.50));
      final width = isSelected
          ? (isChongHe ? 2.6 : 1.7)
          : (isChongHe ? 2.0 : 1.1);
      final color = RelationVisualTokens.colorFor(type).withValues(alpha: alpha);
      canvas.drawPath(
        entry.route.path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
      if (entry.route.sourceArrow != null) {
        _drawArrowWithHalo(canvas, entry.route.sourceArrow!, color, alpha);
      } else {
        canvas.drawCircle(
          entry.route.source,
          isSelected ? 2.8 : 2.2,
          Paint()..color = color,
        );
      }
      _drawArrowWithHalo(canvas, entry.route.arrow, color, alpha);
    }
  }

  void _drawArrowWithHalo(
    Canvas canvas,
    Path arrow,
    Color color,
    double alpha,
  ) {
    canvas.drawPath(
      arrow,
      Paint()
        ..color = const Color(0xFFFFFFFF).withValues(alpha: alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(arrow, Paint()..color = color);
  }

  Rect? _boardBounds() {
    final rows = [for (final key in rowKeys.values) ?_rect(key)];
    if (rows.isEmpty) return null;
    return Rect.fromLTRB(
      rows.map((rect) => rect.left).reduce(math.min),
      rows.map((rect) => rect.top).reduce(math.min),
      rows.map((rect) => rect.right).reduce(math.max),
      rows.map((rect) => rect.bottom).reduce(math.max) + 4,
    );
  }

  RelationRecord? get _selectedOrdinaryRecord {
    for (final record in records) {
      if (record.id == selectedOrdinaryRelationId &&
          (record.relationType == RelationType.sheng ||
              record.relationType == RelationType.ke ||
              record.relationType == RelationType.liuChong ||
              record.relationType == RelationType.liuHe)) {
        return record;
      }
    }
    return null;
  }

  void _drawOrdinary(Canvas canvas, RelationRecord record) {
    final route = _ordinaryRoute(record);
    if (route == null) return;
    final color = RelationVisualTokens.colorFor(record.relationType!);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = RelationVisualTokens.strokeNormal
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(route.path, paint);
    canvas.drawCircle(route.source, 2, Paint()..color = color);
    canvas.drawPath(route.arrow, Paint()..color = color);
  }

  OrdinaryRelationRoute? _ordinaryRoute(RelationRecord record) {
    final source = record.fromRef;
    final target = record.toRef;
    if (source is! YaoEndpoint || target is! YaoEndpoint) return null;
    final sourceKey = rowKeys[source.position];
    final targetKey = rowKeys[target.position];
    if (sourceKey == null || targetKey == null) return null;
    final sourceRow = _rect(sourceKey);
    final targetRow = _rect(targetKey);
    if (sourceRow == null || targetRow == null) return null;
    final board = _boardBounds();
    if (board == null) return null;
    return OrdinaryRelationRoute.layout(
      boardBounds: board,
      sourceRow: sourceRow,
      targetRow: targetRow,
      sourceOnRight: source.scope == LineScope.changed,
      targetOnRight: target.scope == LineScope.changed,
    );
  }

  double _distanceToPath(Path path, Offset point) {
    var nearest = double.infinity;
    for (final metric in path.computeMetrics()) {
      for (var distance = 0.0; distance <= metric.length; distance += 6) {
        final position = metric.getTangentForOffset(distance)?.position;
        if (position != null) {
          nearest = math.min(nearest, (position - point).distance);
        }
      }
    }
    return nearest;
  }

  void _drawReturn(
    Canvas canvas,
    RelationRecord record,
    Map<String, Rect> bounds, {
    double laneOffset = 0.0,
  }) {
    final geometry = _returnGeometry(record, bounds, laneOffset: laneOffset);
    if (geometry == null) return;
    final color = RelationVisualTokens.colorFor(record.relationType!);
    canvas.drawPath(
      geometry.path,
      Paint()
        ..color = color.withValues(
          alpha: ReturnRelationGlyph.ribbonOuterOpacity,
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = geometry.ribbonWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    final fillPaint = Paint()
      ..color = color.withValues(alpha: ReturnRelationGlyph.arrowFillOpacity);
    if (geometry.sourceArrow != null) {
      canvas.drawPath(geometry.sourceArrow!, fillPaint);
    } else {
      canvas.drawCircle(
        geometry.sourcePoint,
        ReturnRelationGlyph.sourceDotRadius,
        fillPaint,
      );
    }
    canvas.drawPath(geometry.arrow, fillPaint);
    RelationLabelVisual.paint(
      canvas,
      text: geometry.label,
      center: geometry.labelCenter,
      color: color,
      fontSize: 6.5,
    );
  }

  ReturnRelationGlyphGeometry? _returnGeometry(
    RelationRecord record,
    Map<String, Rect> bounds, {
    double laneOffset = 0.0,
  }) {
    final source = bounds[record.fromRef?.semanticId];
    final target = bounds[record.toRef?.semanticId];
    final position = _position(record);
    final row = position == null ? null : _rect(rowKeys[position]!);
    if (source == null || target == null || row == null) return null;
    final original =
        record.fromRef is YaoEndpoint &&
            (record.fromRef! as YaoEndpoint).scope == LineScope.original
        ? source
        : target;
    final changed = identical(original, source) ? target : source;
    return ReturnRelationGlyph.layout(
      rowRect: row,
      originalRect: original,
      changedRect: changed,
      type: record.relationType!,
      laneOffset: laneOffset,
    );
  }

  Rect? _rect(GlobalKey key) {
    final box = key.currentContext?.findRenderObject() as RenderBox?;
    final overlay = context.findRenderObject() as RenderBox?;
    if (box == null || overlay == null) return null;
    return RelationOverlay.rectInOverlay(box, overlay);
  }

  int? _position(RelationRecord record) {
    for (final endpoint in record.participants) {
      if (endpoint is YaoEndpoint && endpoint.scope == LineScope.original) {
        return endpoint.position;
      }
    }
    return null;
  }

  void _drawHiddenLink(Canvas canvas, HiddenRelationLink link) {
    final board = _boardBounds();
    final rowKey = rowKeys[link.position];
    if (board == null || rowKey == null) return;
    final row = _rect(rowKey);
    if (row == null) return;

    final hiddenCenterX =
        board.left + board.width * ((link.isPrimary ? 54.0 : 96.0) / 432.0);
    final hiddenRightX =
        board.left + board.width * ((link.isPrimary ? 74.0 : 116.0) / 432.0);
    final mainLeftX = board.left + board.width * (145.0 / 432.0);
    final mainCenterX = board.left + board.width * (177.0 / 432.0);

    // 1. 飞伏生克箭头线（克=粉色 #EC407A，生=绿色 #119E57）
    if (link.isSheng || link.isKe) {
      final color = link.isKe
          ? const Color(0xFFEC407A)
          : const Color(0xFF119E57);
      final y = row.center.dy;
      final start = link.fromHiddenToFlying
          ? Offset(hiddenRightX, y)
          : Offset(mainLeftX, y);
      final end = link.fromHiddenToFlying
          ? Offset(mainLeftX, y)
          : Offset(hiddenRightX, y);
      final arch = link.isPrimary ? -16.0 : -10.0;
      final ctrl = Offset((start.dx + end.dx) / 2, y + arch);
      final unit = _unitVec(end - ctrl);
      final tipBase = end - unit * 7.5;
      final path = Path()
        ..moveTo(start.dx, start.dy)
        ..quadraticBezierTo(ctrl.dx, ctrl.dy, tipBase.dx, tipBase.dy);
      canvas.drawPath(
        path,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.6
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..strokeCap = StrokeCap.round,
      );
      _drawArrowWithHalo(canvas, _directionArrow(end, unit), color, 1.0);
      _drawHiddenPill(
        canvas,
        center: Offset((start.dx + end.dx) / 2, y + arch * 0.55 - 8.5),
        text: link.relationLabel,
        color: color,
        bgColor: link.isKe
            ? const Color(0xFFFCE4EC)
            : const Color(0xFFECFDF5),
      );
    }

    // 2. 日/月触发出伏来源线
    if (link.emerged && (link.triggerIsMonth || link.triggerIsDay)) {
      final timeRect = timeCardKey == null ? null : _rect(timeCardKey!);
      if (timeRect != null) {
        final startX =
            timeRect.left +
            timeRect.width * (link.triggerIsMonth ? 0.30 : 0.50);
        final targetX = link.triggerToFlying ? mainCenterX : hiddenCenterX;
        final start = Offset(startX, timeRect.bottom);
        final target = Offset(targetX, row.top + 8.0);
        final ctrl = Offset(targetX, timeRect.bottom + 26.0);
        final unit = _unitVec(target - ctrl);
        final tipBase = target - unit * 7.5;
        final path = Path()
          ..moveTo(start.dx, start.dy)
          ..quadraticBezierTo(ctrl.dx, ctrl.dy, tipBase.dx, tipBase.dy);
        const triggerColor = Color(0xFFD97706);
        _drawDashedPath(
          canvas,
          path,
          Paint()
            ..color = triggerColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6
            ..strokeCap = StrokeCap.round,
          dash: 4.5,
          gap: 3.0,
        );
        _drawArrowWithHalo(
          canvas,
          _directionArrow(target, unit),
          triggerColor,
          1.0,
        );
        if (link.triggerLabel != null) {
          final labelY = timeRect.bottom + 14.0;
          final labelPt = _pointOnPathAtY(path, labelY, fallbackX: startX);
          _drawHiddenPill(
            canvas,
            center: Offset(
              labelPt.dx.clamp(board.left + 32.0, board.right - 32.0),
              labelY,
            ),
            text: link.triggerLabel!,
            color: const Color(0xFFB45309),
            bgColor: const Color(0xFFFFFBEB),
          );
        }
      }
    }
  }

  void _drawHiddenPill(
    Canvas canvas, {
    required Offset center,
    required String text,
    required Color color,
    required Color bgColor,
  }) {
    final pillRect = Rect.fromCenter(
      center: center,
      width: text.length * 7.2 + 10.0,
      height: 13.0,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(pillRect, const Radius.circular(6.5)),
      Paint()..color = bgColor,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(pillRect, const Radius.circular(6.5)),
      Paint()
        ..color = color.withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.85,
    );
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: 7.5,
          fontWeight: FontWeight.w700,
          color: color,
          height: 1.0,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(
      canvas,
      Offset(center.dx - tp.width / 2, center.dy - tp.height / 2),
    );
  }

  void _drawJinTuiLink(Canvas canvas) {
    final link = selectedJinTuiLink;
    if (link == null) return;
    final board = _boardBounds();
    final rowKey = rowKeys[link.position];
    if (board == null || rowKey == null) return;
    final row = _rect(rowKey);
    if (row == null) return;

    final mainRightX = board.left + board.width * (209.0 / 432.0);
    final changedLeftX = board.left + board.width * (358.0 / 432.0);
    final y = row.center.dy;
    final color = link.isJin
        ? const Color(0xFF16A34A)
        : const Color(0xFFDC2626);
    final bgColor = link.isJin
        ? const Color(0xFFECFDF5)
        : const Color(0xFFFEF2F2);

    final start = link.isJin
        ? Offset(mainRightX, y)
        : Offset(changedLeftX, y);
    final end = link.isJin
        ? Offset(changedLeftX, y)
        : Offset(mainRightX, y);
    final ctrl = Offset((start.dx + end.dx) / 2, y - 20.0);
    final unit = _unitVec(end - ctrl);
    final tipBase = end - unit * 8.0;
    final path = Path()
      ..moveTo(start.dx, start.dy)
      ..quadraticBezierTo(ctrl.dx, ctrl.dy, tipBase.dx, tipBase.dy);

    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.8
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.1
        ..strokeCap = StrokeCap.round,
    );
    _drawArrowWithHalo(canvas, _directionArrow(end, unit), color, 1.0);
    _drawHiddenPill(
      canvas,
      center: Offset((start.dx + end.dx) / 2, y - 16.5),
      text: link.detailLabel,
      color: color,
      bgColor: bgColor,
    );
  }

  void _drawSanHeLink(Canvas canvas, SanHeLink link) {
    if (link.members.length != 3) return;
    final board = _boardBounds();
    if (board == null) return;

    final palette = switch (link.element) {
      WuXing.mu => (
        color: const Color(0xFF16A34A),
        soft: const Color(0xFFDCFCE7),
      ),
      WuXing.shui => (
        color: const Color(0xFF0284C7),
        soft: const Color(0xFFE0F2FE),
      ),
      WuXing.huo => (
        color: const Color(0xFFDC2626),
        soft: const Color(0xFFFEE2E2),
      ),
      WuXing.jin => (
        color: const Color(0xFFD97706),
        soft: const Color(0xFFFEF3C7),
      ),
      WuXing.tu => (
        color: const Color(0xFFB45309),
        soft: const Color(0xFFFEF3C7),
      ),
    };

    final mainLeft = board.left + board.width * (145.0 / 432.0);
    final mainRight = board.left + board.width * (209.0 / 432.0);
    final changedLeft = board.left + board.width * (358.0 / 432.0);
    final changedRight = board.left + board.width * (423.0 / 432.0);

    final memberRects = <Rect>[];
    final anchors = <Offset>[];
    for (final m in link.members) {
      final key = rowKeys[m.position];
      if (key == null) return;
      final row = _rect(key);
      if (row == null) return;
      final isChanged = m.scope == LineScope.changed;
      final rect = Rect.fromLTRB(
        isChanged ? changedLeft : mainLeft,
        row.top + 3.0,
        isChanged ? changedRight : mainRight,
        row.bottom - 3.0,
      );
      memberRects.add(rect);
      anchors.add(
        Offset(isChanged ? rect.left : rect.right, rect.center.dy),
      );
    }

    // 1. 高亮三个成员的五行局边框
    for (final rect in memberRects) {
      final rr = RRect.fromRectAndRadius(rect, const Radius.circular(6.0));
      canvas.drawRRect(
        rr,
        Paint()..color = palette.soft.withValues(alpha: 0.35),
      );
      canvas.drawRRect(
        rr,
        Paint()
          ..color = palette.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
    }

    // 2. 用虚线将三个成员连成一个三角形
    final allSameSide =
        link.members.every((m) => m.scope == LineScope.original);
    final triPath = Path();
    if (allSameSide) {
      // 三爻齐动均在主卦侧：中间一顶点向右突出形成清晰三角，不叠成竖线
      final sorted = [...anchors]..sort((a, b) => a.dy.compareTo(b.dy));
      final p0 = sorted[0];
      final p1 = Offset(sorted[1].dx + 44.0, sorted[1].dy);
      final p2 = sorted[2];
      triPath
        ..moveTo(p0.dx, p0.dy)
        ..lineTo(p1.dx, p1.dy)
        ..lineTo(p2.dx, p2.dy)
        ..close();
      // 补一根短虚线连到中间爻框右缘
      triPath
        ..moveTo(sorted[1].dx, sorted[1].dy)
        ..lineTo(p1.dx, p1.dy);
    } else {
      triPath
        ..moveTo(anchors[0].dx, anchors[0].dy)
        ..lineTo(anchors[1].dx, anchors[1].dy)
        ..lineTo(anchors[2].dx, anchors[2].dy)
        ..close();
    }

    _drawDashedPath(
      canvas,
      triPath,
      Paint()
        ..color = palette.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round,
      dash: 5.0,
      gap: 3.5,
    );

    // 3. 三角形质心放置「三合局 · 与世爻关系」胶囊
    final centroid = allSameSide
        ? Offset(anchors[0].dx + 28.0, (anchors[0].dy + anchors[1].dy + anchors[2].dy) / 3)
        : Offset(
            (anchors[0].dx + anchors[1].dx + anchors[2].dx) / 3,
            (anchors[0].dy + anchors[1].dy + anchors[2].dy) / 3,
          );

    // 4. 若世爻不在三合局内，从质心拉一条细线指向世爻，明确呈现与世爻的关系
    final shiPos = link.shiPosition;
    final shiInMembers =
        shiPos != null &&
        link.members.any(
          (m) => m.scope == LineScope.original && m.position == shiPos,
        );
    if (shiPos != null && !shiInMembers && rowKeys[shiPos] != null) {
      final shiRow = _rect(rowKeys[shiPos]!);
      if (shiRow != null) {
        final shiRect = Rect.fromLTRB(
          mainLeft,
          shiRow.top + 3.0,
          mainRight,
          shiRow.bottom - 3.0,
        );
        final shiTarget = Offset(shiRect.right, shiRect.center.dy);
        final relColor = link.shiRelationLabel == '生世'
            ? const Color(0xFF16A34A)
            : link.shiRelationLabel == '克世'
            ? const Color(0xFFDC2626)
            : const Color(0xFF64748B);
        final ctrl = Offset(centroid.dx + 14.0, (centroid.dy + shiTarget.dy) / 2);
        final unit = _unitVec(shiTarget - ctrl);
        final tipBase = shiTarget - unit * 7.5;
        final shiPath = Path()
          ..moveTo(centroid.dx, centroid.dy)
          ..quadraticBezierTo(ctrl.dx, ctrl.dy, tipBase.dx, tipBase.dy);
        _drawDashedPath(
          canvas,
          shiPath,
          Paint()
            ..color = relColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4
            ..strokeCap = StrokeCap.round,
          dash: 3.5,
          gap: 3.0,
        );
        _drawArrowWithHalo(canvas, _directionArrow(shiTarget, unit), relColor, 0.9);
      }
    }
  }

  void _drawHuaJueLink(Canvas canvas) {
    final link = selectedHuaJueLink;
    if (link == null) return;
    final board = _boardBounds();
    final rowKey = rowKeys[link.position];
    if (board == null || rowKey == null) return;
    final row = _rect(rowKey);
    if (row == null) return;

    const color = Color(0xFF475569);
    final mainRightX = board.left + board.width * (209.0 / 432.0);
    final changedLeftX = board.left + board.width * (356.0 / 432.0);
    final y = row.center.dy;
    final start = Offset(mainRightX, y);
    final end = Offset(changedLeftX - 4.0, y);
    final ctrl = Offset((start.dx + end.dx) / 2, y - 18.0);
    final unit = _unitVec(end - ctrl);
    final tipBase = end - unit * 7.5;
    final path = Path()
      ..moveTo(start.dx, start.dy)
      ..quadraticBezierTo(ctrl.dx, ctrl.dy, tipBase.dx, tipBase.dy);

    _drawDashedPath(
      canvas,
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
      dash: 4.5,
      gap: 3.0,
    );
    _drawArrowWithHalo(canvas, _directionArrow(end, unit), color, 1.0);
    // 末端止步竖杠 ⇥
    canvas.drawLine(
      Offset(changedLeftX, y - 6.5),
      Offset(changedLeftX, y + 6.5),
      Paint()
        ..color = color
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );
    _drawHiddenPill(
      canvas,
      center: Offset((start.dx + end.dx) / 2, y - 15.5),
      text: link.detailLabel,
      color: const Color(0xFF334155),
      bgColor: const Color(0xFFF1F5F9),
    );
  }

  void _drawFuFanYinLink(Canvas canvas) {
    final link = selectedFuFanYinLink;
    if (link == null || link.positions.isEmpty) return;
    final board = _boardBounds();
    if (board == null) return;

    final mainLeft = board.left + board.width * (145.0 / 432.0);
    final mainRight = board.left + board.width * (209.0 / 432.0);
    final changedLeft = board.left + board.width * (358.0 / 432.0);
    final changedRight = board.left + board.width * (423.0 / 432.0);

    final color = link.isFuYin
        ? const Color(0xFF0F766E)
        : const Color(0xFF9333EA);
    final softBg = link.isFuYin
        ? const Color(0xFFCCFBF1)
        : const Color(0xFFF3E8FF);

    final rows = [
      for (final p in link.positions)
        if (rowKeys[p] != null && _rect(rowKeys[p]!) != null) _rect(rowKeys[p]!)!,
    ];
    if (rows.isEmpty) return;

    final topY = rows.map((r) => r.top).reduce(math.min) + 2.0;
    final bottomY = rows.map((r) => r.bottom).reduce(math.max) - 2.0;

    for (final box in [
      Rect.fromLTRB(mainLeft, topY, mainRight, bottomY),
      Rect.fromLTRB(changedLeft, topY, changedRight, bottomY),
    ]) {
      final rr = RRect.fromRectAndRadius(box, const Radius.circular(6.0));
      canvas.drawRRect(rr, Paint()..color = softBg.withValues(alpha: 0.30));
      _drawDashedPath(
        canvas,
        Path()..addRRect(rr),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
        dash: 4.0,
        gap: 3.0,
      );
    }

    for (final row in rows) {
      final y = row.center.dy;
      final start = Offset(mainRight + 2.0, y);
      final end = Offset(changedLeft - 2.0, y);
      final lineStart = link.isFuYin ? start : Offset(start.dx + 7.0, y);
      final lineEnd = Offset(end.dx - 7.0, y);
      canvas.drawLine(
        lineStart,
        lineEnd,
        Paint()
          ..color = color
          ..strokeWidth = 1.7
          ..strokeCap = StrokeCap.round,
      );
      _drawArrowWithHalo(canvas, _directionArrow(end, const Offset(1, 0)), color, 0.9);
      if (!link.isFuYin) {
        _drawArrowWithHalo(
          canvas,
          _directionArrow(start, const Offset(-1, 0)),
          color,
          0.9,
        );
      }
    }
  }

  void _drawXingHaiLinks(Canvas canvas) {
    if (xingHaiLinks.isEmpty) return;
    final board = _boardBounds();
    if (board == null) return;
    final mainLeftX = board.left + board.width * (145.0 / 432.0);
    final mainRightX = board.left + board.width * (209.0 / 432.0);

    var xingIdx = 0;
    var haiIdx = 0;
    for (final link in xingHaiLinks) {
      final ka = rowKeys[link.posA];
      final kb = rowKeys[link.posB];
      if (ka == null || kb == null) continue;
      final ra = _rect(ka);
      final rb = _rect(kb);
      if (ra == null || rb == null) continue;

      final isLeft = link.isXing;
      final lane = isLeft ? xingIdx++ : haiIdx++;
      final anchorX = isLeft ? mainLeftX : mainRightX;
      final color = isLeft ? const Color(0xFF7C3AED) : const Color(0xFF9A3412);
      final bgColor =
          isLeft ? const Color(0xFFF5F3FF) : const Color(0xFFFFF7ED);

      final start = Offset(anchorX, ra.center.dy);
      final end = Offset(anchorX, rb.center.dy);
      final bulge = (isLeft ? -1.0 : 1.0) * (16.0 + (lane % 3) * 8.0);
      final ctrl = Offset(anchorX + bulge, (start.dy + end.dy) / 2);
      final unit = _unitVec(end - ctrl);
      final tipBase = end - unit * 7.0;
      final path = Path()
        ..moveTo(start.dx, start.dy)
        ..quadraticBezierTo(ctrl.dx, ctrl.dy, tipBase.dx, tipBase.dy);

      _drawDashedPath(
        canvas,
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..strokeCap = StrokeCap.round,
        dash: isLeft ? 5.5 : 2.2,
        gap: isLeft ? 2.5 : 2.6,
      );
      _drawArrowWithHalo(canvas, _directionArrow(end, unit), color, 0.9);
      _drawHiddenPill(
        canvas,
        center: Offset(anchorX + bulge * 0.65, (start.dy + end.dy) / 2),
        text: link.label,
        color: color,
        bgColor: bgColor,
      );
    }
  }

  @override
  bool? hitTest(Offset position) => relationIdAt(position) != null;

  @override
  bool shouldRepaint(covariant _ReturnRelationPainter oldDelegate) =>
      !listEquals(oldDelegate.records, records) ||
      !setEquals(oldDelegate.movingPositions, movingPositions) ||
      oldDelegate.selectedOrdinaryRelationId != selectedOrdinaryRelationId ||
      oldDelegate.returnAnchorKeys != returnAnchorKeys ||
      oldDelegate.rowKeys != rowKeys ||
      oldDelegate.timeCardKey != timeCardKey ||
      !listEquals(oldDelegate.monthDayLinks, monthDayLinks) ||
      !listEquals(oldDelegate.tombLinks, tombLinks) ||
      !listEquals(oldDelegate.hiddenLinks, hiddenLinks) ||
      oldDelegate.selectedJinTuiLink != selectedJinTuiLink ||
      oldDelegate.selectedHuaJueLink != selectedHuaJueLink ||
      !listEquals(oldDelegate.sanHeLinks, sanHeLinks) ||
      oldDelegate.selectedFuFanYinLink != selectedFuFanYinLink ||
      !listEquals(oldDelegate.xingHaiLinks, xingHaiLinks);
}
