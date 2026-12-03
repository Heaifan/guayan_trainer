import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:guayan_trainer/domain/relation_type.dart';
import 'package:guayan_trainer/presentation/review/return_relation_glyph.dart';

void main() {
  const rowRect = Rect.fromLTWH(0, 0, 402, 44);
  const originalRect = Rect.fromLTWH(226, 19, 24, 6);
  const changedRect = Rect.fromLTWH(278, 19, 24, 6);

  test('回头生从变爻上方起笔，经上方拱弧指向本位动爻', () {
    final geometry = ReturnRelationGlyph.layout(
      rowRect: rowRect,
      originalRect: originalRect,
      changedRect: changedRect,
      type: RelationType.huiTouSheng,
    );
    final metric = geometry.path.computeMetrics().single;

    expect(metric.getTangentForOffset(0)!.position.dx, changedRect.center.dx);
    expect(geometry.sourcePoint.dy, lessThan(changedRect.top));
    expect(geometry.arrowTip.dx, originalRect.center.dx);
    expect(geometry.arrowTip.dy, lessThan(originalRect.top));
    expect(geometry.pathBounds.top, lessThan(geometry.arrowTip.dy));
  });

  test('回头克从变爻下方起笔，经下方拱弧指向本位动爻', () {
    final geometry = ReturnRelationGlyph.layout(
      rowRect: rowRect,
      originalRect: originalRect,
      changedRect: changedRect,
      type: RelationType.huiTouKe,
    );
    final metric = geometry.path.computeMetrics().single;

    expect(metric.getTangentForOffset(0)!.position.dx, changedRect.center.dx);
    expect(geometry.sourcePoint.dy, greaterThan(changedRect.bottom));
    expect(geometry.arrowTip.dx, originalRect.center.dx);
    expect(geometry.arrowTip.dy, greaterThan(originalRect.bottom));
    expect(geometry.pathBounds.bottom, greaterThan(geometry.arrowTip.dy));
  });

  test('回头生克保持相同线宽和实心箭头尺寸', () {
    final geometries = [
      for (final type in [RelationType.huiTouSheng, RelationType.huiTouKe])
        ReturnRelationGlyph.layout(
          rowRect: rowRect,
          originalRect: originalRect,
          changedRect: changedRect,
          type: type,
        ),
    ];

    expect(ReturnRelationGlyph.ribbonWidth, 1.6);
    expect(geometries[0].ribbonWidth, geometries[1].ribbonWidth);
    final b0 = geometries[0].arrow.getBounds();
    final b1 = geometries[1].arrow.getBounds();
    expect(b1.width, closeTo(b0.width, 0.01));
    expect(b1.height, closeTo(b0.height, 0.01));
  });

  test('回头生标签在上方空白区，回头克标签在下方空白区', () {
    final sheng = ReturnRelationGlyph.layout(
      rowRect: rowRect,
      originalRect: originalRect,
      changedRect: changedRect,
      type: RelationType.huiTouSheng,
    );
    final ke = ReturnRelationGlyph.layout(
      rowRect: rowRect,
      originalRect: originalRect,
      changedRect: changedRect,
      type: RelationType.huiTouKe,
    );

    expect(sheng.label, '回头生');
    expect(ke.label, '回头克');
    expect(sheng.labelCenter.dy, lessThan(originalRect.top));
    expect(ke.labelCenter.dy, greaterThan(originalRect.bottom));
  });

  test('镜像布局仍然由变爻拱弧指向本位动爻', () {
    const mirroredOriginal = Rect.fromLTWH(300, 19, 24, 6);
    const mirroredChanged = Rect.fromLTWH(240, 19, 24, 6);
    final geometry = ReturnRelationGlyph.layout(
      rowRect: rowRect,
      originalRect: mirroredOriginal,
      changedRect: mirroredChanged,
      type: RelationType.huiTouSheng,
    );
    final metric = geometry.path.computeMetrics().single;

    expect(metric.getTangentForOffset(0)!.position.dx, mirroredChanged.center.dx);
    expect(geometry.arrowTip.dx, mirroredOriginal.center.dx);
    expect(geometry.arrowTip.dx, greaterThan(geometry.sourcePoint.dx));
  });

  test('回头冲与回头合支持双箭头且标签正确', () {
    final he = ReturnRelationGlyph.layout(
      rowRect: rowRect,
      originalRect: originalRect,
      changedRect: changedRect,
      type: RelationType.huiTouHe,
    );
    final chong = ReturnRelationGlyph.layout(
      rowRect: rowRect,
      originalRect: originalRect,
      changedRect: changedRect,
      type: RelationType.huiTouChong,
    );

    expect(he.label, '回头合');
    expect(he.sourceArrow, isNotNull);
    expect(he.labelCenter.dy, lessThan(originalRect.top));

    expect(chong.label, '回头冲');
    expect(chong.sourceArrow, isNotNull);
    expect(chong.labelCenter.dy, greaterThan(originalRect.bottom));
  });
}
