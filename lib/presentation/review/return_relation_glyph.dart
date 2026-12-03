import 'dart:math' as math;
import 'dart:ui';

import '../../domain/relation_type.dart';

class ReturnRelationGlyphGeometry {
  const ReturnRelationGlyphGeometry({
    required this.path,
    required this.arrow,
    this.sourceArrow,
    required this.sourcePoint,
    required this.arrowTip,
    required this.arrowBase,
    required this.label,
    required this.labelCenter,
    required this.pathBounds,
    required this.bounds,
    required this.ribbonWidth,
  });

  final Path path;
  final Path arrow;
  final Path? sourceArrow;
  final Offset sourcePoint;
  final Offset arrowTip;
  final Offset arrowBase;
  final String label;
  final Offset labelCenter;
  final Rect pathBounds;
  final Set<Rect> bounds;
  final double ribbonWidth;
}

/// 回头生 / 回头克连线几何：从变爻拱弧绕过动爻标记，精准指向本位动爻。
abstract final class ReturnRelationGlyph {
  static const ribbonWidth = 1.6;
  static const ribbonOuterOpacity = 0.90;
  static const sourceDotRadius = 2.2;
  static const arrowHeadLength = 6.5;
  static const arrowHeadWidth = 5.0;
  static const arrowFillOpacity = 0.95;

  static ReturnRelationGlyphGeometry layout({
    required Rect rowRect,
    required Rect originalRect,
    required Rect changedRect,
    required RelationType type,
    double laneOffset = 0.0,
  }) {
    final isTop =
        type == RelationType.huiTouSheng || type == RelationType.huiTouHe;
    final isDoubleEnded =
        type == RelationType.huiTouChong || type == RelationType.huiTouHe;
    final dirY = isTop ? -1.0 : 1.0;

    final sourcePoint = Offset(
      changedRect.center.dx,
      (isTop ? changedRect.top : changedRect.bottom) + dirY * 3.0,
    );
    final arrowTip = Offset(
      originalRect.center.dx,
      (isTop ? originalRect.top : originalRect.bottom) + dirY * 2.5,
    );

    final archY = _clamp(
      (isTop ? originalRect.top : originalRect.bottom) +
          dirY * (13.0 + laneOffset),
      rowRect.top + 4.5,
      rowRect.bottom - 4.5,
    );

    final midX = (sourcePoint.dx + arrowTip.dx) / 2;
    final c1 = Offset(
      sourcePoint.dx + (midX - sourcePoint.dx) * 0.35,
      archY + dirY * 1.5,
    );
    final c2 = Offset(
      arrowTip.dx + (midX - arrowTip.dx) * 0.35,
      archY + dirY * 1.5,
    );

    final endUnit = _unit(arrowTip - c2);
    final startUnit = _unit(sourcePoint - c1);
    final arrowBase = arrowTip - endUnit * arrowHeadLength;
    final startPoint =
        isDoubleEnded ? sourcePoint - startUnit * arrowHeadLength : sourcePoint;

    final path = Path()
      ..moveTo(startPoint.dx, startPoint.dy)
      ..cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, arrowBase.dx, arrowBase.dy);

    final arrow = _arrowHead(arrowTip, arrowBase, endUnit);
    final sourceArrow = isDoubleEnded
        ? _arrowHead(sourcePoint, startPoint, startUnit)
        : null;

    // 标签放置在拱弧内侧与动爻标记之间的空白区，避免与弧线或动爻符号重叠。
    final curveMidY =
        0.125 * sourcePoint.dy +
        0.375 * c1.dy +
        0.375 * c2.dy +
        0.125 * arrowBase.dy;
    final labelY = _clamp(
      curveMidY - dirY * 6.0,
      rowRect.top + 4,
      rowRect.bottom - 4,
    );

    final pathBounds = path.getBounds();
    return ReturnRelationGlyphGeometry(
      path: path,
      arrow: arrow,
      sourceArrow: sourceArrow,
      sourcePoint: sourcePoint,
      arrowTip: arrowTip,
      arrowBase: arrowBase,
      label: type.displayName,
      labelCenter: Offset(midX, labelY),
      pathBounds: pathBounds,
      bounds: {
        pathBounds.inflate(math.max(ribbonWidth, sourceDotRadius)),
        arrow.getBounds(),
        if (sourceArrow != null) sourceArrow.getBounds(),
      },
      ribbonWidth: isDoubleEnded ? 2.1 : ribbonWidth,
    );
  }

  static Offset _unit(Offset delta) {
    final len = delta.distance == 0 ? 1.0 : delta.distance;
    return Offset(delta.dx / len, delta.dy / len);
  }

  static Path _arrowHead(Offset tip, Offset base, Offset unit) {
    final perp = Offset(-unit.dy, unit.dx);
    final halfW = arrowHeadWidth / 2;
    return Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(base.dx + perp.dx * halfW, base.dy + perp.dy * halfW)
      ..lineTo(base.dx - perp.dx * halfW, base.dy - perp.dy * halfW)
      ..close();
  }

  static double _clamp(double value, double min, double max) =>
      value.clamp(min, max).toDouble();
}
