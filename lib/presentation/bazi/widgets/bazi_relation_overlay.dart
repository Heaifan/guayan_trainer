import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../domain/bazi/bazi_relations.dart';
import '../../casting/casting_tokens.dart';

/// 干支与四维关系弧线绘制层（融合六爻审卦贝塞尔拱弧、虚实线、有向箭头与 Solo 聚焦）。
class BaziRelationArcStrip extends StatelessWidget {
  const BaziRelationArcStrip({
    super.key,
    required this.columnCount,
    required this.relations,
    required this.isTopStem,
    this.focusedRelationId,
  });

  final int columnCount;
  final List<BaziRelation> relations;
  final bool isTopStem;
  final String? focusedRelationId;

  @override
  Widget build(BuildContext context) {
    if (relations.isEmpty) return const SizedBox(height: 4);
    final count = focusedRelationId != null ? 1 : relations.length.clamp(1, 7);
    final height = count == 1 ? 26.0 : (14.0 + count * 14.0);
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _BaziArcPainter(
          columnCount: columnCount,
          relations: relations,
          isTopStem: isTopStem,
          focusedRelationId: focusedRelationId,
        ),
      ),
    );
  }
}

Color baziRelationColor(BaziRelationCategory category) => switch (category) {
  BaziRelationCategory.he => CastingTokens.accent,
  BaziRelationCategory.chong => CastingTokens.relationRed,
  BaziRelationCategory.xingHaiPo => CastingTokens.traditionalGold,
  BaziRelationCategory.ke => CastingTokens.relationBlue,
};

class _BaziArcPainter extends CustomPainter {
  _BaziArcPainter({
    required this.columnCount,
    required this.relations,
    required this.isTopStem,
    required this.focusedRelationId,
  });

  final int columnCount;
  final List<BaziRelation> relations;
  final bool isTopStem;
  final String? focusedRelationId;

  @override
  void paint(Canvas canvas, Size size) {
    if (columnCount <= 1 || relations.isEmpty) return;
    final colW = size.width / columnCount;

    final visible = focusedRelationId != null
        ? relations.where((r) => r.id == focusedRelationId).toList()
        : relations.take(7).toList();

    final labelsToDraw = <(TextPainter, Offset)>[];
    final placedRects = <Rect>[];
    const laneStep = 14.0;

    for (var idx = 0; idx < visible.length; idx++) {
      final rel = visible[idx];
      if (rel.pillarIndices.length < 2) continue;
      final isFocused = rel.id == focusedRelationId;
      final isNatal = !rel.involvesLuck;
      final color = baziRelationColor(rel.category);
      final paint = Paint()
        ..color = isFocused
            ? color
            : color.withValues(alpha: isNatal ? 0.94 : 0.68)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = isFocused
            ? (isNatal ? 2.6 : 2.0)
            : (isNatal ? 2.0 : 1.05);

      final anchorY = isTopStem ? size.height - 2 : 2.0;
      final targetY = isTopStem
          ? (anchorY - 10.0 - idx * laneStep).clamp(7.0, anchorY - 6)
          : (anchorY + 10.0 + idx * laneStep).clamp(anchorY + 6, size.height - 7);
      // 二次贝塞尔控制点：令 t=0.5 的真实弧顶精确落在 targetY
      final ctrlY = 2 * targetY - anchorY;

      final xs = [for (final c in rel.pillarIndices) (c + 0.5) * colW];
      final path = Path();
      if (xs.length == 2) {
        final midX = (xs[0] + xs[1]) / 2;
        path.moveTo(xs[0], anchorY);
        path.quadraticBezierTo(midX, ctrlY, xs[1], anchorY);
      } else {
        path.moveTo(xs.first, anchorY);
        path.lineTo(xs.first, targetY);
        path.lineTo(xs.last, targetY);
        path.lineTo(xs.last, anchorY);
        for (var k = 1; k < xs.length - 1; k++) {
          path.moveTo(xs[k], targetY);
          path.lineTo(xs[k], anchorY);
        }
      }

      if (rel.isDashed || rel.category == BaziRelationCategory.xingHaiPo) {
        _drawDashedPath(canvas, path, paint, rel.isDashed ? 4.0 : 3.0, 2.5);
      } else {
        canvas.drawPath(path, paint);
      }

      final dotPaint = Paint()..color = color.withValues(alpha: isNatal ? 0.95 : 0.72);
      final dotR = isFocused ? 3.2 : (isNatal ? 2.9 : 1.9);
      if (rel.isDirectional && xs.length == 2) {
        canvas.drawCircle(Offset(xs[0], anchorY), dotR, dotPaint);
        final midX = (xs[0] + xs[1]) / 2;
        final tangentAngle = math.atan2(anchorY - ctrlY, xs[1] - midX);
        _drawArrowHead(canvas, Offset(xs[1], anchorY), tangentAngle, color);
      } else {
        for (final x in xs) {
          canvas.drawCircle(Offset(x, anchorY), dotR, dotPaint);
        }
      }

      final labelCenterX = (xs.first + xs.last) / 2;
      final tp = TextPainter(
        text: TextSpan(
          text: rel.label,
          style: TextStyle(
            fontSize: isNatal ? 9.0 : 8.2,
            fontWeight: isNatal ? FontWeight.w800 : FontWeight.w600,
            color: isNatal ? color : color.withValues(alpha: 0.85),
            backgroundColor: CastingTokens.surface,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      var lx = (labelCenterX - tp.width / 2).clamp(2.0, size.width - tp.width - 2);
      var ly = (targetY - tp.height / 2).clamp(0.0, size.height - tp.height);
      var rect = Rect.fromLTWH(lx, ly, tp.width, tp.height).inflate(1.0);
      for (var tries = 0; tries < 4 && placedRects.any((r) => r.overlaps(rect)); tries++) {
        lx = (lx + (tries.isEven ? 14.0 : -14.0) * ((tries ~/ 2) + 1))
            .clamp(2.0, size.width - tp.width - 2);
        rect = Rect.fromLTWH(lx, ly, tp.width, tp.height).inflate(1.0);
      }
      placedRects.add(rect);
      labelsToDraw.add((tp, Offset(lx, ly)));
    }

    for (final (tp, offset) in labelsToDraw) {
      tp.paint(canvas, offset);
    }
  }

  void _drawArrowHead(Canvas canvas, Offset tip, double angle, Color color) {
    const len = 7.5;
    const half = 0.52;
    final p1 = Offset(tip.dx - len * math.cos(angle - half), tip.dy - len * math.sin(angle - half));
    final p2 = Offset(tip.dx - len * math.cos(angle + half), tip.dy - len * math.sin(angle + half));
    final arrow = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(p1.dx, p1.dy)
      ..lineTo(p2.dx, p2.dy)
      ..close();
    canvas.drawPath(
      arrow,
      Paint()
        ..color = CastingTokens.surface
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    canvas.drawPath(arrow, Paint()..color = color);
  }

  void _drawDashedPath(Canvas canvas, Path path, Paint paint, double dash, double gap) {
    for (final PathMetric metric in path.computeMetrics()) {
      var dist = 0.0;
      while (dist < metric.length) {
        final end = math.min(dist + dash, metric.length);
        canvas.drawPath(metric.extractPath(dist, end), paint);
        dist += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(_BaziArcPainter old) =>
      old.columnCount != columnCount ||
      old.relations != relations ||
      old.focusedRelationId != focusedRelationId;
}
