import 'package:flutter_test/flutter_test.dart';
import 'package:guayan_trainer/domain/line_state.dart';
import 'package:guayan_trainer/domain/relation_endpoint.dart';
import 'package:guayan_trainer/domain/relation_type.dart';
import 'package:guayan_trainer/domain/relations/relation_record.dart';
import 'package:guayan_trainer/presentation/review/ordinary_relation_direction_label.dart';
import 'package:guayan_trainer/presentation/review/ordinary_relation_route.dart';
import 'package:guayan_trainer/presentation/review/review_page_state.dart';
import 'package:flutter/widgets.dart';

void main() {
  test('ordinary route keeps same-side links on the inner edge', () {
    final route = OrdinaryRelationRoute.layout(
      boardBounds: const Rect.fromLTWH(0, 0, 100, 300),
      sourceRow: const Rect.fromLTWH(10, 20, 80, 40),
      targetRow: const Rect.fromLTWH(10, 160, 80, 40),
      sourceOnRight: false,
      targetOnRight: false,
    );

    expect(route.points, [const Offset(4, 40), const Offset(4, 180)]);
    expect(route.targetDirection, const Offset(0, 1));
  });

  test(
    'ordinary cross-side route uses the bottom rail and points to target',
    () {
      final route = OrdinaryRelationRoute.layout(
        boardBounds: const Rect.fromLTWH(0, 0, 100, 300),
        sourceRow: const Rect.fromLTWH(10, 20, 80, 40),
        targetRow: const Rect.fromLTWH(10, 160, 80, 40),
        sourceOnRight: false,
        targetOnRight: true,
      );

      expect(route.points.first, const Offset(4, 40));
      expect(route.points.last, const Offset(96, 180));
      expect(route.points[1].dy, 298);
      expect(route.targetDirection, const Offset(0, -1));
    },
  );

  test(
    'ordinary direction label follows source to target: earth generates metal',
    () {
      final state = ReviewPageState(
        question: '方向',
        lines: [
          const ReviewLineView(
            position: 5,
            movementType: MovementType.shaoYang,
            branch: '戌',
          ),
          const ReviewLineView(
            position: 2,
            movementType: MovementType.shaoYang,
            branch: '申',
          ),
        ],
        focusedRelations: const [],
        allRelations: const [],
      );
      final relation = RelationRecord.relation(
        id: 'earth-generates-metal',
        sourceKind: RelationSourceKind.fact,
        relationType: RelationType.sheng,
        fromRef: YaoEndpoint(LineScope.original, 5),
        toRef: YaoEndpoint(LineScope.original, 2),
        title: '生',
      );

      expect(ordinaryRelationDirectionLabel(relation, state), '土 → 金 · 土生金');
    },
  );

  test('mainColumnArc arcs left for sheng and right for ke with nested lanes', () {
    final sheng0 = OrdinaryRelationRoute.mainColumnArc(
      anchorX: 134,
      sourceRow: const Rect.fromLTWH(0, 0, 402, 44),
      targetRow: const Rect.fromLTWH(0, 88, 402, 44),
      isLeft: true,
      laneIndex: 0,
    );
    final sheng1 = OrdinaryRelationRoute.mainColumnArc(
      anchorX: 134,
      sourceRow: const Rect.fromLTWH(0, 0, 402, 44),
      targetRow: const Rect.fromLTWH(0, 176, 402, 44),
      isLeft: true,
      laneIndex: 1,
    );
    final ke0 = OrdinaryRelationRoute.mainColumnArc(
      anchorX: 202,
      sourceRow: const Rect.fromLTWH(0, 0, 402, 44),
      targetRow: const Rect.fromLTWH(0, 88, 402, 44),
      isLeft: false,
      laneIndex: 0,
    );

    expect(sheng0.source.dx, 134);
    expect(sheng0.path.getBounds().left, lessThan(134));
    expect(sheng0.sourceArrow, isNull);
    expect(sheng1.path.getBounds().left, lessThan(sheng0.path.getBounds().left));
    expect(ke0.source.dx, 202);
    expect(ke0.path.getBounds().right, greaterThan(202));

    final chong = OrdinaryRelationRoute.mainColumnArc(
      anchorX: 202,
      sourceRow: const Rect.fromLTWH(0, 0, 402, 44),
      targetRow: const Rect.fromLTWH(0, 88, 402, 44),
      isLeft: false,
      laneIndex: 0,
      doubleEnded: true,
    );
    expect(chong.sourceArrow, isNotNull);
  });
}
