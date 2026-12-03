import 'package:flutter_test/flutter_test.dart';
import 'package:guayan_trainer/domain/relation_endpoint.dart';
import 'package:guayan_trainer/domain/relation_type.dart';
import 'package:guayan_trainer/domain/relations/relation_record.dart';
import 'package:guayan_trainer/presentation/review/review_relation_filter.dart';
import 'package:guayan_trainer/presentation/review/widgets/relation_overlay.dart';

void main() {
  test('review overlay exposes only return generate and overcome lines', () {
    final records = [
      for (final type in [
        RelationType.sheng,
        RelationType.ke,
        RelationType.huiTouSheng,
        RelationType.huiTouKe,
      ])
        _relation(type.machineName, type),
    ];

    expect(
      RelationOverlay.drawableRecords(records).map((record) => record.id),
      ['hui_tou_ke', 'hui_tou_sheng'],
    );
  });

  test(
    'review overlay keeps back relations while ordinary records remain data',
    () {
      final sheng = _relation('sheng', RelationType.sheng);
      final ke = _relation('ke', RelationType.ke);
      final huiTouSheng = _relation('back-sheng', RelationType.huiTouSheng);

      expect(
        RelationOverlay.visibleRecords([
          sheng,
          ke,
          huiTouSheng,
        ]).map((record) => record.id),
        ['back-sheng'],
      );
      expect(
        filterReviewRelationRecords([sheng, ke, huiTouSheng]),
        containsAll([sheng, ke, huiTouSheng]),
      );
    },
  );
}

RelationRecord _relation(String id, RelationType type) =>
    RelationRecord.relation(
      id: id,
      sourceKind: RelationSourceKind.fact,
      relationType: type,
      fromRef: YaoEndpoint(LineScope.original, 2),
      toRef: YaoEndpoint(LineScope.original, 5),
      title: type.displayName,
    );
