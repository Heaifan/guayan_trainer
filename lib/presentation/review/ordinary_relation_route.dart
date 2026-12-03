import 'dart:ui' show Offset, Path, Rect;

class OrdinaryRelationRoute {
  const OrdinaryRelationRoute._({
    required this.points,
    Path? customPath,
    Offset? customDirection,
    Offset? customSourceDirection,
  }) : _customPath = customPath,
       _customDirection = customDirection,
       _customSourceDirection = customSourceDirection;

  factory OrdinaryRelationRoute.layout({
    required Rect boardBounds,
    required Rect sourceRow,
    required Rect targetRow,
    required bool sourceOnRight,
    required bool targetOnRight,
  }) {
    final source = Offset(
      sourceOnRight ? boardBounds.right - 4 : boardBounds.left + 4,
      sourceRow.center.dy,
    );
    final target = Offset(
      targetOnRight ? boardBounds.right - 4 : boardBounds.left + 4,
      targetRow.center.dy,
    );
    if (sourceOnRight == targetOnRight) {
      return OrdinaryRelationRoute._(points: [source, target]);
    }
    final railY = boardBounds.bottom - 2;
    return OrdinaryRelationRoute._(
      points: [
        source,
        Offset(source.dx, railY),
        Offset(target.dx, railY),
        target,
      ],
    );
  }

  /// 主卦文本左右侧弧线路由：左边走生/六合（左拱），右边走克/六冲（右拱）。
  factory OrdinaryRelationRoute.mainColumnArc({
    required double anchorX,
    required Rect sourceRow,
    required Rect targetRow,
    required bool isLeft,
    required int laneIndex,
    bool doubleEnded = false,
  }) {
    final dirX = isLeft ? -1.0 : 1.0;
    final source = Offset(anchorX, sourceRow.center.dy);
    final target = Offset(anchorX, targetRow.center.dy);
    final span = (target.dy - source.dy).abs();
    final bulge = (9.0 + laneIndex * 5.0 + span * 0.04).clamp(9.0, 29.0);
    final c1 = Offset(
      anchorX + dirX * bulge,
      source.dy + (target.dy - source.dy) * 0.25,
    );
    final c2 = Offset(
      anchorX + dirX * bulge,
      source.dy + (target.dy - source.dy) * 0.75,
    );
    final endUnit = _unit(target - c2);
    final startUnit = _unit(source - c1);
    final arrowBase = target - endUnit * 8.5;
    final startPoint = doubleEnded ? source - startUnit * 8.5 : source;
    final arcPath = Path()
      ..moveTo(startPoint.dx, startPoint.dy)
      ..cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, arrowBase.dx, arrowBase.dy);
    return OrdinaryRelationRoute._(
      points: [source, target],
      customPath: arcPath,
      customDirection: endUnit,
      customSourceDirection: doubleEnded ? startUnit : null,
    );
  }

  /// 跨卦行缝大圆角路由（主卦 ↔ 变卦）：纵向贴走廊、横向沿行间分割线穿过，避开爻槽与文字。
  factory OrdinaryRelationRoute.crossColumnGapArc({
    required double startX,
    required double endX,
    required double railX,
    required double gapY,
    required Rect sourceRow,
    required Rect targetRow,
    bool doubleEnded = false,
  }) {
    final source = Offset(startX, sourceRow.center.dy);
    final target = Offset(endX, targetRow.center.dy);
    final p = Path();
    const r = 10.0;
    final dirToEnd = endX >= startX ? 1.0 : -1.0;
    final startUnit = Offset(-dirToEnd, 0);
    final endUnit = Offset(dirToEnd, 0);
    final startPoint = doubleEnded ? source - startUnit * 8.5 : source;
    final endPoint = target - endUnit * 8.5;

    final dy1 = gapY - source.dy;
    final sy1 = dy1 == 0 ? 1.0 : dy1.sign;
    final r1 = r.clamp(0.0, (dy1.abs() / 2).clamp(0.0, r));
    final dx1 = (railX - startPoint.dx).abs();
    final rx1 = r1.clamp(0.0, dx1 / 2);

    final dy2 = target.dy - gapY;
    final sy2 = dy2 == 0 ? 1.0 : dy2.sign;
    final r2 = r.clamp(0.0, (dy2.abs() / 2).clamp(0.0, r));
    final endRailX = endPoint.dx - dirToEnd * 10.0;
    final dx2 = (endRailX - railX).abs();
    final rx2 = r2.clamp(0.0, dx2 / 2);

    p.moveTo(startPoint.dx, startPoint.dy);
    if (dy1.abs() < 2.0) {
      p.lineTo(endPoint.dx, endPoint.dy);
    } else {
      final sx1 = railX >= startPoint.dx ? 1.0 : -1.0;
      final sx2 = endRailX >= railX ? 1.0 : -1.0;
      p.lineTo(railX - sx1 * rx1, source.dy);
      p.quadraticBezierTo(railX, source.dy, railX, source.dy + sy1 * r1);
      p.lineTo(railX, gapY - sy1 * r1);
      p.quadraticBezierTo(railX, gapY, railX + sx2 * rx2, gapY);
      p.lineTo(endRailX - sx2 * rx2, gapY);
      p.quadraticBezierTo(endRailX, gapY, endRailX, gapY + sy2 * r2);
      p.lineTo(endRailX, target.dy - sy2 * r2);
      p.quadraticBezierTo(
        endRailX,
        target.dy,
        endRailX + dirToEnd * r2.clamp(0.0, 10.0),
        target.dy,
      );
      p.lineTo(endPoint.dx, target.dy);
    }

    return OrdinaryRelationRoute._(
      points: [source, target],
      customPath: p,
      customDirection: endUnit,
      customSourceDirection: doubleEnded ? startUnit : null,
    );
  }

  static Offset _unit(Offset delta) {
    final len = delta.distance == 0 ? 1.0 : delta.distance;
    return Offset(delta.dx / len, delta.dy / len);
  }

  final List<Offset> points;
  final Path? _customPath;
  final Offset? _customDirection;
  final Offset? _customSourceDirection;

  Offset get source => points.first;
  Offset get target => points.last;

  Offset get targetDirection {
    if (_customDirection != null) return _customDirection;
    final last = points.last;
    final previous = points[points.length - 2];
    return _unit(last - previous);
  }

  Path get path {
    if (_customPath != null) return _customPath;
    final result = Path()..moveTo(source.dx, source.dy);
    for (final point in points.skip(1)) {
      result.lineTo(point.dx, point.dy);
    }
    return result;
  }

  Path get arrow => _arrowAt(target, targetDirection);

  Path? get sourceArrow => _customSourceDirection == null
      ? null
      : _arrowAt(source, _customSourceDirection);

  static Path _arrowAt(Offset tip, Offset direction) {
    final base = tip - direction * 8.5;
    final side = Offset(-direction.dy, direction.dx) * 3.5;
    return Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo((base + side).dx, (base + side).dy)
      ..lineTo((base - side).dx, (base - side).dy)
      ..close();
  }
}
