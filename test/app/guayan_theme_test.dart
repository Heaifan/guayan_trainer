import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guayan_trainer/app/guayan_theme.dart';
import 'package:guayan_trainer/presentation/casting/casting_tokens.dart';

void main() {
  test('defines shared page, typography, app bar, and control tokens', () {
    final theme = GuayanTheme.light;

    expect(theme.scaffoldBackgroundColor, CastingTokens.page);
    expect(theme.appBarTheme.backgroundColor, CastingTokens.surface);
    expect(theme.appBarTheme.foregroundColor, CastingTokens.textPrimary);
    expect(theme.textTheme.titleLarge?.fontSize, 18);
    expect(theme.textTheme.bodyMedium?.fontSize, 14);
    expect(theme.inputDecorationTheme.filled, isTrue);
    expect(theme.filledButtonTheme.style?.backgroundColor, isNotNull);
    expect(
      theme.outlinedButtonTheme.style?.minimumSize?.resolve({}),
      const Size(48, 40),
    );
  });
}
