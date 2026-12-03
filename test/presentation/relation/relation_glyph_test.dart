import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guayan_trainer/domain/relation_type.dart';
import 'package:guayan_trainer/presentation/relations/widgets/relation_glyph.dart';

void main() {
  testWidgets('only return relations render an arrow glyph', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              RelationGlyph(type: RelationType.sheng),
              RelationGlyph(type: RelationType.ke),
              RelationGlyph(type: RelationType.liuHe),
              RelationGlyph(type: RelationType.huiTouSheng),
              RelationGlyph(type: RelationType.huiTouKe),
            ],
          ),
        ),
      ),
    );

    expect(find.text('生'), findsOneWidget);
    expect(find.text('克'), findsOneWidget);
    expect(find.byKey(const Key('relation_glyph_arrow')), findsNWidgets(2));
  });

  testWidgets('ordinary generate and overcome relations keep their labels', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              RelationGlyph(type: RelationType.sheng),
              RelationGlyph(type: RelationType.ke),
            ],
          ),
        ),
      ),
    );

    expect(find.text('生'), findsOneWidget);
    expect(find.text('克'), findsOneWidget);
    expect(find.byKey(const Key('relation_glyph_arrow')), findsNothing);
  });
}
