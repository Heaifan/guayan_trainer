import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:guayan_trainer/domain/relation_type.dart';
import 'package:guayan_trainer/presentation/review/return_relation_glyph.dart';

void main() {
  const rowRect = Rect.fromLTWH(0, 0, 402, 44);
  const originalRect = Rect.fromLTWH(226, 19, 24, 6);
  const changedRect = Rect.fromLTWH(278, 19, 24, 6);

  test('回头生使用局部上回钩并标在直线下侧', () {
    final geometry = ReturnRelationGlyph.layout(
      rowRect: rowRect,
      originalRect: originalRect,
      changedRect: changedRect,
      type: RelationType.huiTouSheng,
    );

    expect(geometry.label, '回头生');
    expect(geometry.arrowBase.dx, greaterThan(geometry.arrowTip.dx));
    expect(geometry.arrowTip.dy, lessThan(originalRect.top));
    expect(geometry.pathBounds.width, lessThan(100));
    expect(geometry.pathBounds.top, lessThan(originalRect.top));
    expect(geometry.path.computeMetrics().single.length, closeTo(114.35, 1));
    expect(geometry.arrowBase.dx, lessThan(changedRect.right + 2));
  });

  test('回头克使用局部下回钩且箭头仍朝左', () {
    final geometry = ReturnRelationGlyph.layout(
      rowRect: rowRect,
      originalRect: originalRect,
      changedRect: changedRect,
      type: RelationType.huiTouKe,
    );

    expect(geometry.label, '回头克');
    expect(geometry.arrowBase.dx, greaterThan(geometry.arrowTip.dx));
    expect(geometry.arrowTip.dy, greaterThan(originalRect.bottom));
    expect(geometry.pathBounds.width, lessThan(100));
    expect(geometry.pathBounds.bottom, greaterThan(originalRect.bottom));
    expect(geometry.bounds, isNotEmpty);
    expect(geometry.path.computeMetrics().single.length, closeTo(114.35, 1));
    expect(geometry.arrowBase.dx, lessThan(changedRect.right + 2));
  });

  test('回钩和箭头使用世应槽前的完整转弯空间', () {
    for (final type in [RelationType.huiTouSheng, RelationType.huiTouKe]) {
      final geometry = ReturnRelationGlyph.layout(
        rowRect: rowRect,
        originalRect: originalRect,
        changedRect: changedRect,
        type: type,
      );

      expect(geometry.pathBounds.right, closeTo(changedRect.right + 8, 0.01));
      expect(geometry.arrow.getBounds().right, lessThan(changedRect.right));
      expect(
        geometry.arrowTip.dx,
        closeTo(
          geometry.arrowBase.dx - ReturnRelationGlyph.arrowHeadLength,
          0.01,
        ),
      );
    }
  });

  test('回头生和回头克使用完全相同的线宽和箭头尺寸', () {
    final geometries = [
      for (final type in [RelationType.huiTouSheng, RelationType.huiTouKe])
        ReturnRelationGlyph.layout(
          rowRect: rowRect,
          originalRect: originalRect,
          changedRect: changedRect,
          type: type,
        ),
    ];
    final sheng = geometries.first;
    final ke = geometries.last;

    expect(sheng.ribbonWidth, 2);
    expect(ke.ribbonWidth, sheng.ribbonWidth);
    expect(ReturnRelationGlyph.ribbonInnerWidth, 0.8);
    expect(sheng.path.computeMetrics().single.length, closeTo(114.35, 1));
    expect(
      ke.path.computeMetrics().single.length,
      closeTo(sheng.path.computeMetrics().single.length, 0.01),
    );
    expect(sheng.arrow.getBounds().width, 10);
    expect(ke.arrow.getBounds().width, sheng.arrow.getBounds().width);
    expect(sheng.arrow.getBounds().height, 6);
    expect(ke.arrow.getBounds().height, sheng.arrow.getBounds().height);
    expect(ReturnRelationGlyph.arrowOutlineWidth, 0.5);
  });

  test('生的标签位于绿线下方，克的标签位于红线上方', () {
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

    expect(sheng.labelCenter.dy, greaterThan(ke.labelCenter.dy));
    expect(sheng.labelCenter.dy, greaterThan(originalRect.bottom));
    expect(ke.labelCenter.dy, lessThan(originalRect.top));
  });

  test('layout always points left for both back relation types', () {
    const mirroredOriginal = Rect.fromLTWH(300, 19, 24, 6);
    const mirroredChanged = Rect.fromLTWH(240, 19, 24, 6);
    for (final type in [RelationType.huiTouSheng, RelationType.huiTouKe]) {
      final geometry = ReturnRelationGlyph.layout(
        rowRect: rowRect,
        originalRect: mirroredOriginal,
        changedRect: mirroredChanged,
        type: type,
      );

      expect(geometry.arrowBase.dx, greaterThan(geometry.arrowTip.dx));
    }
  });
}
