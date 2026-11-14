import 'dart:ui';

import '../../domain/relation_type.dart';

class ReturnRelationGlyphGeometry {
  const ReturnRelationGlyphGeometry({
    required this.path,
    required this.arrow,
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
  final Offset arrowTip;
  final Offset arrowBase;
  final String label;
  final Offset labelCenter;
  final Rect pathBounds;
  final Set<Rect> bounds;
  final double ribbonWidth;
}

abstract final class ReturnRelationGlyph {
  static const ribbonWidth = 2.0;
  static const ribbonInnerWidth = 0.8;
  static const arrowOutlineWidth = 0.5;
  static const arrowShaftLength = 10.0;
  static const arrowHeadLength = 10.0;
  static const arrowHeadWidth = 6.0;

  static ReturnRelationGlyphGeometry layout({
    required Rect rowRect,
    required Rect originalRect,
    required Rect changedRect,
    required RelationType type,
  }) {
    final left = originalRect.left < changedRect.left
        ? originalRect.left
        : changedRect.left;
    final right = originalRect.right > changedRect.right
        ? originalRect.right
        : changedRect.right;
    final isSheng = type == RelationType.huiTouSheng;
    final lineY = _clamp(
      isSheng ? originalRect.bottom + 7 : originalRect.top - 7,
      rowRect.top + 5,
      rowRect.bottom - 5,
    );
    final hookY = _clamp(
      isSheng ? originalRect.top - 6 : originalRect.bottom + 6,
      rowRect.top + 4,
      rowRect.bottom - 4,
    );
    final hookRadius = (hookY - lineY).abs() / 2;
    // The changed yao cell reserves a wider shi/ying gap for this semicircle.
    final turnX = right + 8;
    final hookCenterX = turnX - hookRadius;
    final hookExit = Offset(hookCenterX, hookY);
    final arrowBase = Offset(
      hookCenterX - ReturnRelationGlyph.arrowShaftLength,
      hookY,
    );
    final arrowTip = Offset(
      arrowBase.dx - ReturnRelationGlyph.arrowHeadLength,
      hookY,
    );
    final path = Path()
      ..moveTo(left, lineY)
      ..lineTo(hookCenterX, lineY)
      ..arcToPoint(
        hookExit,
        radius: Radius.circular(hookRadius),
        clockwise: !isSheng,
      )
      ..lineTo(arrowBase.dx, arrowBase.dy);
    final arrow = Path()
      ..moveTo(arrowTip.dx, arrowTip.dy)
      ..lineTo(
        arrowBase.dx,
        arrowBase.dy - ReturnRelationGlyph.arrowHeadWidth / 2,
      )
      ..lineTo(
        arrowBase.dx,
        arrowBase.dy + ReturnRelationGlyph.arrowHeadWidth / 2,
      )
      ..close();
    final pathBounds = path.getBounds();
    final labelY = _clamp(
      lineY + (isSheng ? 4.5 : -4.5),
      rowRect.top + 4,
      rowRect.bottom - 4,
    );

    return ReturnRelationGlyphGeometry(
      path: path,
      arrow: arrow,
      arrowTip: arrowTip,
      arrowBase: arrowBase,
      label: isSheng ? '回头生' : '回头克',
      labelCenter: Offset((left + turnX) / 2, labelY),
      pathBounds: pathBounds,
      bounds: {pathBounds.inflate(ribbonWidth / 2), arrow.getBounds()},
      ribbonWidth: ReturnRelationGlyph.ribbonWidth,
    );
  }

  static double _clamp(double value, double min, double max) =>
      value.clamp(min, max).toDouble();
}
