import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guayan_trainer/app/guayan_theme.dart';
import 'package:guayan_trainer/presentation/relations/relations_page.dart';

void main() {
  testWidgets('relations page uses the shared section heading scale', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: GuayanTheme.light,
        home: const RelationsPage(records: []),
      ),
    );

    final heading = tester.widget<Text>(find.text('关系').first);
    expect(heading.style?.fontSize, 18);
  });

  testWidgets('embedded relation page does not repeat the app bar title', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: GuayanTheme.light,
        home: Scaffold(
          appBar: AppBar(title: const Text('关系')),
          body: const RelationsPage(records: [], showSectionTitle: false),
        ),
      ),
    );

    expect(find.text('关系'), findsOneWidget);
  });
}
