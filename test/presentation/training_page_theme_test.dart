import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guayan_trainer/app/guayan_theme.dart';
import 'package:guayan_trainer/presentation/training/training_page.dart';

void main() {
  testWidgets('training placeholder leaves its title in the app bar only', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: GuayanTheme.light,
        home: Scaffold(
          appBar: AppBar(title: const Text('训练')),
          body: const TrainingPage(),
        ),
      ),
    );

    expect(find.text('训练'), findsOneWidget);
  });
}
