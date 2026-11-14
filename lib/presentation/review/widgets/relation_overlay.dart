import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../../domain/relation_endpoint.dart';
import '../../../domain/relation_type.dart';
import '../../../domain/relations/relation_record.dart';
import '../relation_geometry.dart';
import '../relation_label_placer.dart';
import '../relation_label_visual.dart';
import '../relation_debug_painter.dart';
import '../relation_render_plan.dart';
import '../relation_route_cache.dart';
import '../relation_visual_tokens.dart';
import '../return_relation_glyph.dart';
import '../review_relation_filter.dart';

class RelationOverlay extends StatefulWidget {
  const RelationOverlay({
    super.key,
    required this.records,
    this.focus,
    this.selectedId,
    this.onRelationTap,
    this.anchorKeys = const {},
    this.returnAnchorKeys = const {},
    this.rowKeys = const {},
    this.obstacleKeys = const {},
    this.category,
    this.debugMode = false,
  });

  final List<RelationRecord> records;
  final RelationEndpoint? focus;
  final String? selectedId;
  final ValueChanged<String>? onRelationTap;

  /// 普通生克锚在主卦正文；回头生克锚在真实爻象，二者禁止共用。
  final Map<String, GlobalKey> anchorKeys;
  final Map<String, GlobalKey> returnAnchorKeys;
  final Map<int, GlobalKey> rowKeys;
  final Map<String, GlobalKey> obstacleKeys;
  final String? category;
  final bool debugMode;

  static List<RelationRecord> visibleRecords(
    Iterable<RelationRecord> records, {
    RelationEndpoint? focus,
    String? category,
  }) {
    return drawableRecords(
      filterReviewRelationRecords(
        records,
        focus: focus,
        category: category ?? '全部',
      ),
    );
  }

  static List<RelationRecord> drawableRecords(
    Iterable<RelationRecord> records,
  ) {
    final result = records.where((record) {
      final type = record.relationType;
      return record.kind == RelationKind.relation &&
          type != null &&
          (type == RelationType.sheng ||
              type == RelationType.ke ||
              type == RelationType.huiTouSheng ||
              type == RelationType.huiTouKe);
    }).toList()..sort((a, b) => a.id.compareTo(b.id));
    return result;
  }

  static RelationRenderPlan planForBounds({
    required Iterable<RelationRecord> records,
    required Map<String, Rect> bounds,
    required Map<String, Rect> anchorBounds,
    required Size viewportSize,
  }) => RelationRenderPlanner.build(
    records: drawableRecords(records),
    bounds: bounds,
    anchorBounds: anchorBounds,
    viewportSize: viewportSize,
  );

  @override
  State<RelationOverlay> createState() => _RelationOverlayState();
}

class _RelationOverlayState extends State<RelationOverlay> {
  final _cache = RelationRouteCache();

  @override
  Widget build(BuildContext context) => Positioned.fill(
    child: IgnorePointer(
      ignoring: widget.onRelationTap == null,
      child: CustomPaint(
        painter: _RelationPainter(
          records: RelationOverlay.visibleRecords(
            widget.records,
            focus: widget.focus,
            category: widget.category,
          ),
          selectedId: widget.selectedId,
          anchorKeys: widget.anchorKeys,
          returnAnchorKeys: widget.returnAnchorKeys,
          rowKeys: widget.rowKeys,
          obstacleKeys: widget.obstacleKeys,
          context: context,
          debugMode: widget.debugMode,
          cache: _cache,
        ),
      ),
    ),
  );
}

class _RelationPainter extends CustomPainter {
  const _RelationPainter({
    required this.records,
    required this.selectedId,
    required this.anchorKeys,
    required this.returnAnchorKeys,
    required this.rowKeys,
    required this.obstacleKeys,
    required this.context,
    required this.debugMode,
    required this.cache,
  });

  final List<RelationRecord> records;
  final String? selectedId;
  final Map<String, GlobalKey> anchorKeys;
  final Map<String, GlobalKey> returnAnchorKeys;
  final Map<int, GlobalKey> rowKeys;
  final Map<String, GlobalKey> obstacleKeys;
  final BuildContext context;
  final bool debugMode;
  final RelationRouteCache cache;

  @override
  void paint(Canvas canvas, Size size) {
    final anchorBounds = _collect(anchorKeys);
    final returnAnchorBounds = _collect(returnAnchorKeys);
    final obstacleBounds = <String, Rect>{
      ...anchorBounds,
      // 回头关系的真实爻象也参与普通 Router 避障，但使用独立 ID，
      // 不能覆盖同 semanticId 的“正文锚点”。
      for (final entry in returnAnchorBounds.entries)
        'yao_glyph:${entry.key}': entry.value,
      ..._collect(obstacleKeys),
    };
    final key = RelationRouteCacheKey(
      _fingerprint(
        records,
        obstacleBounds,
        anchorBounds,
        returnAnchorBounds,
        size,
      ),
    );
    final plan = cache.resolve(
      key,
      () => RelationOverlay.planForBounds(
        records: records,
        bounds: obstacleBounds,
        anchorBounds: anchorBounds,
        viewportSize: size,
      ),
    );
    final protectedBounds = <Rect>[
      ...obstacleBounds.values,
      for (final label in plan.labels)
        if (label != null) label.bounds,
    ];
    for (var i = 0; i < plan.routes.length; i++) {
      final record = plan.records[i];
      final active = selectedId == record.id;
      final color = RelationVisualTokens.colorFor(record.relationType!);
      final paint = Paint()
        ..color = color.withValues(alpha: active ? 1 : .94)
        ..style = PaintingStyle.stroke
        ..strokeWidth = active
            ? RelationVisualTokens.strokeFocused
            : RelationVisualTokens.strokeNormal
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      _drawSoftPath(canvas, plan.routes[i].path, paint, protectedBounds);
      // 标签保留文字但不再绘制胶囊；箭头最后画并保持完整语义色。
      final label = plan.labels[i];
      if (label != null) _drawLabel(canvas, label, color);
      _drawArrow(canvas, plan.routes[i].path, color);
    }
    for (final record in records.where(_isReturn)) {
      _drawReturn(canvas, record, returnAnchorBounds);
    }
    if (debugMode) _drawDebug(canvas, size, anchorBounds, obstacleBounds, plan);
  }

  String _fingerprint(
    List<RelationRecord> records,
    Map<String, Rect> obstacles,
    Map<String, Rect> anchors,
    Map<String, Rect> returnAnchors,
    Size size,
  ) => [
    size.width,
    size.height,
    for (final record in records) record.id,
    for (final entry in obstacles.entries) '${entry.key}:${entry.value}',
    for (final entry in anchors.entries) '${entry.key}:${entry.value}',
    for (final entry in returnAnchors.entries)
      'return:${entry.key}:${entry.value}',
  ].join('|');

  Map<String, Rect> _collect(Map<String, GlobalKey> keys) {
    final result = <String, Rect>{};
    for (final entry in keys.entries) {
      final rect = _rect(entry.value);
      if (rect != null) result[entry.key] = rect;
    }
    return result;
  }

  Rect? _rect(GlobalKey key) {
    final box = key.currentContext?.findRenderObject() as RenderBox?;
    final overlay = context.findRenderObject() as RenderBox?;
    if (box == null || overlay == null || !box.hasSize) return null;
    final topLeft = overlay.globalToLocal(box.localToGlobal(Offset.zero));
    return topLeft & box.size;
  }

  void _drawArrow(Canvas canvas, Path path, Color color) {
    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) return;
    final metric = metrics.last;
    final tangent = metric.getTangentForOffset(metric.length);
    if (tangent == null) return;
    final tip = tangent.position;
    final angle = math.atan2(tangent.vector.dy, tangent.vector.dx);
    final arrowSize = RelationVisualTokens.arrowSizeFocused;
    final arrow = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(
        tip.dx - math.cos(angle - .55) * arrowSize,
        tip.dy - math.sin(angle - .55) * arrowSize,
      )
      ..lineTo(
        tip.dx - math.cos(angle + .55) * arrowSize,
        tip.dy - math.sin(angle + .55) * arrowSize,
      )
      ..close();
    canvas.drawPath(arrow, Paint()..color = color.withValues(alpha: .98));
  }

  /// 关系线允许穿过卦盘元素。遮挡区只降低线自身 Alpha，不叠白色遮罩；
  /// 核心区低透明、边缘羽化、离开保护区后恢复原色。
  void _drawSoftPath(
    Canvas canvas,
    Path path,
    Paint normalPaint,
    Iterable<Rect> protectedBounds,
  ) {
    final coreBounds = [
      for (final rect in protectedBounds)
        rect.inflate(
          normalPaint.strokeWidth / 2 + RelationVisualTokens.occlusionPadding,
        ),
    ];
    final featherBounds = [
      for (final rect in coreBounds)
        rect.inflate(RelationVisualTokens.occlusionFeather),
    ];
    final dimPaint = Paint()
      ..color = normalPaint.color.withValues(
        alpha: normalPaint.color.a * RelationVisualTokens.opacityOccluded,
      )
      ..style = normalPaint.style
      ..strokeWidth = normalPaint.strokeWidth
      ..strokeCap = normalPaint.strokeCap
      ..strokeJoin = normalPaint.strokeJoin;
    final featherPaint = Paint()
      ..color = normalPaint.color.withValues(
        alpha:
            normalPaint.color.a * RelationVisualTokens.opacityOcclusionFeather,
      )
      ..style = normalPaint.style
      ..strokeWidth = normalPaint.strokeWidth
      ..strokeCap = normalPaint.strokeCap
      ..strokeJoin = normalPaint.strokeJoin;

    canvas.drawPath(path, dimPaint);
    canvas.drawPath(
      _sampleVisiblePath(
        path,
        (point) =>
            !coreBounds.any((rect) => rect.contains(point)) &&
            featherBounds.any((rect) => rect.contains(point)),
      ),
      featherPaint,
    );
    canvas.drawPath(
      _sampleVisiblePath(
        path,
        (point) => !featherBounds.any((rect) => rect.contains(point)),
      ),
      normalPaint,
    );
  }

  Path _sampleVisiblePath(Path path, bool Function(Offset point) visible) {
    final result = Path();
    const step = 1.5;
    for (final metric in path.computeMetrics()) {
      var drawing = false;
      for (var distance = 0.0; distance <= metric.length; distance += step) {
        final tangent = metric.getTangentForOffset(
          math.min(distance, metric.length),
        );
        if (tangent == null) continue;
        final point = tangent.position;
        if (!visible(point)) {
          drawing = false;
          continue;
        }
        if (drawing) {
          result.lineTo(point.dx, point.dy);
        } else {
          result.moveTo(point.dx, point.dy);
          drawing = true;
        }
      }
      final end = metric.getTangentForOffset(metric.length)?.position;
      if (end != null && visible(end)) {
        if (drawing) {
          result.lineTo(end.dx, end.dy);
        } else {
          result.moveTo(end.dx, end.dy);
        }
      }
    }
    return result;
  }

  void _drawLabel(Canvas canvas, PlacedRelationLabel label, Color color) {
    RelationLabelVisual.paint(
      canvas,
      text: label.text,
      center: label.center,
      color: color,
    );
  }

  void _drawReturn(
    Canvas canvas,
    RelationRecord record,
    Map<String, Rect> bounds,
  ) {
    final source = bounds[record.fromRef!.semanticId];
    final target = bounds[record.toRef!.semanticId];
    final position = _position(record);
    final row = position == null ? null : _rect(rowKeys[position]!);
    if (source == null || target == null || row == null) return;
    final original =
        record.fromRef is YaoEndpoint &&
            (record.fromRef! as YaoEndpoint).scope == LineScope.original
        ? source
        : target;
    final changed = identical(original, source) ? target : source;
    final geometry = ReturnRelationGlyph.layout(
      rowRect: row,
      originalRect: original,
      changedRect: changed,
      type: record.relationType!,
    );
    final color = RelationVisualTokens.colorFor(record.relationType!);
    // Draw the return route as an outlined ribbon so the full semicircle reads
    // as one continuous arrow at the compact row height.
    canvas.drawPath(
      geometry.path,
      Paint()
        ..color = color.withValues(alpha: .68)
        ..style = PaintingStyle.stroke
        ..strokeWidth = geometry.ribbonWidth
        ..strokeCap = StrokeCap.butt
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      geometry.path,
      Paint()
        ..color = color.withValues(alpha: .2)
        ..style = PaintingStyle.stroke
        ..strokeWidth = ReturnRelationGlyph.ribbonInnerWidth
        ..strokeCap = StrokeCap.butt
        ..strokeJoin = StrokeJoin.round,
    );
    RelationLabelVisual.paint(
      canvas,
      text: geometry.label,
      center: geometry.labelCenter,
      color: color,
      fontSize: 6.0,
    );
    canvas.drawPath(
      geometry.arrow,
      Paint()..color = color.withValues(alpha: .22),
    );
    canvas.drawPath(
      geometry.arrow,
      Paint()
        ..color = color.withValues(alpha: .72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = ReturnRelationGlyph.arrowOutlineWidth
        ..strokeJoin = StrokeJoin.round,
    );
  }

  void _drawDebug(
    Canvas canvas,
    Size size,
    Map<String, Rect> anchors,
    Map<String, Rect> obstacles,
    RelationRenderPlan plan,
  ) {
    final data = RelationDebugPainter.data(
      enabled: true,
      nodeBounds: anchors,
      anchorBounds: {
        for (final entry in anchors.entries)
          entry.key: RelationAnchors.fromRect(
            entry.value,
          ).all.map((anchor) => anchor.point).toList(),
      },
      obstacleBounds: obstacles,
      selectedAnchors: [
        for (final route in plan.routes) route.sourceAnchor.point,
        for (final route in plan.routes) route.targetAnchor.point,
      ],
      routeSegments: [for (final route in plan.routes) route.points],
      labelBounds: [
        for (final label in plan.labels)
          if (label != null) label.bounds,
      ],
    );
    final nodePaint = Paint()
      ..color = const Color(0xFF1565C0).withValues(alpha: .35)
      ..style = PaintingStyle.stroke;
    final obstaclePaint = Paint()
      ..color = const Color(0xFFD9342B).withValues(alpha: .35)
      ..style = PaintingStyle.stroke;
    for (final rect in data.nodeBounds.values) {
      canvas.drawRect(rect, nodePaint);
    }
    for (final rect in data.obstacleBounds.values) {
      canvas.drawRect(
        rect.inflate(RelationVisualTokens.safePadding),
        obstaclePaint,
      );
    }
    for (final points in data.routeSegments) {
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (final point in points.skip(1)) {
        path.lineTo(point.dx, point.dy);
      }
      canvas.drawPath(path, nodePaint);
    }
    for (final point in data.selectedAnchors) {
      canvas.drawCircle(
        point,
        RelationVisualTokens.anchorRadius,
        obstaclePaint,
      );
    }
    for (final rect in data.labelBounds) {
      canvas.drawRect(rect, obstaclePaint);
    }
  }

  bool _isReturn(RelationRecord record) =>
      record.relationType == RelationType.huiTouSheng ||
      record.relationType == RelationType.huiTouKe;

  int? _position(RelationRecord record) {
    for (final endpoint in record.participants) {
      if (endpoint is YaoEndpoint && endpoint.scope == LineScope.original) {
        return endpoint.position;
      }
    }
    return null;
  }

  @override
  bool shouldRepaint(covariant _RelationPainter oldDelegate) =>
      oldDelegate.records != records || oldDelegate.selectedId != selectedId;
}
